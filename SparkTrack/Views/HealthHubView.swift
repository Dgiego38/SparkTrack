import SwiftUI

// MARK: - Onglet Santé

struct HealthHubView: View {
    @EnvironmentObject private var store: AppStore

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    header
                    statusCard
                    cycleCard
                    categoriesGrid
                    symptomLog
                    hygieneLog
                    limitationsCard
                }
                .padding(.horizontal, 18)
                .padding(.top, 8)
                .padding(.bottom, 142)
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
            Text("Santé")
                .font(AppTheme.display(32))
                .foregroundStyle(AppTheme.textPrimary)
            Text("11 catégories • \(HealthCatalog.allMetrics.count) métriques HealthKit & locales")
                .font(AppTheme.caption(12))
                .foregroundStyle(AppTheme.textTertiary)
        }
    }

    private var statusCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [Color(hex: "#fb7185").opacity(0.25), Color(hex: "#fb7185").opacity(0.06)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    Image(systemName: store.healthAvailable ? "heart.text.square.fill" : "heart.slash.fill")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(Color(hex: "#fb7185"))
                }
                .frame(width: 48, height: 48)

                VStack(alignment: .leading, spacing: 2) {
                    Text(store.healthAvailable ? "Apple Santé" : "Apple Santé indisponible")
                        .font(AppTheme.title(17))
                        .foregroundStyle(AppTheme.textPrimary)
                    Text(statusSubtitle)
                        .font(AppTheme.caption(11))
                        .foregroundStyle(AppTheme.textTertiary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 0)

                if store.isLoadingHealth {
                    ProgressView().scaleEffect(0.8)
                }
            }

            HStack(spacing: 8) {
                Button {
                    Task { await store.requestHealthAccess() }
                } label: {
                    Label(store.healthAuthorized ? "Actualiser" : "Demander l’accès", systemImage: "heart.fill")
                        .font(AppTheme.caption(12))
                }
                .buttonStyle(GlassButtonStyle(filled: true))
                .disabled(!store.healthAvailable || store.isLoadingHealth)

                Button {
                    store.showPermissionsSheet = true
                } label: {
                    Label("Détails", systemImage: "lock.shield")
                        .font(AppTheme.caption(12))
                }
                .buttonStyle(GlassButtonStyle())

                Spacer()
            }
        }
        .glassCard(tint: Color(hex: "#fb7185"))
    }

    private var statusSubtitle: String {
        if !store.healthAvailable {
            return "HealthKit n’est pas fourni par cet appareil. Les saisies restent locales."
        }
        if let error = store.lastHealthError, !error.isEmpty {
            return error
        }
        if store.healthAuthorized {
            return "Données synchronisées • \(store.readings.values.filter(\.hasValue).count) métriques lues"
        }
        if store.healthAuthRequested {
            return "Demande envoyée. Si aucune mesure ne s’affiche, vérifiez Réglages → Santé → Accès des apps. Une app signée sans entitlement HealthKit ne peut pas demander l’accès."
        }
        return "Aucune donnée lue pour l’instant. Connectez Apple Santé ou saisissez une mesure."
    }

    // MARK: Cycle

    private var cycleCard: some View {
        let metrics = HealthCatalog.cycle.metrics.filter { $0.kind != .clinical }
        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 9) {
                IconBubble(icon: "calendar.badge.clock", accent: .pink, size: 36)
                VStack(alignment: .leading, spacing: 1) {
                    Text("Cycle & santé reproductive")
                        .font(AppTheme.title(16))
                        .foregroundStyle(AppTheme.textPrimary)
                    Text("Données sensibles • stockage local et HealthKit")
                        .font(AppTheme.caption(10))
                        .foregroundStyle(AppTheme.textTertiary)
                }
                Spacer()
            }

            VStack(spacing: 0) {
                ForEach(Array(metrics.prefix(4).enumerated()), id: \.element.id) { index, metric in
                    NavigationLink(value: metric) {
                        MetricRow(
                            metric: metric,
                            reading: store.displayReading(for: metric),
                            accent: .pink
                        )
                        .padding(.vertical, 7)
                    }
                    .buttonStyle(.plain)
                    if index < min(metrics.count, 4) - 1 {
                        Divider().overlay(AppTheme.borderSubtle)
                    }
                }
            }
        }
        .glassCard(tint: Color(hex: "#ec4899"))
    }

    // MARK: Catégories

    private var categoriesGrid: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "Toutes les catégories", subtitle: "Touchez une carte pour explorer")

            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(HealthCatalog.categories) { category in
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
    }

    private func previewMetrics(for category: HealthCategory) -> [(MetricDefinition, MetricReading)] {
        let metrics = category.metrics.filter { $0.kind != .clinical }
        return metrics.prefix(2).map { ($0, store.displayReading(for: $0)) }
    }

    // MARK: Journal symptômes

    private var symptomLog: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(
                title: "Journal des symptômes",
                subtitle: "\(store.symptoms.count) entrée(s)",
                action: {
                    store.quickAddTab = .symptom
                    store.showQuickAdd = true
                },
                actionLabel: "Noter"
            )

            if store.symptoms.isEmpty {
                EmptyStateView(
                    icon: "cross.case",
                    title: "Aucun symptôme",
                    message: "Notez un symptôme pour suivre son évolution dans le temps.",
                    accent: .orange,
                    actionLabel: "Ajouter un symptôme",
                    action: {
                        store.quickAddTab = .symptom
                        store.showQuickAdd = true
                    }
                )
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(store.symptoms.prefix(5).enumerated()), id: \.element.id) { index, symptom in
                        HStack(spacing: 10) {
                            IconBubble(icon: "cross.case.fill", accent: .orange, size: 30)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(symptom.name)
                                    .font(AppTheme.headline(13))
                                    .foregroundStyle(AppTheme.textPrimary)
                                    .lineLimit(1)
                                Text(HealthFormatter.relativeDay(symptom.date) + " • " + HealthFormatter.time(symptom.date))
                                    .font(AppTheme.caption(10))
                                    .foregroundStyle(AppTheme.textTertiary)
                            }
                            Spacer()
                            TagPill(
                                text: symptom.severityLabel,
                                accent: symptom.severity >= 4 ? .rose : (symptom.severity >= 3 ? .amber : .mint)
                            )
                        }
                        .padding(.vertical, 8)
                        .contextMenu {
                            Button(role: .destructive) {
                                store.removeSymptom(symptom)
                            } label: {
                                Label("Supprimer", systemImage: "trash")
                            }
                        }
                        if index < min(store.symptoms.count, 5) - 1 {
                            Divider().overlay(AppTheme.borderSubtle)
                        }
                    }
                }
                .glassCard(padding: 12)
            }
        }
    }

    // MARK: Journal hygiène

    private var hygieneLog: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(
                title: "Hygiène & traitements",
                subtitle: "\(store.todayHygiene.count) aujourd’hui",
                action: {
                    store.quickAddTab = .hygiene
                    store.showQuickAdd = true
                },
                actionLabel: "Ajouter"
            )

            VStack(spacing: 0) {
                ForEach(Array(store.hygiene.prefix(5).enumerated()), id: \.element.id) { index, entry in
                    HStack(spacing: 10) {
                        IconBubble(icon: entry.kind.icon, accent: entry.kind.accent, size: 30)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(entry.name)
                                .font(AppTheme.headline(13))
                                .foregroundStyle(AppTheme.textPrimary)
                                .lineLimit(1)
                            Text(HealthFormatter.relativeDay(entry.date) + " • " + HealthFormatter.time(entry.date) + (entry.detail.map { " • \($0)" } ?? ""))
                                .font(AppTheme.caption(10))
                                .foregroundStyle(AppTheme.textTertiary)
                                .lineLimit(1)
                        }
                        Spacer()
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 13))
                            .foregroundStyle(entry.kind.accent.color)
                    }
                    .padding(.vertical, 8)
                    .contextMenu {
                        Button(role: .destructive) {
                            store.removeHygiene(entry)
                        } label: {
                            Label("Supprimer", systemImage: "trash")
                        }
                    }
                    if index < min(store.hygiene.count, 5) - 1 {
                        Divider().overlay(AppTheme.borderSubtle)
                    }
                }
            }
            .glassCard(padding: 12)
        }
    }

    // MARK: Limites

    private var limitationsCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "info.circle.fill")
                    .font(.system(size: 11))
                    .foregroundStyle(AppTheme.textTertiary)
                Text("Limites HealthKit & sideloading")
                    .font(AppTheme.caption(11))
                    .foregroundStyle(AppTheme.textSecondary)
            }
            Text("Un .ipa non signé installé via sideloading peut fonctionner, mais HealthKit exige un profil de provisionnement avec l’entitlement HealthKit. Un compte Apple gratuit ne suffit généralement pas pour les dossiers cliniques. SparkTrack ne contourne jamais ces restrictions : chaque type indisponible affiche « Non disponible ».")
                .font(AppTheme.caption(10))
                .foregroundStyle(AppTheme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .glassCard(radius: 18, padding: 14)
    }
}
