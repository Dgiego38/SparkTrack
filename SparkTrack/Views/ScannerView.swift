import SwiftUI
import AVFoundation
import UIKit

// MARK: - Modèle de scan

@MainActor
final class ScannerModel: NSObject, ObservableObject {
    enum Status: Equatable {
        case idle
        case running
        case unavailable(String)
        case denied
    }

    @Published var status: Status = .idle
    @Published var product: BarcodeProduct?
    @Published var lastCode: String?
    @Published var errorMessage: String?
    @Published var isProcessing = false
    @Published var manualCode: String = ""

    let session = AVCaptureSession()
    private var isConfigured = false
    private var lastScanDate = Date.distantPast
    private var lookupTask: Task<Void, Never>?

    func start() {
        guard product == nil else { return }
        guard AVCaptureDevice.default(for: .video) != nil else {
            status = .unavailable("Aucune caméra disponible sur cet appareil. Saisissez le code-barres à la main ci-dessous.")
            return
        }

        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            configureAndRun()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                Task { @MainActor in
                    guard let self else { return }
                    if granted {
                        self.configureAndRun()
                    } else {
                        self.status = .denied
                    }
                }
            }
        case .denied, .restricted:
            status = .denied
        @unknown default:
            status = .denied
        }
    }

    func stop() {
        guard session.isRunning else { return }
        let session = self.session
        DispatchQueue.global(qos: .userInitiated).async {
            session.stopRunning()
        }
    }

    func reset() {
        lookupTask?.cancel()
        product = nil
        errorMessage = nil
        isProcessing = false
        lastCode = nil
        start()
    }

    func lookup(_ code: String) {
        let digits = code.filter(\.isNumber)
        guard digits.count >= 8 else {
            errorMessage = OpenFoodFactsError.invalidBarcode.localizedDescription
            return
        }
        lookupTask?.cancel()
        isProcessing = true
        errorMessage = nil
        product = nil
        lastCode = digits
        stop()

        lookupTask = Task { [weak self] in
            guard let self else { return }
            do {
                let found = try await OpenFoodFactsService.product(barcode: digits)
                guard !Task.isCancelled else { return }
                self.product = found
                self.isProcessing = false
                Haptics.success()
            } catch {
                guard !Task.isCancelled else { return }
                self.errorMessage = error.localizedDescription
                self.isProcessing = false
                self.start()
            }
        }
    }

    private func configureAndRun() {
        if !isConfigured {
            session.beginConfiguration()
            session.sessionPreset = .high

            guard let device = AVCaptureDevice.default(for: .video),
                  let input = try? AVCaptureDeviceInput(device: device),
                  session.canAddInput(input) else {
                session.commitConfiguration()
                status = .unavailable("La caméra n’a pas pu être initialisée. Saisissez le code-barres à la main.")
                return
            }
            session.addInput(input)

            let output = AVCaptureMetadataOutput()
            guard session.canAddOutput(output) else {
                session.commitConfiguration()
                status = .unavailable("Le lecteur de codes-barres n’est pas disponible. Saisissez le code à la main.")
                return
            }
            session.addOutput(output)
            output.setMetadataObjectsDelegate(self, queue: DispatchQueue.main)
            output.metadataObjectTypes = [.ean13, .ean8, .upce, .code128, .code39, .qr, .pdf417, .aztec, .dataMatrix]

            session.commitConfiguration()
            isConfigured = true
        }

        status = .running
        let session = self.session
        DispatchQueue.global(qos: .userInitiated).async {
            if !session.isRunning {
                session.startRunning()
            }
        }
    }
}

extension ScannerModel: AVCaptureMetadataOutputObjectsDelegate {
    nonisolated func metadataOutput(
        _ output: AVCaptureMetadataOutput,
        didOutput metadataObjects: [AVMetadataObject],
        from connection: AVCaptureConnection
    ) {
        guard let object = metadataObjects.first as? AVMetadataMachineReadableCodeObject,
              let code = object.stringValue else { return }

        Task { @MainActor [weak self] in
            guard let self else { return }
            guard Date().timeIntervalSince(self.lastScanDate) > 1.6 else { return }
            self.lastScanDate = Date()
            self.lookup(code)
        }
    }
}

// MARK: - Aperçu caméra

struct CameraPreview: UIViewRepresentable {
    let session: AVCaptureSession

    func makeUIView(context: Context) -> PreviewView {
        let view = PreviewView()
        view.backgroundColor = .black
        view.videoPreviewLayer.session = session
        view.videoPreviewLayer.videoGravity = .resizeAspectFill
        return view
    }

    func updateUIView(_ uiView: PreviewView, context: Context) {
        uiView.videoPreviewLayer.session = session
    }

    final class PreviewView: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        var videoPreviewLayer: AVCaptureVideoPreviewLayer {
            layer as? AVCaptureVideoPreviewLayer ?? AVCaptureVideoPreviewLayer()
        }
    }
}

// MARK: - Écran de scan

struct ScannerView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    var initialBarcode: String? = nil

    @StateObject private var model = ScannerModel()
    @State private var moment: MealMoment = .snack
    @State private var laserOffset: CGFloat = -80
    @State private var showCustomFood = false

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            cameraLayer

            LinearGradient(
                colors: [Color.black.opacity(0.58), Color.clear, Color.black.opacity(0.80)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
            .allowsHitTesting(false)

            VStack(spacing: 0) {
                topBar
                Spacer()
                scanFrame
                Spacer()
                bottomPanel
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 16)
        }
        .onAppear {
            model.start()
            withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true)) {
                laserOffset = 80
            }
            if let initialBarcode, !initialBarcode.isEmpty {
                model.manualCode = initialBarcode
                model.lookup(initialBarcode)
            }
        }
        .onDisappear {
            model.stop()
        }
        .sheet(isPresented: $showCustomFood) {
            CustomFoodSheet(initialMoment: moment)
                .environmentObject(store)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
                .presentationCornerRadius(30)
        }
    }

    // MARK: Caméra

    @ViewBuilder
    private var cameraLayer: some View {
        switch model.status {
        case .running:
            CameraPreview(session: model.session)
                .ignoresSafeArea()
        default:
            ZStack {
                LinearGradient(
                    colors: [Color(hex: "#0b1120"), Color(hex: "#111827")],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()

                VStack(spacing: 12) {
                    Image(systemName: "barcode.viewfinder")
                        .font(.system(size: 46, weight: .thin))
                        .foregroundStyle(Color.white.opacity(0.25))
                    Text(statusMessage)
                        .font(AppTheme.caption(11))
                        .foregroundStyle(Color.white.opacity(0.62))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 40)
                }
            }
        }
    }

    private var statusMessage: String {
        switch model.status {
        case .idle: return "Initialisation de la caméra…"
        case .running: return ""
        case .denied: return "Accès caméra refusé. Autorisez la caméra dans Réglages ou saisissez le code-barres à la main."
        case .unavailable(let message): return message
        }
    }

    // MARK: En-tête

    private var topBar: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("Scanner")
                    .font(AppTheme.title(20))
                    .foregroundStyle(.white)
                Text("Code-barres, EAN-13, QR ou Data Matrix")
                    .font(AppTheme.caption(10))
                    .foregroundStyle(Color.white.opacity(0.6))
            }
            Spacer()
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(10)
                    .background(Circle().fill(Color.white.opacity(0.14)))
            }
            .buttonStyle(.plain)
        }
        .padding(.top, 14)
    }

    // MARK: Cadre de visée

    private var scanFrame: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(Color.white.opacity(0.25), lineWidth: 1)
                .frame(width: 262, height: 190)

            cornerBrackets

            if model.status == .running {
                Rectangle()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(hex: "#38bdf8").opacity(0),
                                Color(hex: "#38bdf8"),
                                Color(hex: "#ec4899"),
                                Color(hex: "#38bdf8").opacity(0)
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: 230, height: 2)
                    .shadow(color: Color(hex: "#38bdf8").opacity(0.9), radius: 8)
                    .offset(y: laserOffset)
                    .mask {
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .frame(width: 250, height: 180)
                    }
            }

            if model.isProcessing {
                VStack(spacing: 8) {
                    ProgressView().tint(.white)
                    Text("Recherche Open Food Facts…")
                        .font(AppTheme.caption(10))
                        .foregroundStyle(.white)
                }
                .padding(16)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
            }
        }
        .frame(height: 210)
    }

    private var cornerBrackets: some View {
        ZStack {
            ForEach(0..<4, id: \.self) { index in
                CornerShape()
                    .stroke(
                        LinearGradient(
                            colors: [Color(hex: "#38bdf8"), Color(hex: "#6366f1")],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        style: StrokeStyle(lineWidth: 3, lineCap: .round)
                    )
                    .frame(width: 34, height: 34)
                    .rotationEffect(.degrees(Double(index) * 90))
                    .offset(
                        x: index == 0 || index == 3 ? -114 : 114,
                        y: index < 2 ? -78 : 78
                    )
            }
        }
    }

    // MARK: Panneau bas

    @ViewBuilder
    private var bottomPanel: some View {
        if let product = model.product {
            productCard(product)
        } else {
            VStack(spacing: 12) {
                HStack(spacing: 9) {
                    Image(systemName: "keyboard")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Color(hex: "#38bdf8"))
                    TextField("Saisir le code-barres", text: $model.manualCode)
                        .font(AppTheme.body(13))
                        .foregroundStyle(.white)
                        .keyboardType(.numberPad)
                        .autocorrectionDisabled()
                    Button("Chercher") {
                        model.lookup(model.manualCode)
                    }
                    .font(AppTheme.caption(11))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(Capsule().fill(AppTheme.brandGradientHorizontal))
                    .disabled(model.manualCode.filter(\.isNumber).count < 8)
                    .opacity(model.manualCode.filter(\.isNumber).count < 8 ? 0.5 : 1)
                }
                .padding(11)
                .background {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(.ultraThinMaterial)
                        .overlay {
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(Color.white.opacity(0.06))
                        }
                        .overlay {
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .strokeBorder(Color.white.opacity(0.18), lineWidth: 1)
                        }
                }

                if let error = model.errorMessage {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(alignment: .top, spacing: 8) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(Color(hex: "#fbbf24"))
                            Text(error)
                                .font(AppTheme.caption(10))
                                .foregroundStyle(Color.white.opacity(0.78))
                                .fixedSize(horizontal: false, vertical: true)
                            Spacer(minLength: 0)
                        }
                        HStack(spacing: 8) {
                            Button("Réessayer") {
                                model.lookup(model.manualCode)
                            }
                            .buttonStyle(GlassButtonStyle())
                            Button("Saisir manuellement") {
                                showCustomFood = true
                            }
                            .buttonStyle(GlassButtonStyle(filled: true))
                        }
                    }
                    .padding(12)
                    .background {
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(Color.white.opacity(0.08))
                    }
                }

                Text("Les produits sont interrogés en direct dans la base publique Open Food Facts. Aucun produit de démonstration n’est intégré. Aucune image n’est stockée ni transmise.")
                    .font(AppTheme.caption(9))
                    .foregroundStyle(Color.white.opacity(0.42))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func productCard(_ product: BarcodeProduct) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Color.white.opacity(0.12))
                    Text(product.icon)
                        .font(.system(size: 26))
                }
                .frame(width: 50, height: 50)

                VStack(alignment: .leading, spacing: 2) {
                    Text(product.name)
                        .font(AppTheme.headline(14))
                        .foregroundStyle(.white)
                        .lineLimit(2)
                    Text("\(product.brand) • \(product.servingLabel)")
                        .font(AppTheme.caption(10))
                        .foregroundStyle(Color.white.opacity(0.62))
                        .lineLimit(1)
                }

                Spacer(minLength: 0)

                Text(product.nutriScore)
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .frame(width: 24, height: 24)
                    .background(Circle().fill(product.accent.color))
            }

            HStack(spacing: 8) {
                scannedStat("\(HealthFormatter.number(product.nutrients.calories))", "kcal", .orange)
                scannedStat("\(HealthFormatter.number(product.nutrients.protein, decimals: 1))", "prot.", .rose)
                scannedStat("\(HealthFormatter.number(product.nutrients.carbs, decimals: 1))", "gluc.", .amber)
                scannedStat("\(HealthFormatter.number(product.nutrients.fat, decimals: 1))", "lip.", .sky)
            }

            Picker("Moment", selection: $moment) {
                ForEach(MealMoment.allCases) { moment in
                    Text(moment.shortLabel).tag(moment)
                }
            }
            .pickerStyle(.segmented)

            HStack(spacing: 8) {
                Button {
                    model.reset()
                } label: {
                    Label("Rescanner", systemImage: "arrow.clockwise")
                        .font(AppTheme.caption(12))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 11)
                        .background {
                            Capsule().fill(Color.white.opacity(0.14))
                        }
                }
                .buttonStyle(.plain)

                Button {
                    store.recordScannedProduct(product)
                    store.addNutritionEntry(product.entry(moment: moment))
                    Haptics.success()
                    dismiss()
                } label: {
                    Label("Ajouter au journal", systemImage: "plus")
                        .font(AppTheme.caption(12))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 11)
                        .frame(maxWidth: .infinity)
                        .background {
                            Capsule().fill(AppTheme.brandGradientHorizontal)
                        }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(14)
        .background {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay {
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .fill(Color.white.opacity(0.06))
                }
                .overlay {
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.18), lineWidth: 1)
                }
        }
    }

    private func scannedStat(_ value: String, _ label: String, _ accent: AccentToken) -> some View {
        VStack(spacing: 1) {
            Text(value)
                .font(AppTheme.number(13))
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(label)
                .font(AppTheme.caption(8))
                .foregroundStyle(accent.color)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 7)
        .background {
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .fill(Color.white.opacity(0.08))
        }
    }
}

// MARK: - Forme de coin

struct CornerShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY + 8))
        path.addQuadCurve(
            to: CGPoint(x: rect.minX + 8, y: rect.minY),
            control: CGPoint(x: rect.minX, y: rect.minY)
        )
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        return path
    }
}
