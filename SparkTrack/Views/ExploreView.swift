import SwiftUI

// MARK: - Explorer

struct ExploreView: View {
    @EnvironmentObject private var store: AppStore

    private var filtered: [HealthCategory] {
        HealthCatalog.search(store.exploreQuery)
    }

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    header
                    searchField
                    categoryChips
                    overview
                    if filtered.isEmpty {
                        EmptyStateView(
                            icon: "magnifyingglass",
                            title: "Aucun résultat",
                            message: "Essayez « sommeil », « cœur », « vitamine » ou un identifiant HealthKit.",
                            accent: .sky
                        )
                    } else {
                        LazyVGrid(columns: columns, spacing: 12) {
                            ForEach(filtered) { category in
                                NavigationLink(value: category) {
                                    CategoryCard(
                                        category: category,
                                        preview: previewMetrics(for: category)
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    footer
                }
                .padding(.horizontal, 18)
                .padding(.top, 8)
                .padding(.bottom, 116)
            }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: HealthCategory.self) { category in
                CategoryDetailView(category: category)
                    .environmentObject(store)
            }
            .navigationDestination(for: MetricDefinition.self) { metric in
                MetricDetailView(metric: metric)
                    .environmentObject(store)
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text("Explorer")
                .font(AppTheme.display(32))
                .foregroundStyle(AppTheme.textPrimary)
            Text("\(HealthCatalog.allMetrics.count) métriques • \(HealthCatalog.categories.count) catégories")
                .font(AppTheme.caption(12))
                .foregroundStyle(AppTheme.textTertiary)
        }
    }

    private var searchField: some View {
        HStack(spacing: 9) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(AppTheme.textTertiary)
            TextField("Rechercher une métrique, un nutriment…", text: $store.exploreQuery)
                .font(AppTheme.body(14))
                .foregroundStyle(AppTheme.textPrimary)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            if !store.exploreQuery.isEmpty {
                Button {
                    store.exploreQuery = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(AppTheme.textTertiary)
                }
                .buttonStyle(.plain)
            }
        }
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

    private var categoryChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                Button {
                    store.exploreQuery = ""
                } label: {
                    TagPill(
                        text: "Tout",
                        icon: "square.grid.2x2.fill",
                        accent: .indigo,
                        selected: store.exploreQuery.isEmpty
                    )
                }
                .buttonStyle(.plain)

                ForEach(HealthCatalog.categories) { category in
                    Button {
                        store.exploreQuery = store.exploreQuery == category.shortTitle ? "" : category.shortTitle
                    } label: {
                        TagPill(
                            text: category.shortTitle,
                            icon: category.icon,
                            accent: category.accent,
                            selected: store.exploreQuery == category.shortTitle
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.vertical, 1)
        }
    }

    private var overview: some View {
        HStack(spacing: 10) {
            overviewTile(
                value: "\(HealthCatalog.categories.reduce(0) { $0 + $1.metrics.count })",
                label: "métriques",
                icon: "waveform.path.ecg",
                accent: .indigo
            )
            overviewTile(value: "40", label: "nutriments", icon: "leaf.fill", accent: .green)
            overviewTile(value: "\(WorkoutCatalog.all.count)", label: "disciplines", icon: "figure.run", accent: .orange)
            overviewTile(value: "34", label: "symptômes", icon: "cross.case.fill", accent: .rose)
        }
    }

    private func overviewTile(value: String, label: String, icon: String, accent: AccentToken) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(accent.color)
            Text(value)
                .font(AppTheme.number(18))
                .foregroundStyle(AppTheme.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(label)
                .font(AppTheme.caption(9))
                .foregroundStyle(AppTheme.textTertiary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 11)
        .background {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(AppTheme.surface)
                .overlay {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(AppTheme.border, lineWidth: 1)
                }
        }
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("À propos des données")
                .font(AppTheme.headline(13))
                .foregroundStyle(AppTheme.textPrimary)
            Text("SparkTrack lit et écrit uniquement les types Apple Santé autorisés. Les dossiers cliniques nécessitent un entitlement supplémentaire ; l’app les affiche comme non disponibles. Les scores de récupération, de sommeil et d’effort sont calculés localement à titre indicatif, sans valeur médicale.")
                .font(AppTheme.caption(11))
                .foregroundStyle(AppTheme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .background {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(AppTheme.surfaceSubtle)
        }
    }

    private func previewMetrics(for category: HealthCategory) -> [(MetricDefinition, MetricReading)] {
        let metrics = category.metrics.filter { $0.kind != .clinical }
        return metrics.prefix(2).map { metric in
            (metric, store.displayReading(for: metric))
        }
    }
}

// MARK: - Détail d'une catégorie

struct CategoryDetailView: View {
    @EnvironmentObject private var store: AppStore
    let category: HealthCategory

    @State private var expandedGroups: Set<String> = []

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                header
                ForEach(category.groups) { group in
                    groupCard(group)
                }
                footnote
            }
            .padding(.horizontal, 18)
            .padding(.top, 8)
            .padding(.bottom, 40)
        }
        .background(LiquidBackground(accent: category.accent).ignoresSafeArea())
        .navigationTitle(category.shortTitle)
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await store.loadCategoryIfNeeded(category)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                IconBubble(icon: category.icon, accent: category.accent, size: 52)
                VStack(alignment: .leading, spacing: 3) {
                    Text(category.title)
                        .font(AppTheme.title(20))
                        .foregroundStyle(AppTheme.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(category.badge)
                        .font(AppTheme.caption(11))
                        .foregroundStyle(AppTheme.textTertiary)
                }
            }

            HStack(spacing: 8) {
                Button {
                    store.quickAddTab = .manual
                    store.showQuickAdd = true
                } label: {
                    Label("Saisir", systemImage: "square.and.pencil")
                        .font(AppTheme.caption(12))
                }
                .buttonStyle(GlassButtonStyle(filled: true))

                Button {
                    Task { await store.refreshHealth() }
                } label: {
                    Label("Actualiser", systemImage: "arrow.clockwise")
                        .font(AppTheme.caption(12))
                }
                .buttonStyle(GlassButtonStyle())

                Spacer()
            }
        }
    }

    private func groupCard(_ group: MetricGroup) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(group.name)
                    .font(AppTheme.headline(14))
                    .foregroundStyle(AppTheme.textPrimary)
                Spacer()
                Text("\(group.metrics.count)")
                    .font(AppTheme.caption(10))
                    .foregroundStyle(AppTheme.textTertiary)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(AppTheme.surfaceSubtle))
            }

            VStack(spacing: 0) {
                ForEach(Array(group.metrics.enumerated()), id: \.element.id) { index, metric in
                    NavigationLink(value: metric) {
                        MetricRow(
                            metric: metric,
                            reading: store.displayReading(for: metric),
                            accent: category.accent
                        )
                        .padding(.vertical, 8)
                    }
                    .buttonStyle(.plain)

                    if index < group.metrics.count - 1 {
                        Divider().overlay(AppTheme.borderSubtle)
                    }
                }
            }
        }
        .glassCard(tint: category.accent.color)
    }

    private var footnote: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "info.circle.fill")
                .font(.system(size: 12))
                .foregroundStyle(AppTheme.textTertiary)
            Text("Aucune valeur n’est préremplie. Les valeurs « Apple Santé » proviennent de HealthKit et respectent vos autorisations. « Saisie locale » indique une mesure entrée à la main. « Non disponible » signifie que l’appareil ou le profil de provisionnement ne fournit pas cette donnée.")
                .font(AppTheme.caption(10))
                .foregroundStyle(AppTheme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 4)
    }
}
