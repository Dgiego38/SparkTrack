import SwiftUI

// MARK: - Ajout rapide

struct QuickAddSheet: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var tab: QuickAddTab = .scan
    @State private var showScanner = false
    @State private var manualMetric: MetricDefinition?
    @State private var symptomMetric: MetricDefinition?
    @State private var searchQuery: String = ""
    @State private var metricQuery: String = ""

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                tabStrip
                    .padding(.horizontal, 16)
                    .padding(.top, 6)
                    .padding(.bottom, 10)

                ScrollView(showsIndicators: false) {
                    Group {
                        switch tab {
                        case .scan:
                            scanTab
                        case .search:
                            searchTab
                        case .manual:
                            manualTab
                        case .sport:
                            sportTab
                        case .symptom:
                            symptomTab
                        case .hygiene:
                            hygieneTab
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.bottom, 30)
                }
            }
            .background(LiquidBackground(accent: accent).ignoresSafeArea())
            .navigationTitle("Ajout rapide")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Fermer") { dismiss() }
                        .foregroundStyle(AppTheme.textSecondary)
                }
            }
            .onAppear { tab = store.quickAddTab }
            .sheet(isPresented: $showScanner) {
                ScannerView()
                    .environmentObject(store)
                    .presentationDetents([.large])
                    .presentationDragIndicator(.visible)
                    .presentationCornerRadius(30)
            }
            .sheet(item: $manualMetric) { metric in
                ManualEntrySheet(metric: metric)
                    .environmentObject(store)
                    .presentationDetents([.medium, .large])
                    .presentationDragIndicator(.visible)
                    .presentationCornerRadius(28)
            }
            .sheet(item: $symptomMetric) { metric in
                SymptomSeveritySheet(metric: metric)
                    .environmentObject(store)
                    .presentationDetents([.height(430)])
                    .presentationDragIndicator(.visible)
                    .presentationCornerRadius(28)
            }
        }
    }

    private var accent: AccentToken {
        switch tab {
        case .scan: return .sky
        case .search: return .mint
        case .manual: return .indigo
        case .sport: return .orange
        case .symptom: return .rose
        case .hygiene: return .teal
        }
    }

    // MARK: Onglets

    private var tabStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 7) {
                ForEach(QuickAddTab.allCases) { item in
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            tab = item
                        }
                        Haptics.selection()
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: item.icon)
                                .font(.system(size: 10, weight: .semibold))
                            Text(item.longLabel)
                                .font(AppTheme.caption(11))
                                .lineLimit(1)
                        }
                        .foregroundStyle(tab == item ? .white : AppTheme.textSecondary)
                        .padding(.horizontal, 11)
                        .padding(.vertical, 8)
                        .background {
                            Capsule(style: .continuous)
                                .fill(
                                    tab == item
                                        ? AnyShapeStyle(LinearGradient(colors: accent.gradient, startPoint: .leading, endPoint: .trailing))
                                        : AnyShapeStyle(AppTheme.surfaceStrong)
                                )
                                .overlay {
                                    Capsule(style: .continuous)
                                        .strokeBorder(tab == item ? Color.white.opacity(0.3) : AppTheme.borderSubtle, lineWidth: 1)
                                }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.vertical, 1)
        }
    }

    // MARK: Scan

    private var scanTab: some View {
        VStack(alignment: .leading, spacing: 14) {
            Button {
                showScanner = true
            } label: {
                HStack(spacing: 12) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(Color(hex: "#38bdf8").opacity(0.16))
                        Image(systemName: "barcode.viewfinder")
                            .font(.system(size: 22, weight: .semibold))
                            .foregroundStyle(Color(hex: "#38bdf8"))
                    }
                    .frame(width: 52, height: 52)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Scanner un code-barres")
                            .font(AppTheme.title(16))
                            .foregroundStyle(AppTheme.textPrimary)
                        Text("EAN-13, QR, Data Matrix — caméra arrière")
                            .font(AppTheme.caption(10))
                            .foregroundStyle(AppTheme.textTertiary)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(AppTheme.textTertiary)
                }
                .glassCard(tint: Color(hex: "#38bdf8"))
            }
            .buttonStyle(.plain)

            if store.scannedProducts.isEmpty {
                HStack(spacing: 10) {
                    Image(systemName: "info.circle.fill")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(AppTheme.textTertiary)
                    Text("Aucun produit scanné. Les produits sont interrogés en direct dans Open Food Facts ; aucun produit de démonstration n’est intégré.")
                        .font(AppTheme.caption(10))
                        .foregroundStyle(AppTheme.textTertiary)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                }
                .padding(12)
                .background {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(AppTheme.surfaceSubtle)
                }
            } else {
                Text("Produits scannés")
                    .font(AppTheme.headline(14))
                    .foregroundStyle(AppTheme.textPrimary)

                ForEach(store.scannedProducts) { product in
                    Button {
                        store.addNutritionEntry(product.entry(moment: .snack))
                        Haptics.success()
                        dismiss()
                    } label: {
                        HStack(spacing: 11) {
                            Text(product.icon)
                                .font(.system(size: 20))
                                .frame(width: 38, height: 38)
                                .background {
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .fill(AppTheme.surfaceSubtle)
                                }
                            VStack(alignment: .leading, spacing: 1) {
                                Text(product.name)
                                    .font(AppTheme.headline(12))
                                    .foregroundStyle(AppTheme.textPrimary)
                                    .lineLimit(1)
                                Text("\(product.brand) • \(product.servingLabel)")
                                    .font(AppTheme.caption(9))
                                    .foregroundStyle(AppTheme.textTertiary)
                                    .lineLimit(1)
                            }
                            Spacer()
                            VStack(alignment: .trailing, spacing: 0) {
                                Text(HealthFormatter.number(product.nutrients.calories))
                                    .font(AppTheme.number(13))
                                    .foregroundStyle(AppTheme.textPrimary)
                                Text("kcal")
                                    .font(AppTheme.caption(8))
                                    .foregroundStyle(AppTheme.textTertiary)
                            }
                        }
                        .padding(9)
                        .background {
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(AppTheme.surface)
                                .overlay {
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .strokeBorder(AppTheme.border, lineWidth: 1)
                                }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: Recherche

    private var searchTab: some View {
        VStack(alignment: .leading, spacing: 12) {
            searchField("Poulet, riz, avocat…", text: $searchQuery)

            ForEach(FoodDatabase.search(searchQuery)) { item in
                Button {
                    store.addNutritionEntry(item.entry(quantity: item.defaultQuantity, moment: momentForNow()))
                    Haptics.success()
                    dismiss()
                } label: {
                    HStack(spacing: 11) {
                        Text(item.emoji)
                            .font(.system(size: 20))
                            .frame(width: 38, height: 38)
                            .background {
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(AppTheme.surfaceSubtle)
                            }
                        VStack(alignment: .leading, spacing: 1) {
                            Text(item.name)
                                .font(AppTheme.headline(12))
                                .foregroundStyle(AppTheme.textPrimary)
                                .lineLimit(1)
                            Text("\(HealthFormatter.number(item.per100.calories)) kcal / 100 \(item.unit) • portion \(HealthFormatter.number(item.defaultQuantity)) \(item.unit)")
                                .font(AppTheme.caption(9))
                                .foregroundStyle(AppTheme.textTertiary)
                                .lineLimit(1)
                        }
                        Spacer()
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 16))
                            .foregroundStyle(Color(hex: "#4ade80"))
                    }
                    .padding(9)
                    .background {
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(AppTheme.surface)
                            .overlay {
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .strokeBorder(AppTheme.border, lineWidth: 1)
                            }
                    }
                }
                .buttonStyle(.plain)
            }

            Text("Touchez un aliment pour l’ajouter avec sa portion par défaut. Les totaux se mettent à jour immédiatement.")
                .font(AppTheme.caption(10))
                .foregroundStyle(AppTheme.textTertiary)
        }
    }

    // MARK: Manuel

    private var manualTab: some View {
        VStack(alignment: .leading, spacing: 12) {
            searchField("Métrique (poids, tension, glycémie…)", text: $metricQuery)

            let categories = HealthCatalog.search(metricQuery)
            if categories.isEmpty {
                EmptyStateView(
                    icon: "square.and.pencil",
                    title: "Aucune métrique",
                    message: "Essayez « poids », « tension », « humeur » ou « vitamine ».",
                    accent: .indigo
                )
            } else {
                ForEach(categories) { category in
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 6) {
                            Image(systemName: category.icon)
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(category.accent.color)
                            Text(category.shortTitle)
                                .font(AppTheme.headline(12))
                                .foregroundStyle(AppTheme.textSecondary)
                        }

                        ForEach(category.metrics.prefix(6)) { metric in
                            Button {
                                manualMetric = metric
                            } label: {
                                HStack(spacing: 9) {
                                    IconBubble(icon: metric.symbol, accent: category.accent, size: 30)
                                    VStack(alignment: .leading, spacing: 0) {
                                        Text(metric.name)
                                            .font(AppTheme.body(12))
                                            .foregroundStyle(AppTheme.textPrimary)
                                            .lineLimit(1)
                                        Text(metric.unit ?? metric.kind.label)
                                            .font(AppTheme.caption(9))
                                            .foregroundStyle(AppTheme.textTertiary)
                                    }
                                    Spacer()
                                    Image(systemName: "plus.circle")
                                        .font(.system(size: 14))
                                        .foregroundStyle(category.accent.color)
                                }
                                .padding(8)
                                .background {
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .fill(AppTheme.surface)
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.bottom, 4)
                }
            }
        }
    }

    // MARK: Sport

    private var sportTab: some View {
        VStack(alignment: .leading, spacing: 12) {
            WorkoutFormView { entry in
                store.addWorkout(entry)
                dismiss()
            }
        }
    }

    // MARK: Symptômes

    private var symptomTab: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("\(HealthCatalog.symptomMetrics.count) symptômes suivis")
                .font(AppTheme.caption(11))
                .foregroundStyle(AppTheme.textTertiary)

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                ForEach(HealthCatalog.symptomMetrics) { metric in
                    Button {
                        symptomMetric = metric
                    } label: {
                        HStack(spacing: 7) {
                            Image(systemName: metric.symbol)
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(Color(hex: "#fb7185"))
                                .frame(width: 18)
                            Text(metric.name)
                                .font(AppTheme.caption(11))
                                .foregroundStyle(AppTheme.textPrimary)
                                .lineLimit(2)
                                .multilineTextAlignment(.leading)
                            Spacer(minLength: 0)
                        }
                        .padding(9)
                        .frame(maxWidth: .infinity, minHeight: 46, alignment: .leading)
                        .background {
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(AppTheme.surface)
                                .overlay {
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .strokeBorder(AppTheme.border, lineWidth: 1)
                                }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: Hygiène

    private var hygieneTab: some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(HygieneKind.allCases, id: \.rawValue) { kind in
                Button {
                    store.addHygiene(
                        kind: kind,
                        name: defaultName(for: kind),
                        detail: defaultDetail(for: kind)
                    )
                    Haptics.success()
                    dismiss()
                } label: {
                    HStack(spacing: 11) {
                        IconBubble(icon: kind.icon, accent: kind.accent, size: 38)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(kind.label)
                                .font(AppTheme.headline(13))
                                .foregroundStyle(AppTheme.textPrimary)
                            Text(defaultDetail(for: kind))
                                .font(AppTheme.caption(10))
                                .foregroundStyle(AppTheme.textTertiary)
                        }
                        Spacer()
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 17))
                            .foregroundStyle(kind.accent.color)
                    }
                    .padding(10)
                    .background {
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(AppTheme.surface)
                            .overlay {
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .strokeBorder(AppTheme.border, lineWidth: 1)
                            }
                    }
                }
                .buttonStyle(.plain)
            }

            Text("Les lavages des mains et brossages sont aussi écrits dans Apple Santé lorsque disponible. Les médicaments, vitamines et l’alcool restent des journaux locaux.")
                .font(AppTheme.caption(10))
                .foregroundStyle(AppTheme.textTertiary)
                .padding(.top, 4)
        }
    }

    private func defaultName(for kind: HygieneKind) -> String {
        switch kind {
        case .handwashing: return "Lavage des mains"
        case .toothbrushing: return "Brossage des dents"
        case .medication: return "Prise de médicament"
        case .vitamins: return "Complément"
        case .insulin: return "Injection d’insuline"
        case .alcohol: return "Verre d’alcool"
        }
    }

    private func defaultDetail(for kind: HygieneKind) -> String {
        switch kind {
        case .handwashing: return "20 secondes"
        case .toothbrushing: return "2 minutes"
        case .medication: return "1 prise"
        case .vitamins: return "1 prise"
        case .insulin: return "1 unité"
        case .alcohol: return "1 verre standard"
        }
    }

    private func momentForNow() -> MealMoment {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<11: return .breakfast
        case 11..<15: return .lunch
        case 18..<22: return .dinner
        default: return .snack
        }
    }

    private func searchField(_ placeholder: String, text: Binding<String>) -> some View {
        HStack(spacing: 9) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(AppTheme.textTertiary)
            TextField(placeholder, text: text)
                .font(AppTheme.body(13))
                .foregroundStyle(AppTheme.textPrimary)
                .autocorrectionDisabled()
            if !text.wrappedValue.isEmpty {
                Button {
                    text.wrappedValue = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(AppTheme.textTertiary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 13)
        .padding(.vertical, 11)
        .background {
            RoundedRectangle(cornerRadius: 15, style: .continuous)
                .fill(AppTheme.surface)
                .overlay {
                    RoundedRectangle(cornerRadius: 15, style: .continuous)
                        .strokeBorder(AppTheme.border, lineWidth: 1)
                }
        }
    }
}

// MARK: - Sévérité d'un symptôme

struct SymptomSeveritySheet: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    let metric: MetricDefinition
    @State private var severity: Int = 3
    @State private var date: Date = Date()

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 11) {
                    IconBubble(icon: metric.symbol, accent: .rose, size: 42)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(metric.name)
                            .font(AppTheme.title(17))
                            .foregroundStyle(AppTheme.textPrimary)
                        Text("Intensité ressentie")
                            .font(AppTheme.caption(11))
                            .foregroundStyle(AppTheme.textTertiary)
                    }
                    Spacer()
                }

                VStack(spacing: 8) {
                    ForEach(1...5, id: \.self) { level in
                        Button {
                            severity = level
                            Haptics.selection()
                        } label: {
                            HStack(spacing: 10) {
                                Text("\(level)")
                                    .font(AppTheme.number(13))
                                    .foregroundStyle(severity == level ? .white : AppTheme.textSecondary)
                                    .frame(width: 24, height: 24)
                                    .background {
                                        Circle().fill(severity == level ? severityAccent(level).color : AppTheme.surfaceSubtle)
                                    }
                                Text(severityLabel(level))
                                    .font(AppTheme.body(13))
                                    .foregroundStyle(AppTheme.textPrimary)
                                Spacer()
                                if severity == level {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 11, weight: .bold))
                                        .foregroundStyle(severityAccent(level).color)
                                }
                            }
                            .padding(.horizontal, 11)
                            .padding(.vertical, 9)
                            .background {
                                RoundedRectangle(cornerRadius: 13, style: .continuous)
                                    .fill(severity == level ? severityAccent(level).color.opacity(0.12) : AppTheme.surfaceSubtle)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }

                DatePicker("Date", selection: $date, in: ...Date(), displayedComponents: [.date, .hourAndMinute])
                    .font(AppTheme.caption(12))
                    .tint(Color(hex: "#fb7185"))

                Button {
                    store.addSymptom(metric: metric, severity: severity)
                    Haptics.success()
                    dismiss()
                } label: {
                    Label("Enregistrer le symptôme", systemImage: "checkmark")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(GlassButtonStyle(filled: true))

                Spacer(minLength: 0)
            }
            .padding(18)
            .background(LiquidBackground(accent: .rose).ignoresSafeArea())
            .navigationTitle("Nouveau symptôme")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annuler") { dismiss() }
                        .foregroundStyle(AppTheme.textSecondary)
                }
            }
        }
    }

    private func severityLabel(_ level: Int) -> String {
        switch level {
        case 1: return "Très légère"
        case 2: return "Légère"
        case 3: return "Modérée"
        case 4: return "Importante"
        default: return "Sévère"
        }
    }

    private func severityAccent(_ level: Int) -> AccentToken {
        switch level {
        case 1, 2: return .mint
        case 3: return .amber
        default: return .rose
        }
    }
}

// MARK: - Formulaire sport

struct WorkoutFormView: View {
    var onSave: (WorkoutEntry) -> Void

    @State private var query: String = ""
    @State private var group: String = "Tous"
    @State private var activity: WorkoutActivity = WorkoutCatalog.defaultActivity
    @State private var duration: Double = 45
    @State private var energy: Double = 400
    @State private var distance: Double = 5
    @State private var hasDistance: Bool = true
    @State private var start: Date = Date()
    @State private var note: String = ""

    private var results: [WorkoutActivity] {
        WorkoutCatalog.search(query, group: group)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 11) {
                IconBubble(icon: activity.symbol, accent: .orange, size: 42)
                VStack(alignment: .leading, spacing: 1) {
                    Text(activity.name)
                        .font(AppTheme.title(17))
                        .foregroundStyle(AppTheme.textPrimary)
                    Text(activity.group)
                        .font(AppTheme.caption(10))
                        .foregroundStyle(AppTheme.textTertiary)
                }
                Spacer()
                TagPill(text: "\(WorkoutCatalog.all.count) sports", icon: "figure.run", accent: .orange)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 7) {
                    Button {
                        group = "Tous"
                    } label: {
                        TagPill(text: "Tous", accent: .orange, selected: group == "Tous")
                    }
                    .buttonStyle(.plain)
                    ForEach(WorkoutCatalog.groups, id: \.self) { item in
                        Button {
                            group = item
                        } label: {
                            TagPill(text: item, accent: .orange, selected: group == item)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            HStack(spacing: 9) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(AppTheme.textTertiary)
                TextField("Rechercher une discipline", text: $query)
                    .font(AppTheme.body(13))
                    .foregroundStyle(AppTheme.textPrimary)
                    .autocorrectionDisabled()
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(AppTheme.surface)
                    .overlay {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(AppTheme.border, lineWidth: 1)
                    }
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 7) {
                    ForEach(results.prefix(40)) { item in
                        Button {
                            activity = item
                            hasDistance = item.group == "Course & cardio" || item.group == "Eau" || item.group == "Plein air" || item.group == "Neige & glace"
                            Haptics.selection()
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: item.symbol)
                                    .font(.system(size: 10, weight: .semibold))
                                Text(item.name)
                                    .font(AppTheme.caption(11))
                                    .lineLimit(1)
                            }
                            .foregroundStyle(activity.id == item.id ? .white : AppTheme.textSecondary)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 7)
                            .background {
                                Capsule()
                                    .fill(activity.id == item.id ? AnyShapeStyle(LinearGradient(colors: AccentToken.orange.gradient, startPoint: .leading, endPoint: .trailing)) : AnyShapeStyle(AppTheme.surfaceSubtle))
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            VStack(spacing: 12) {
                sliderRow(title: "Durée", value: $duration, range: 5...240, step: 5, unit: "min", accent: .orange)
                sliderRow(title: "Énergie active", value: $energy, range: 20...1500, step: 10, unit: "kcal", accent: .rose)
                Toggle(isOn: $hasDistance) {
                    Text("Distance parcourue")
                        .font(AppTheme.caption(11))
                        .foregroundStyle(AppTheme.textSecondary)
                }
                .tint(Color(hex: "#fb923c"))
                if hasDistance {
                    sliderRow(title: "Distance", value: $distance, range: 0.2...80, step: 0.2, unit: "km", accent: .sky)
                }
                DatePicker("Début", selection: $start, in: ...Date(), displayedComponents: [.date, .hourAndMinute])
                    .font(AppTheme.caption(11))
                    .foregroundStyle(AppTheme.textSecondary)
                    .tint(Color(hex: "#fb923c"))
            }
            .padding(13)
            .background {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(AppTheme.surfaceSubtle)
            }

            TextField("Note (facultatif)", text: $note)
                .font(AppTheme.body(13))
                .foregroundStyle(AppTheme.textPrimary)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(AppTheme.surface)
                        .overlay {
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(AppTheme.border, lineWidth: 1)
                        }
                }

            Button {
                let entry = WorkoutEntry(
                    activityName: activity.name,
                    activityRawValue: activity.rawValue,
                    symbol: activity.symbol,
                    start: start,
                    durationMinutes: duration,
                    activeEnergy: energy,
                    distanceKilometers: hasDistance ? distance : nil,
                    note: note.isEmpty ? nil : note
                )
                onSave(entry)
            } label: {
                Label("Enregistrer la séance", systemImage: "checkmark")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(GlassButtonStyle(filled: true))
        }
    }

    private func sliderRow(
        title: String,
        value: Binding<Double>,
        range: ClosedRange<Double>,
        step: Double,
        unit: String,
        accent: AccentToken
    ) -> some View {
        VStack(spacing: 5) {
            HStack {
                Text(title)
                    .font(AppTheme.caption(11))
                    .foregroundStyle(AppTheme.textSecondary)
                Spacer()
                Text("\(HealthFormatter.number(value.wrappedValue, decimals: step < 1 ? 1 : 0)) \(unit)")
                    .font(AppTheme.number(12))
                    .foregroundStyle(AppTheme.textPrimary)
            }
            Slider(value: value, in: range, step: step)
                .tint(accent.color)
        }
    }
}
