import SwiftUI

// MARK: - Accueil

struct HomeView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.colorScheme) private var colorScheme

    private var snapshot: DashboardSnapshot { store.dashboard }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    header
                    if store.isDemoMode || !store.healthAvailable {
                        demoBanner
                    }
                    recoveryCard
                    sleepCard
                    strainCard
                    activityGrid
                    nutritionCard
                    quickActions
                    symptomSummary
                    hygieneSummary
                }
                .padding(.horizontal, 18)
                .padding(.top, 8)
                .padding(.bottom, 116)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Color.clear)
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: MetricDefinition.self) { metric in
                MetricDetailView(metric: metric)
                    .environmentObject(store)
            }
        }
    }

    // MARK: En-tête

    private var header: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text("\(store.greeting), \(store.profile.firstName)")
                    .font(AppTheme.title(23))
                    .foregroundStyle(AppTheme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(dateLabel)
                    .font(AppTheme.caption(12))
                    .foregroundStyle(AppTheme.textTertiary)
            }

            Spacer(minLength: 4)

            Button {
                store.showPermissionsSheet = true
            } label: {
                ZStack {
                    Circle()
                        .fill(AppTheme.surfaceStrong)
                    Circle()
                        .stroke(AppTheme.border, lineWidth: 1)
                    Image(systemName: store.healthAvailable ? "heart.text.square.fill" : "heart.slash.fill")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(store.healthAvailable ? Color(hex: "#fb7185") : AppTheme.textTertiary)
                }
                .frame(width: 38, height: 38)
            }
            .buttonStyle(.plain)

            Button {
                store.showProfileSheet = true
            } label: {
                AvatarView(initials: store.profile.initials, size: 40, accent: .indigo)
            }
            .buttonStyle(.plain)
        }
    }

    private var dateLabel: String {
        let formatter = DateFormatter()
        formatter.locale = HealthFormatter.frenchLocale
        formatter.dateFormat = "EEEE d MMMM"
        return formatter.string(from: Date()).capitalized
    }

    // MARK: Bandeau aperçu

    private var demoBanner: some View {
        HealthBanner(
            title: store.healthAvailable ? "Mode aperçu actif" : "Apple Santé non disponible",
            message: store.healthAvailable
                ? "Les chiffres affichés sont des exemples. Connectez Apple Santé pour vos données réelles."
                : "Cet appareil ne fournit pas HealthKit. Toutes les mesures restent saisissables manuellement.",
            accent: .amber,
            actionLabel: store.healthAvailable ? "Connecter Apple Santé" : "Gérer les permissions",
            action: {
                if store.healthAvailable {
                    Task { await store.requestHealthAccess() }
                } else {
                    store.showPermissionsSheet = true
                }
            }
        )
    }

    // MARK: Récupération

    private var recoveryCard: some View {
        VStack(spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Récupération")
                        .font(AppTheme.title(19))
                        .foregroundStyle(AppTheme.textPrimary)
                    Text("Prête pour aujourd’hui" + (store.isDemoMode ? " • aperçu" : ""))
                        .font(AppTheme.caption(11))
                        .foregroundStyle(AppTheme.textTertiary)
                }
                Spacer()
                TagPill(
                    text: snapshot.recoveryScore >= 80 ? "Optimale" : "À surveiller",
                    icon: "sparkles",
                    accent: snapshot.recoveryScore >= 80 ? .mint : .amber,
                    selected: true
                )
            }

            HStack(alignment: .center, spacing: 14) {
                ScoreRing(
                    score: snapshot.recoveryScore,
                    title: "Récupération",
                    caption: snapshot.recoveryScore >= 80 ? "Excellente" : "Modérée",
                    accent: .mint,
                    size: 148
                )

                VStack(spacing: 8) {
                    miniStat(icon: "waveform.path.ecg", label: "VFC", value: HealthFormatter.number(snapshot.hrv), unit: "ms", accent: .rose)
                    miniStat(icon: "heart.fill", label: "FC repos", value: HealthFormatter.number(snapshot.restingHeartRate), unit: "bpm", accent: .rose)
                    miniStat(icon: "thermometer.medium", label: "Poignet", value: HealthFormatter.signed(snapshot.wristTemperatureDelta, decimals: 1), unit: "°C", accent: .orange)
                }
                .frame(maxWidth: .infinity)
            }

            HStack(spacing: 8) {
                metricChip(icon: "lungs.fill", label: "SpO₂", value: HealthFormatter.percent(snapshot.oxygenSaturation), accent: .cyan)
                metricChip(icon: "wind", label: "Resp.", value: HealthFormatter.number(snapshot.respiratoryRate, decimals: 1) + " /min", accent: .teal)
                metricChip(icon: "moon.stars.fill", label: "Sommeil", value: store.sleepTotalText, accent: .purple)
            }

            Sparkline(values: snapshot.hrvHistory, accent: .mint, lineWidth: 2.2)
                .frame(height: 46)
                .padding(.horizontal, 2)
        }
        .glassCard(tint: Color(hex: "#34d399"))
    }

    private func miniStat(icon: String, label: String, value: String, unit: String, accent: AccentToken) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(accent.color)
                .frame(width: 18)
            VStack(alignment: .leading, spacing: 0) {
                Text(label)
                    .font(AppTheme.caption(9))
                    .foregroundStyle(AppTheme.textTertiary)
                HStack(alignment: .firstTextBaseline, spacing: 2) {
                    Text(value)
                        .font(AppTheme.number(15))
                        .foregroundStyle(AppTheme.textPrimary)
                    Text(unit)
                        .font(AppTheme.caption(9))
                        .foregroundStyle(AppTheme.textTertiary)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 7)
        .background {
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .fill(AppTheme.surfaceSubtle)
        }
    }

    private func metricChip(icon: String, label: String, value: String, accent: AccentToken) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(accent.color)
            VStack(alignment: .leading, spacing: 0) {
                Text(label)
                    .font(AppTheme.caption(9))
                    .foregroundStyle(AppTheme.textTertiary)
                Text(value)
                    .font(AppTheme.headline(12))
                    .foregroundStyle(AppTheme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity)
        .background {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(AppTheme.surfaceSubtle)
        }
    }

    // MARK: Sommeil

    private var sleepCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                HStack(spacing: 9) {
                    IconBubble(icon: "moon.stars.fill", accent: .purple, size: 34)
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Sommeil")
                            .font(AppTheme.title(17))
                            .foregroundStyle(AppTheme.textPrimary)
                        Text("Nuit dernière • \(store.sleepTotalText)")
                            .font(AppTheme.caption(11))
                            .foregroundStyle(AppTheme.textTertiary)
                    }
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 0) {
                    Text("\(snapshot.sleepScore)")
                        .font(AppTheme.number(24))
                        .foregroundStyle(Color(hex: "#c084fc"))
                    Text("score")
                        .font(AppTheme.caption(9))
                        .foregroundStyle(AppTheme.textTertiary)
                }
            }

            SleepPhaseBar(phases: store.sleepPhases, height: 16)

            HStack(spacing: 10) {
                ForEach(store.sleepPhases) { phase in
                    HStack(spacing: 4) {
                        Circle()
                            .fill(phase.accent.color)
                            .frame(width: 6, height: 6)
                        Text(phase.name)
                            .font(AppTheme.caption(9))
                            .foregroundStyle(AppTheme.textTertiary)
                        Text(HealthFormatter.shortDuration(minutes: phase.minutes))
                            .font(AppTheme.caption(9))
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                }
            }
        }
        .glassCard(tint: Color(hex: "#c084fc"))
    }

    // MARK: Effort

    private var strainCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                HStack(spacing: 9) {
                    IconBubble(icon: "flame.fill", accent: .orange, size: 34)
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Effort du jour")
                            .font(AppTheme.title(17))
                            .foregroundStyle(AppTheme.textPrimary)
                        Text("\(store.todayWorkouts.count) séance(s) • cible \(snapshot.strainTarget)")
                            .font(AppTheme.caption(11))
                            .foregroundStyle(AppTheme.textTertiary)
                    }
                }
                Spacer()
                Text("\(snapshot.strainScore)")
                    .font(AppTheme.number(26))
                    .foregroundStyle(Color(hex: "#fb923c"))
            }

            LinearGauge(
                progress: Double(snapshot.strainScore) / 100.0,
                accent: .orange,
                height: 9
            )
            .overlay(alignment: .leading) {
                GeometryReader { proxy in
                    let targetX = proxy.size.width * CGFloat(min(Double(snapshot.strainTarget) / 100.0, 1))
                    Rectangle()
                        .fill(AppTheme.textPrimary.opacity(0.35))
                        .frame(width: 1.5, height: 16)
                        .offset(x: targetX, y: -3.5)
                }
            }

            HStack(spacing: 8) {
                ForEach(Array(store.todayWorkouts.prefix(2))) { workout in
                    HStack(spacing: 6) {
                        Image(systemName: workout.symbol)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(Color(hex: "#fb923c"))
                        VStack(alignment: .leading, spacing: 0) {
                            Text(workout.activityName)
                                .font(AppTheme.caption(11))
                                .foregroundStyle(AppTheme.textPrimary)
                                .lineLimit(1)
                            Text("\(HealthFormatter.duration(minutes: workout.durationMinutes)) • \(HealthFormatter.number(workout.activeEnergy)) kcal")
                                .font(AppTheme.caption(9))
                                .foregroundStyle(AppTheme.textTertiary)
                                .lineLimit(1)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(8)
                    .frame(maxWidth: .infinity)
                    .background {
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(AppTheme.surfaceSubtle)
                    }
                }
            }
        }
        .glassCard(tint: Color(hex: "#fb923c"))
    }

    // MARK: Activité

    private var activityGrid: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                StatTile(
                    title: "Pas",
                    value: HealthFormatter.number(snapshot.steps),
                    icon: "figure.walk",
                    accent: .orange,
                    progress: min(snapshot.steps / 10_000, 1)
                )
                StatTile(
                    title: "Énergie active",
                    value: HealthFormatter.number(snapshot.activeEnergy),
                    unit: "kcal",
                    icon: "flame.fill",
                    accent: .rose,
                    progress: min(snapshot.activeEnergy / 700, 1)
                )
            }
            HStack(spacing: 10) {
                StatTile(
                    title: "Minutes actives",
                    value: HealthFormatter.number(snapshot.exerciseMinutes),
                    unit: "min",
                    icon: "figure.run",
                    accent: .green,
                    progress: min(snapshot.exerciseMinutes / 60, 1)
                )
                StatTile(
                    title: "Heures debout",
                    value: HealthFormatter.number(snapshot.standHours),
                    unit: "h",
                    icon: "figure.stand",
                    accent: .teal,
                    progress: min(snapshot.standHours / 12, 1)
                )
            }
        }
    }

    // MARK: Nutrition

    private var nutritionCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeader(
                title: "Nutrition",
                subtitle: "\(HealthFormatter.number(store.todayNutritionCalories)) kcal • \(HealthFormatter.number(store.todayWater)) ml d’eau",
                action: { store.selectedTab = .nutrition },
                actionLabel: "Journal"
            )

            HStack(spacing: 14) {
                ZStack {
                    MiniRing(
                        progress: store.nutrition.calorieProgress,
                        accent: .green,
                        lineWidth: 8,
                        size: 78
                    )
                    VStack(spacing: 0) {
                        Text(HealthFormatter.number(store.todayNutritionCalories))
                            .font(AppTheme.number(16))
                            .foregroundStyle(AppTheme.textPrimary)
                        Text("kcal")
                            .font(AppTheme.caption(9))
                            .foregroundStyle(AppTheme.textTertiary)
                    }
                }

                VStack(spacing: 8) {
                    MacroBar(name: "Protéines", value: store.todayProtein, goal: 160, unit: "g", accent: .rose)
                    MacroBar(name: "Glucides", value: store.nutrition.totals.carbs, goal: 260, unit: "g", accent: .amber)
                    MacroBar(name: "Lipides", value: store.nutrition.totals.fat, goal: 80, unit: "g", accent: .sky)
                }
            }

            HStack(spacing: 8) {
                Button {
                    store.addWater(250)
                    Haptics.impact(.light)
                } label: {
                    Label("+ 250 ml", systemImage: "drop.fill")
                        .font(AppTheme.caption(12))
                        .foregroundStyle(Color(hex: "#22d3ee"))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .frame(maxWidth: .infinity)
                        .background {
                            Capsule().fill(Color(hex: "#22d3ee").opacity(0.13))
                        }
                }
                .buttonStyle(.plain)

                Button {
                    store.addCaffeine(80)
                    Haptics.impact(.light)
                } label: {
                    Label("+ 80 mg", systemImage: "cup.and.saucer.fill")
                        .font(AppTheme.caption(12))
                        .foregroundStyle(Color(hex: "#fbbf24"))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .frame(maxWidth: .infinity)
                        .background {
                            Capsule().fill(Color(hex: "#fbbf24").opacity(0.13))
                        }
                }
                .buttonStyle(.plain)

                Button {
                    store.quickAddTab = .search
                    store.showQuickAdd = true
                } label: {
                    Label("Ajouter", systemImage: "plus")
                        .font(AppTheme.caption(12))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .frame(maxWidth: .infinity)
                        .background {
                            Capsule().fill(AppTheme.brandGradientHorizontal)
                        }
                }
                .buttonStyle(.plain)
            }
        }
        .glassCard(tint: Color(hex: "#4ade80"))
    }

    // MARK: Actions rapides

    private var quickActions: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Ajout rapide")
                .font(AppTheme.title(17))
                .foregroundStyle(AppTheme.textPrimary)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 9) {
                    quickAction(title: "Scanner", icon: "barcode.viewfinder", accent: .sky) {
                        store.quickAddTab = .scan
                        store.showQuickAdd = true
                    }
                    quickAction(title: "Rechercher", icon: "magnifyingglass", accent: .mint) {
                        store.quickAddTab = .search
                        store.showQuickAdd = true
                    }
                    quickAction(title: "Saisie", icon: "square.and.pencil", accent: .indigo) {
                        store.quickAddTab = .manual
                        store.showQuickAdd = true
                    }
                    quickAction(title: "Sport", icon: "figure.run", accent: .orange) {
                        store.quickAddTab = .sport
                        store.showQuickAdd = true
                    }
                    quickAction(title: "Symptôme", icon: "cross.case.fill", accent: .rose) {
                        store.quickAddTab = .symptom
                        store.showQuickAdd = true
                    }
                    quickAction(title: "Hygiène", icon: "hands.sparkles.fill", accent: .teal) {
                        store.quickAddTab = .hygiene
                        store.showQuickAdd = true
                    }
                }
                .padding(.vertical, 2)
            }
        }
    }

    private func quickAction(title: String, icon: String, accent: AccentToken, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 7) {
                IconBubble(icon: icon, accent: accent, size: 42)
                Text(title)
                    .font(AppTheme.caption(10))
                    .foregroundStyle(AppTheme.textSecondary)
                    .lineLimit(1)
            }
            .frame(width: 66)
            .padding(.vertical, 10)
            .background {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(AppTheme.surface)
                    .overlay {
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .strokeBorder(AppTheme.border, lineWidth: 1)
                    }
            }
        }
        .buttonStyle(.plain)
    }

    // MARK: Symptômes & hygiène

    private var symptomSummary: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(
                title: "Symptômes récents",
                subtitle: store.recentSymptoms.isEmpty ? "Aucun symptôme enregistré" : "\(store.recentSymptoms.count) entrée(s)",
                action: {
                    store.quickAddTab = .symptom
                    store.showQuickAdd = true
                },
                actionLabel: "Noter"
            )

            if store.recentSymptoms.isEmpty {
                HStack(spacing: 10) {
                    IconBubble(icon: "checkmark.seal.fill", accent: .mint, size: 34)
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Rien à signaler")
                            .font(AppTheme.headline(13))
                            .foregroundStyle(AppTheme.textPrimary)
                        Text("Vos symptômes apparaîtront ici.")
                            .font(AppTheme.caption(11))
                            .foregroundStyle(AppTheme.textTertiary)
                    }
                    Spacer()
                }
                .glassCard(radius: 18, padding: 12)
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(store.recentSymptoms.prefix(3).enumerated()), id: \.element.id) { index, symptom in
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
                        if index < min(store.recentSymptoms.count, 3) - 1 {
                            Divider().overlay(AppTheme.borderSubtle)
                        }
                    }
                }
                .glassCard(radius: 18, padding: 12)
            }
        }
    }

    private var hygieneSummary: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(
                title: "Hygiène & traitements",
                subtitle: "\(store.todayHygiene.count) validation(s) aujourd’hui",
                action: {
                    store.quickAddTab = .hygiene
                    store.showQuickAdd = true
                },
                actionLabel: "Ajouter"
            )

            HStack(spacing: 8) {
                ForEach([HygieneKind.handwashing, .toothbrushing, .medication, .vitamins], id: \.rawValue) { kind in
                    let count = store.todayHygiene.filter { $0.kind == kind }.count
                    VStack(spacing: 6) {
                        IconBubble(icon: kind.icon, accent: kind.accent, size: 34)
                        Text(kind.label)
                            .font(AppTheme.caption(9))
                            .foregroundStyle(AppTheme.textTertiary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                        Text("\(count)")
                            .font(AppTheme.number(13))
                            .foregroundStyle(AppTheme.textPrimary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background {
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(AppTheme.surfaceSubtle)
                    }
                }
            }
            .glassCard(radius: 18, padding: 10)
        }
    }
}
