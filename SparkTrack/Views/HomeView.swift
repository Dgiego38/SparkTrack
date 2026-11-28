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
                    if !store.profile.hasIdentity {
                        identityPrompt
                    }
                    if !store.hasAnyHealthData {
                        connectCard
                    } else if let error = store.lastHealthError, !error.isEmpty {
                        healthNote(error)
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
                Text(greetingTitle)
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

    private var greetingTitle: String {
        if let name = store.profile.greetingName {
            return "\(store.greeting), \(name)"
        }
        return store.greeting
    }

    private var dateLabel: String {
        let formatter = DateFormatter()
        formatter.locale = HealthFormatter.frenchLocale
        formatter.dateFormat = "EEEE d MMMM"
        return formatter.string(from: Date()).capitalized
    }

    // MARK: Identité

    private var identityPrompt: some View {
        HStack(alignment: .top, spacing: 12) {
            IconBubble(icon: "apple.logo", accent: .indigo, size: 38)
            VStack(alignment: .leading, spacing: 4) {
                Text("Votre profil est vide")
                    .font(AppTheme.headline(13))
                    .foregroundStyle(AppTheme.textPrimary)
                Text("Connectez-vous avec Apple pour récupérer votre prénom et votre nom, ou remplissez-les vous-même. Rien n’est prérempli.")
                    .font(AppTheme.caption(11))
                    .foregroundStyle(AppTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                Button("Configurer mon profil") {
                    store.showProfileSheet = true
                }
                .buttonStyle(GlassButtonStyle(filled: true))
                .padding(.top, 2)
            }
            Spacer(minLength: 0)
        }
        .glassCard(radius: 20, padding: 14, tint: Color(hex: "#6366f1"))
    }

    // MARK: Apple Santé

    private var connectCard: some View {
        HStack(alignment: .top, spacing: 12) {
            IconBubble(icon: "heart.text.square.fill", accent: .rose, size: 38)
            VStack(alignment: .leading, spacing: 4) {
                Text(store.healthAvailable ? "Aucune donnée pour l’instant" : "Apple Santé indisponible")
                    .font(AppTheme.headline(13))
                    .foregroundStyle(AppTheme.textPrimary)
                Text(store.healthAvailable
                     ? "Connectez Apple Santé pour remplir vos anneaux avec vos mesures réelles. Aucun exemple n’est affiché."
                     : "Cet appareil ne fournit pas HealthKit. Toutes les mesures restent saisissables manuellement.")
                    .font(AppTheme.caption(11))
                    .foregroundStyle(AppTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 8) {
                    Button(store.healthAvailable ? "Connecter Apple Santé" : "Gérer les permissions") {
                        if store.healthAvailable {
                            Task { await store.requestHealthAccess() }
                        } else {
                            store.showPermissionsSheet = true
                        }
                    }
                    .buttonStyle(GlassButtonStyle(filled: true))

                    Button("Saisir") {
                        store.quickAddTab = .manual
                        store.showQuickAdd = true
                    }
                    .buttonStyle(GlassButtonStyle())
                }
                .padding(.top, 2)
            }
            Spacer(minLength: 0)
        }
        .glassCard(radius: 20, padding: 14, tint: Color(hex: "#fb7185"))
    }

    private func healthNote(_ message: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(AppTheme.warning)
            Text(message)
                .font(AppTheme.caption(10))
                .foregroundStyle(AppTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(12)
        .background {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(AppTheme.surfaceSubtle)
        }
    }

    // MARK: Récupération

    private var recoveryCard: some View {
        VStack(spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Récupération")
                        .font(AppTheme.title(19))
                        .foregroundStyle(AppTheme.textPrimary)
                    Text(snapshot.recoveryScore == nil ? "Aucune donnée Apple Santé" : "Estimation locale")
                        .font(AppTheme.caption(11))
                        .foregroundStyle(AppTheme.textTertiary)
                }
                Spacer()
                if let score = snapshot.recoveryScore {
                    TagPill(
                        text: score >= 80 ? "Optimale" : (score >= 55 ? "Correcte" : "À surveiller"),
                        icon: "sparkles",
                        accent: score >= 80 ? .mint : (score >= 55 ? .sky : .amber),
                        selected: true
                    )
                }
            }

            HStack(alignment: .center, spacing: 14) {
                if let score = snapshot.recoveryScore {
                    ScoreRing(
                        score: score,
                        title: "Récupération",
                        caption: score >= 80 ? "Excellente" : (score >= 55 ? "Correcte" : "Basse"),
                        accent: .mint,
                        size: 148
                    )
                } else {
                    EmptyScoreRing(
                        title: "Récupération",
                        caption: "Pas de mesure",
                        accent: .mint,
                        size: 148
                    )
                }

                VStack(spacing: 8) {
                    miniStat(icon: "waveform.path.ecg", label: "VFC", value: number(snapshot.hrv, decimals: 0), unit: "ms", accent: .rose)
                    miniStat(icon: "heart.fill", label: "FC repos", value: number(snapshot.restingHeartRate, decimals: 0), unit: "bpm", accent: .rose)
                    miniStat(icon: "thermometer.medium", label: "Poignet", value: signed(snapshot.wristTemperatureDelta), unit: "°C", accent: .orange)
                }
                .frame(maxWidth: .infinity)
            }

            HStack(spacing: 8) {
                metricChip(icon: "lungs.fill", label: "SpO₂", value: percent(snapshot.oxygenSaturation), accent: .cyan)
                metricChip(icon: "wind", label: "Resp.", value: number(snapshot.respiratoryRate, decimals: 1, suffix: " /min"), accent: .teal)
                metricChip(icon: "moon.stars.fill", label: "Sommeil", value: store.sleepTotalText ?? "—", accent: .purple)
            }

            if snapshot.hrvHistory.count > 1 {
                Sparkline(values: snapshot.hrvHistory, accent: .mint, lineWidth: 2.2)
                    .frame(height: 46)
                    .padding(.horizontal, 2)
            }
        }
        .glassCard(tint: Color(hex: "#34d399"))
    }

    private func number(_ value: Double?, decimals: Int, suffix: String = "") -> String {
        guard let value else { return "—" }
        return HealthFormatter.number(value, decimals: decimals) + suffix
    }

    private func signed(_ value: Double?) -> String {
        guard let value else { return "—" }
        return HealthFormatter.signed(value, decimals: 1)
    }

    private func percent(_ value: Double?) -> String {
        guard let value else { return "—" }
        return HealthFormatter.percent(value)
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
                        .foregroundStyle(value == "—" ? AppTheme.textTertiary : AppTheme.textPrimary)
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
                .overlay {
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .strokeBorder(AppTheme.borderSubtle, lineWidth: 0.6)
                }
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
                    .foregroundStyle(value == "—" ? AppTheme.textTertiary : AppTheme.textPrimary)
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
                .overlay {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(AppTheme.borderSubtle, lineWidth: 0.6)
                }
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
                        Text(store.sleepTotalText.map { "Nuit dernière • \($0)" } ?? "Aucune nuit enregistrée")
                            .font(AppTheme.caption(11))
                            .foregroundStyle(AppTheme.textTertiary)
                    }
                }
                Spacer()
                if let score = snapshot.sleepScore {
                    VStack(alignment: .trailing, spacing: 0) {
                        Text("\(score)")
                            .font(AppTheme.number(24))
                            .foregroundStyle(Color(hex: "#c084fc"))
                        Text("score")
                            .font(AppTheme.caption(9))
                            .foregroundStyle(AppTheme.textTertiary)
                    }
                } else {
                    Text("—")
                        .font(AppTheme.number(24))
                        .foregroundStyle(AppTheme.textTertiary)
                }
            }

            if snapshot.hasSleepData {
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
            } else {
                emptyLine(
                    icon: "bed.double",
                    text: "Apple Santé ne fournit aucune phase de sommeil pour cette nuit.",
                    accent: .purple
                )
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
                        Text(store.todayWorkouts.isEmpty
                             ? "Aucune séance enregistrée"
                             : "\(store.todayWorkouts.count) séance(s) enregistrée(s)")
                            .font(AppTheme.caption(11))
                            .foregroundStyle(AppTheme.textTertiary)
                    }
                }
                Spacer()
                Text(snapshot.strainScore.map { "\($0)" } ?? "—")
                    .font(AppTheme.number(26))
                    .foregroundStyle(snapshot.strainScore == nil ? AppTheme.textTertiary : Color(hex: "#fb923c"))
            }

            if let strain = snapshot.strainScore {
                LinearGauge(
                    progress: Double(strain) / 100.0,
                    accent: .orange,
                    height: 9
                )
            } else {
                emptyLine(
                    icon: "figure.run",
                    text: "Ajoutez une séance ou connectez Apple Santé pour estimer l’effort.",
                    accent: .orange
                )
            }

            if !store.todayWorkouts.isEmpty {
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
        }
        .glassCard(tint: Color(hex: "#fb923c"))
    }

    // MARK: Activité

    private var activityGrid: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                StatTile(
                    title: "Pas",
                    value: number(snapshot.steps, decimals: 0),
                    icon: "figure.walk",
                    accent: .orange
                )
                StatTile(
                    title: "Énergie active",
                    value: number(snapshot.activeEnergy, decimals: 0),
                    unit: snapshot.activeEnergy == nil ? nil : "kcal",
                    icon: "flame.fill",
                    accent: .rose
                )
            }
            HStack(spacing: 10) {
                StatTile(
                    title: "Minutes actives",
                    value: number(snapshot.exerciseMinutes, decimals: 0),
                    unit: snapshot.exerciseMinutes == nil ? nil : "min",
                    icon: "figure.run",
                    accent: .green
                )
                StatTile(
                    title: "Heures debout",
                    value: number(snapshot.standHours, decimals: 0),
                    unit: snapshot.standHours == nil ? nil : "h",
                    icon: "figure.stand",
                    accent: .teal
                )
            }
        }
    }

    // MARK: Nutrition

    private var nutritionCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeader(
                title: "Nutrition",
                subtitle: store.nutrition.meals.isEmpty
                    ? "Aucun repas enregistré aujourd’hui"
                    : "\(HealthFormatter.number(store.todayNutritionCalories)) kcal • \(HealthFormatter.number(store.todayWater)) ml d’eau",
                action: { store.selectedTab = .nutrition },
                actionLabel: "Journal"
            )

            HStack(spacing: 8) {
                nutritionValue(label: "Calories", value: HealthFormatter.number(store.todayNutritionCalories), unit: "kcal", accent: .orange)
                nutritionValue(label: "Protéines", value: HealthFormatter.number(store.todayProtein, decimals: 1), unit: "g", accent: .rose)
                nutritionValue(label: "Eau", value: HealthFormatter.number(store.todayWater), unit: "ml", accent: .sky)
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
                            Capsule().fill(Color(hex: "#22d3ee").opacity(0.14))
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
                            Capsule().fill(Color(hex: "#fbbf24").opacity(0.14))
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

    private func nutritionValue(label: String, value: String, unit: String, accent: AccentToken) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label)
                .font(AppTheme.caption(9))
                .foregroundStyle(AppTheme.textTertiary)
                .lineLimit(1)
            Text(value)
                .font(AppTheme.number(15))
                .foregroundStyle(AppTheme.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            Text(unit)
                .font(AppTheme.caption(9))
                .foregroundStyle(accent.color)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(AppTheme.glassScrim)
                .overlay {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(accent.color.opacity(0.2), lineWidth: 0.8)
                }
        }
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

    // MARK: Utilitaire

    private func emptyLine(icon: String, text: String, accent: AccentToken) -> some View {
        HStack(spacing: 9) {
            Image(systemName: icon)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(accent.color)
            Text(text)
                .font(AppTheme.caption(10))
                .foregroundStyle(AppTheme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(10)
        .background {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(AppTheme.surfaceSubtle)
        }
    }
}
