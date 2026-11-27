import SwiftUI

// MARK: - Détail d'une métrique

struct MetricDetailView: View {
    @EnvironmentObject private var store: AppStore
    let metric: MetricDefinition

    @State private var points: [MetricPoint] = []
    @State private var isLoadingSeries = false
    @State private var showManualSheet = false

    private var category: HealthCategory? {
        HealthCatalog.category(for: metric.id)
    }

    private var accent: AccentToken {
        category?.accent ?? .indigo
    }

    private var reading: MetricReading {
        store.displayReading(for: metric)
    }

    private var manualHistory: [ManualReading] {
        (store.manualReadings[metric.id] ?? []).sorted { $0.date > $1.date }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                hero
                if metric.kind == .clinical {
                    clinicalNotice
                } else {
                    chartCard
                    statsCard
                }
                if metric.isWritable || metric.kind == .manual || metric.kind == .category {
                    actionCard
                }
                if !manualHistory.isEmpty {
                    historyCard
                }
                infoCard
            }
            .padding(.horizontal, 18)
            .padding(.top, 8)
            .padding(.bottom, 44)
        }
        .background(LiquidBackground(accent: accent).ignoresSafeArea())
        .navigationTitle(metric.name)
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await loadSeries()
        }
        .sheet(isPresented: $showManualSheet) {
            ManualEntrySheet(metric: metric)
                .environmentObject(store)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
                .presentationCornerRadius(28)
        }
    }

    // MARK: En-tête

    private var hero: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                IconBubble(icon: metric.symbol, accent: accent, size: 46)
                VStack(alignment: .leading, spacing: 2) {
                    Text(metric.name)
                        .font(AppTheme.title(19))
                        .foregroundStyle(AppTheme.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("\(metric.group) • \(metric.kind.label)")
                        .font(AppTheme.caption(11))
                        .foregroundStyle(AppTheme.textTertiary)
                }
                Spacer(minLength: 0)
            }

            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(ReadingFormatter.valueText(for: metric, reading: reading))
                    .font(AppTheme.number(38))
                    .foregroundStyle(AppTheme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                if let unit = ReadingFormatter.unitText(for: metric, reading: reading) {
                    Text(unit)
                        .font(AppTheme.title(16))
                        .foregroundStyle(AppTheme.textTertiary)
                }
                Spacer()
            }

            HStack(spacing: 8) {
                SourceBadge(reading: reading)
                if let date = reading.date {
                    Text(HealthFormatter.relativeDay(date) + " à " + HealthFormatter.time(date))
                        .font(AppTheme.caption(10))
                        .foregroundStyle(AppTheme.textTertiary)
                }
                Spacer()
                if isLoadingSeries {
                    ProgressView()
                        .scaleEffect(0.7)
                }
            }

            if let note = reading.note, reading.source == .unavailable {
                Text(note)
                    .font(AppTheme.caption(11))
                    .foregroundStyle(AppTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .glassCard(tint: accent.color)
    }

    // MARK: Graphique

    private var chartCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("7 derniers jours")
                    .font(AppTheme.headline(14))
                    .foregroundStyle(AppTheme.textPrimary)
                Spacer()
                Text(metric.aggregation == .sum ? "Total quotidien" : "Valeur")
                    .font(AppTheme.caption(10))
                    .foregroundStyle(AppTheme.textTertiary)
            }

            DetailChart(points: points, accent: accent, decimals: decimals)

            HStack {
                ForEach(points.suffix(7)) { point in
                    Text(HealthFormatter.shortDay(point.date))
                        .font(AppTheme.caption(9))
                        .foregroundStyle(AppTheme.textTertiary)
                        .frame(maxWidth: .infinity)
                }
            }
        }
        .glassCard(tint: accent.color)
    }

    private var statsCard: some View {
        let values = points.map(\.value)
        let minimum = values.min() ?? 0
        let maximum = values.max() ?? 0
        let average = values.isEmpty ? 0 : values.reduce(0, +) / Double(values.count)

        return HStack(spacing: 8) {
            statBlock(title: "Minimum", value: HealthFormatter.value(minimum, unit: metric.unit, decimals: decimals), accent: .sky)
            statBlock(title: "Moyenne", value: HealthFormatter.value(average, unit: metric.unit, decimals: decimals), accent: accent)
            statBlock(title: "Maximum", value: HealthFormatter.value(maximum, unit: metric.unit, decimals: decimals), accent: .rose)
        }
    }

    private func statBlock(title: String, value: String, accent: AccentToken) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(AppTheme.caption(9))
                .foregroundStyle(AppTheme.textTertiary)
            Text(value)
                .font(AppTheme.number(14))
                .foregroundStyle(AppTheme.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.55)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background {
            RoundedRectangle(cornerRadius: 13, style: .continuous)
                .fill(accent.color.opacity(0.10))
                .overlay {
                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                        .strokeBorder(accent.color.opacity(0.18), lineWidth: 1)
                }
        }
    }

    // MARK: Action

    private var actionCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Ajouter une mesure")
                .font(AppTheme.headline(14))
                .foregroundStyle(AppTheme.textPrimary)

            if metric.kind == .category {
                let options = store.health.categoryOptions(for: metric)
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                    ForEach(options) { option in
                        Button {
                            store.saveCategory(metric: metric, option: option)
                            Haptics.success()
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: "checkmark.circle")
                                    .font(.system(size: 11, weight: .semibold))
                                Text(option.label)
                                    .font(AppTheme.caption(12))
                                    .lineLimit(1)
                                Spacer(minLength: 0)
                            }
                            .foregroundStyle(accent.color)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 9)
                            .background {
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(accent.color.opacity(0.11))
                                    .overlay {
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .strokeBorder(accent.color.opacity(0.22), lineWidth: 1)
                                    }
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
            } else if metric.kind == .quantity || metric.kind == .manual {
                Button {
                    showManualSheet = true
                } label: {
                    Label("Saisir \(metric.unit.map { "en \($0)" } ?? "une valeur")", systemImage: "square.and.pencil")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(GlassButtonStyle(filled: true))
            } else {
                Text("Cette métrique est fournie par Apple Santé en lecture seule.")
                    .font(AppTheme.caption(11))
                    .foregroundStyle(AppTheme.textTertiary)
            }
        }
        .glassCard()
    }

    // MARK: Historique local

    private var historyCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Historique de saisie")
                .font(AppTheme.headline(14))
                .foregroundStyle(AppTheme.textPrimary)

            VStack(spacing: 0) {
                ForEach(Array(manualHistory.prefix(8).enumerated()), id: \.element.id) { index, entry in
                    HStack {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(entry.text ?? HealthFormatter.value(entry.value ?? 0, unit: metric.unit, decimals: decimals))
                                .font(AppTheme.headline(13))
                                .foregroundStyle(AppTheme.textPrimary)
                            Text(HealthFormatter.date(entry.date) + " • " + HealthFormatter.time(entry.date))
                                .font(AppTheme.caption(10))
                                .foregroundStyle(AppTheme.textTertiary)
                        }
                        Spacer()
                        Image(systemName: entry.source == "Saisie locale" ? "square.and.pencil" : "heart.fill")
                            .font(.system(size: 11))
                            .foregroundStyle(AppTheme.textTertiary)
                    }
                    .padding(.vertical, 8)
                    if index < min(manualHistory.count, 8) - 1 {
                        Divider().overlay(AppTheme.borderSubtle)
                    }
                }
            }
        }
        .glassCard()
    }

    // MARK: Dossiers cliniques

    private var clinicalNotice: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "lock.shield.fill")
                    .foregroundStyle(accent.color)
                Text("Donnée protégée")
                    .font(AppTheme.headline(14))
                    .foregroundStyle(AppTheme.textPrimary)
            }
            Text("Les dossiers cliniques (analyses, vaccinations, ordonnances) exigent l’entitlement « Dossiers de santé » d’Apple et un profil de provisionnement compatible. SparkTrack ne les demande pas par défaut et affiche cet état au lieu de provoquer une erreur.")
                .font(AppTheme.caption(11))
                .foregroundStyle(AppTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .glassCard(tint: accent.color)
    }

    // MARK: Info

    private var infoCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "info.circle.fill")
                    .font(.system(size: 11))
                    .foregroundStyle(AppTheme.textTertiary)
                Text("Détails techniques")
                    .font(AppTheme.caption(11))
                    .foregroundStyle(AppTheme.textSecondary)
            }
            if let identifier = metric.hkIdentifier {
                Text(identifier)
                    .font(AppTheme.mono(11))
                    .foregroundStyle(AppTheme.textTertiary)
                    .textSelection(.enabled)
            } else {
                Text("Aucun identifiant HealthKit — donnée locale ou calculée.")
                    .font(AppTheme.caption(11))
                    .foregroundStyle(AppTheme.textTertiary)
            }
            if let note = metric.note {
                Text(note)
                    .font(AppTheme.caption(11))
                    .foregroundStyle(AppTheme.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Text(metric.isWritable ? "Lecture et écriture autorisées." : "Lecture seule dans cette configuration.")
                .font(AppTheme.caption(10))
                .foregroundStyle(AppTheme.textTertiary)
        }
        .glassCard(radius: 18, padding: 14)
    }

    // MARK: Données

    private var decimals: Int {
        guard let unit = metric.unit else { return 0 }
        switch unit {
        case "kg", "cm", "km/h", "km", "m", "°C", "mg/dL", "L", "L/min", "mL/kg/min", "kcal/h/kg", "µS", "g", "mg", "µg", "%":
            return 1
        default:
            return 0
        }
    }

    private func loadSeries() async {
        guard metric.kind == .quantity || metric.kind == .manual else {
            points = []
            return
        }
        isLoadingSeries = true
        defer { isLoadingSeries = false }

        if !store.isDemoMode, store.healthAvailable {
            let series = await store.health.dailySeries(for: metric, days: 7)
            if !series.isEmpty {
                points = series
                return
            }
        }
        points = Self.demoSeries(for: metric)
    }

    static func demoSeries(for metric: MetricDefinition) -> [MetricPoint] {
        let base = metric.demoValue ?? 50
        let calendar = Calendar.current
        let factors: [Double] = [0.86, 0.93, 0.90, 1.02, 0.97, 1.05, 1.0]
        return factors.enumerated().compactMap { index, factor in
            guard let date = calendar.date(byAdding: .day, value: index - 6, to: Date()) else { return nil }
            return MetricPoint(date: calendar.startOfDay(for: date), value: base * factor)
        }
    }
}

// MARK: - Graphique détaillé

struct DetailChart: View {
    var points: [MetricPoint]
    var accent: AccentToken
    var decimals: Int = 1

    private var values: [Double] { points.map(\.value) }

    private var minValue: Double { values.min() ?? 0 }
    private var maxValue: Double { values.max() ?? 1 }

    var body: some View {
        GeometryReader { proxy in
            let height = proxy.size.height
            let width = proxy.size.width
            let span = max(maxValue - minValue, 0.0001)
            let stepX = values.count > 1 ? width / CGFloat(values.count - 1) : width

            ZStack(alignment: .topLeading) {
                // Grille
                VStack(spacing: 0) {
                    ForEach(0..<4, id: \.self) { _ in
                        Rectangle()
                            .fill(AppTheme.borderSubtle)
                            .frame(height: 0.5)
                        Spacer(minLength: 0)
                    }
                }

                if values.count > 1 {
                    // Aire
                    Path { path in
                        path.move(to: CGPoint(x: 0, y: height))
                        for (index, value) in values.enumerated() {
                            let x = CGFloat(index) * stepX
                            let y = height - CGFloat((value - minValue) / span) * (height - 12) - 6
                            path.addLine(to: CGPoint(x: x, y: y))
                        }
                        path.addLine(to: CGPoint(x: width, y: height))
                        path.closeSubpath()
                    }
                    .fill(
                        LinearGradient(
                            colors: [accent.color.opacity(0.35), accent.color.opacity(0.02)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )

                    // Ligne
                    Path { path in
                        for (index, value) in values.enumerated() {
                            let x = CGFloat(index) * stepX
                            let y = height - CGFloat((value - minValue) / span) * (height - 12) - 6
                            if index == 0 {
                                path.move(to: CGPoint(x: x, y: y))
                            } else {
                                let previousX = CGFloat(index - 1) * stepX
                                let previousValue = values[index - 1]
                                let previousY = height - CGFloat((previousValue - minValue) / span) * (height - 12) - 6
                                let midX = (previousX + x) / 2
                                path.addCurve(
                                    to: CGPoint(x: x, y: y),
                                    control1: CGPoint(x: midX, y: previousY),
                                    control2: CGPoint(x: midX, y: y)
                                )
                            }
                        }
                    }
                    .stroke(
                        LinearGradient(colors: accent.gradient, startPoint: .leading, endPoint: .trailing),
                        style: StrokeStyle(lineWidth: 2.6, lineCap: .round, lineJoin: .round)
                    )

                    // Points
                    ForEach(Array(values.enumerated()), id: \.offset) { index, value in
                        let x = CGFloat(index) * stepX
                        let y = height - CGFloat((value - minValue) / span) * (height - 12) - 6
                        Circle()
                            .fill(accent.color)
                            .frame(width: index == values.count - 1 ? 8 : 5, height: index == values.count - 1 ? 8 : 5)
                            .overlay {
                                Circle().stroke(Color.white.opacity(0.8), lineWidth: 1)
                            }
                            .position(x: x, y: y)
                    }
                } else {
                    Text("Pas assez de données")
                        .font(AppTheme.caption(11))
                        .foregroundStyle(AppTheme.textTertiary)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
        }
        .frame(height: 140)
    }
}

// MARK: - Saisie manuelle

struct ManualEntrySheet: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    let metric: MetricDefinition

    @State private var text: String = ""
    @State private var date: Date = Date()
    @State private var showConfirmation = false

    private var accent: AccentToken {
        HealthCatalog.category(for: metric.id)?.accent ?? .indigo
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    HStack(spacing: 12) {
                        IconBubble(icon: metric.symbol, accent: accent, size: 44)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(metric.name)
                                .font(AppTheme.title(18))
                                .foregroundStyle(AppTheme.textPrimary)
                            Text(metric.group)
                                .font(AppTheme.caption(11))
                                .foregroundStyle(AppTheme.textTertiary)
                        }
                        Spacer()
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Valeur" + (metric.unit.map { " (\($0))" } ?? ""))
                            .font(AppTheme.caption(11))
                            .foregroundStyle(AppTheme.textSecondary)
                        TextField("0", text: $text)
                            .font(AppTheme.number(30))
                            .foregroundStyle(AppTheme.textPrimary)
                            .keyboardType(.decimalPad)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 12)
                            .background {
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .fill(AppTheme.surface)
                                    .overlay {
                                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                                            .strokeBorder(AppTheme.border, lineWidth: 1)
                                    }
                            }
                    }

                    DatePicker(
                        "Date & heure",
                        selection: $date,
                        in: ...Date(),
                        displayedComponents: [.date, .hourAndMinute]
                    )
                    .font(AppTheme.body(14))
                    .foregroundStyle(AppTheme.textPrimary)
                    .tint(accent.color)

                    if let note = metric.note {
                        Text(note)
                            .font(AppTheme.caption(10))
                            .foregroundStyle(AppTheme.textTertiary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Button {
                        save()
                    } label: {
                        Label("Enregistrer", systemImage: "checkmark")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(GlassButtonStyle(filled: true))
                    .disabled(parsedValue == nil)
                    .opacity(parsedValue == nil ? 0.5 : 1)

                    if !store.isDemoMode && store.healthAvailable {
                        Text("La valeur sera aussi écrite dans Apple Santé lorsque le type est accessible en écriture.")
                            .font(AppTheme.caption(10))
                            .foregroundStyle(AppTheme.textTertiary)
                    }
                }
                .padding(20)
            }
            .background(LiquidBackground(accent: accent).ignoresSafeArea())
            .navigationTitle("Nouvelle mesure")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annuler") { dismiss() }
                        .foregroundStyle(AppTheme.textSecondary)
                }
            }
            .onAppear {
                if text.isEmpty, let demo = metric.demoValue {
                    text = HealthFormatter.number(demo, decimals: 1)
                }
            }
        }
    }

    private var parsedValue: Double? {
        let normalized = text
            .replacingOccurrences(of: ",", with: ".")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard let value = Double(normalized), value.isFinite else { return nil }
        return value
    }

    private func save() {
        guard let value = parsedValue else { return }
        store.saveManual(metric: metric, value: value, text: nil, date: date)
        Haptics.success()
        dismiss()
    }
}
