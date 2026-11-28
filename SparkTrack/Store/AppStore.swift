import Foundation
import SwiftUI
import Combine

// MARK: - Store principal de l'application

@MainActor
final class AppStore: ObservableObject {

    // MARK: Données persistées

    @Published var profile: UserProfile
    @Published var nutrition: NutritionState
    @Published var workouts: [WorkoutEntry]
    @Published var symptoms: [SymptomEntry]
    @Published var hygiene: [HygieneEntry]
    @Published var manualReadings: [String: [ManualReading]]
    @Published var dashboard: DashboardSnapshot
    @Published var appearance: AppearanceMode
    @Published var healthAuthRequested: Bool
    @Published var hasCompletedOnboarding: Bool
    @Published var scannedProducts: [BarcodeProduct]

    // MARK: État HealthKit

    @Published var healthAvailable: Bool
    @Published var healthAuthorized: Bool = false
    @Published var isLoadingHealth: Bool = false
    @Published var lastHealthError: String?
    @Published var readings: [String: MetricReading] = [:]
    @Published var loadedCategories: Set<String> = []
    @Published var hrvHistory: [MetricPoint] = []
    @Published var sleepPhases: [SleepPhase] = []

    // MARK: Navigation & interface

    @Published var selectedTab: AppTab = .home
    @Published var showQuickAdd: Bool = false
    @Published var quickAddTab: QuickAddTab = .scan
    @Published var toast: ToastMessage?
    @Published var selectedCategoryID: String?
    @Published var exploreQuery: String = ""
    @Published var foodQuery: String = ""
    @Published var showProfileSheet: Bool = false
    @Published var showPermissionsSheet: Bool = false

    // MARK: Services

    let health: HealthKitManager
    private let persistence: PersistenceController
    private var toastTask: Task<Void, Never>?

    // MARK: Init

    init(health: HealthKitManager = HealthKitManager(), persistence: PersistenceController = PersistenceController()) {
        self.health = health
        self.persistence = persistence
        self.healthAvailable = health.isAvailable

        if let snapshot = persistence.load() {
            profile = snapshot.profile
            nutrition = snapshot.nutrition
            workouts = snapshot.workouts
            symptoms = snapshot.symptoms
            hygiene = snapshot.hygiene
            manualReadings = snapshot.manualReadings
            dashboard = snapshot.dashboard
            appearance = snapshot.appearance
            healthAuthRequested = snapshot.healthAuthRequested
            hasCompletedOnboarding = snapshot.hasCompletedOnboarding
            scannedProducts = snapshot.scannedProducts
        } else {
            profile = UserProfile()
            nutrition = NutritionState()
            workouts = []
            symptoms = []
            hygiene = []
            manualReadings = [:]
            dashboard = DashboardSnapshot()
            appearance = .system
            healthAuthRequested = false
            hasCompletedOnboarding = false
            scannedProducts = []
        }

        if !health.isAvailable {
            lastHealthError = "Apple Santé n’est pas disponible sur cet appareil. Les saisies restent locales."
        }
    }

    // MARK: Démarrage

    func bootstrap() async {
        guard health.isAvailable else { return }
        if healthAuthRequested {
            await refreshHealth()
        }
    }

    // MARK: Autorisation HealthKit

    func requestHealthAccess() async {
        guard health.isAvailable else {
            lastHealthError = HealthKitError.unavailable.localizedDescription
            return
        }

        isLoadingHealth = true
        defer { isLoadingHealth = false }

        do {
            try await health.requestAuthorization()
            // HealthKit ne renvoie pas le choix de lecture dans le résultat d’autorisation.
            // La connexion ne sera confirmée qu’après réception de vraies mesures.
            healthAuthorized = false
            healthAuthRequested = true
            lastHealthError = nil
            await refreshHealth()
            showToast(ToastMessage(
                title: "Demande Apple Santé envoyée",
                subtitle: "Les données apparaîtront si l’accès est accordé et que des mesures existent.",
                icon: "heart.fill",
                accent: .rose
            ))
        } catch {
            healthAuthorized = false
            healthAuthRequested = true
            lastHealthError = error.localizedDescription
            showToast(ToastMessage(
                title: "Demande Apple Santé échouée",
                subtitle: error.localizedDescription,
                icon: "exclamationmark.triangle.fill",
                accent: .amber
            ))
        }
        save()
    }

    // MARK: Rafraîchissement global

    func refreshHealth() async {
        guard health.isAvailable else { return }
        isLoadingHealth = true
        defer { isLoadingHealth = false }

        let metrics = HealthCatalog.allMetrics.filter(isReadableFromHealthKit)

        var collected: [String: MetricReading] = [:]
        for chunk in metrics.chunked(into: 12) {
            let results = await withTaskGroup(of: (String, MetricReading).self) { group in
                for metric in chunk {
                    group.addTask { [health] in
                        let reading = await health.latestReading(for: metric)
                        return (metric.id, reading)
                    }
                }
                var values: [(String, MetricReading)] = []
                for await result in group {
                    values.append(result)
                }
                return values
            }
            for (id, reading) in results {
                collected[id] = reading
            }
        }

        readings = collected
        loadedCategories = Set(HealthCatalog.categories.map(\.id))
        if readings.values.contains(where: { $0.hasValue }) {
            healthAuthorized = true
            lastHealthError = nil
        }
        updateDashboardFromReadings()

        if let sleepMetric = HealthCatalog.metric(id: "sleepDeep") {
            await loadSleepPhases(metric: sleepMetric)
        }
        if let hrvMetric = HealthCatalog.metric(id: "heartRateVariability") {
            let series = await health.dailySeries(for: hrvMetric, days: 7)
            if !series.isEmpty {
                hrvHistory = series
                dashboard.hrvHistory = series.map(\.value)
            } else {
                hrvHistory = []
                dashboard.hrvHistory = []
            }
        }
        save()
    }

    func loadCategoryIfNeeded(_ category: HealthCategory) async {
        guard health.isAvailable else { return }
        guard !loadedCategories.contains(category.id) else { return }

        var collected: [String: MetricReading] = [:]
        let metrics = category.metrics.filter(isReadableFromHealthKit)
        for chunk in metrics.chunked(into: 10) {
            let results = await withTaskGroup(of: (String, MetricReading).self) { group in
                for metric in chunk {
                    group.addTask { [health] in
                        let reading = await health.latestReading(for: metric)
                        return (metric.id, reading)
                    }
                }
                var values: [(String, MetricReading)] = []
                for await result in group {
                    values.append(result)
                }
                return values
            }
            for (id, reading) in results {
                collected[id] = reading
            }
        }
        readings.merge(collected) { _, new in new }
        loadedCategories.insert(category.id)
    }

    func loadMetric(_ metric: MetricDefinition) async {
        guard health.isAvailable else { return }
        guard isReadableFromHealthKit(metric) else { return }
        let reading = await health.latestReading(for: metric)
        readings[metric.id] = reading
    }

    private func isReadableFromHealthKit(_ metric: MetricDefinition) -> Bool {
        guard metric.hkIdentifier != nil else { return false }
        switch metric.kind {
        case .quantity, .category, .characteristic, .workout, .electrocardiogram, .stateOfMind:
            return true
        case .clinical, .audiogram, .manual:
            return false
        }
    }

    private func loadSleepPhases(metric: MetricDefinition) async {
        guard health.isAvailable else { return }
        do {
            let breakdown = try await health.sleepBreakdown()
            sleepPhases = [
                SleepPhase(id: "awake", name: "Éveillé", minutes: breakdown.awakeMinutes, accent: .amber),
                SleepPhase(id: "rem", name: "Paradoxal", minutes: breakdown.remMinutes, accent: .purple),
                SleepPhase(id: "light", name: "Léger", minutes: breakdown.lightMinutes, accent: .sky),
                SleepPhase(id: "deep", name: "Profond", minutes: breakdown.deepMinutes, accent: .indigo)
            ]
            if breakdown.totalMinutes > 0 {
                dashboard.sleepMinutes = breakdown.totalMinutes
            }
            dashboard.sleepPhases = sleepPhases
            dashboard.recoveryScore = Self.recoveryScore(
                hrv: dashboard.hrv,
                restingHeartRate: dashboard.restingHeartRate,
                sleepMinutes: dashboard.sleepMinutes
            )
            dashboard.sleepScore = Self.sleepScore(minutes: dashboard.sleepMinutes, phases: sleepPhases)
        } catch {
            _ = metric
        }
    }

    private func updateDashboardFromReadings() {
        func value(_ id: String) -> Double? {
            guard let reading = readings[id], reading.source == .healthKit else { return nil }
            return reading.value
        }

        dashboard.hrv = value("heartRateVariability")
        dashboard.restingHeartRate = value("restingHeartRate")
        dashboard.oxygenSaturation = value("oxygenSaturation")
        dashboard.respiratoryRate = value("respiratoryRate")
        dashboard.steps = value("steps")
        dashboard.activeEnergy = value("activeEnergy")
        dashboard.exerciseMinutes = value("exerciseMinutes")
        dashboard.standHours = value("standMinutes").map { max(0, $0 / 60) }
        dashboard.distanceKilometers = value("walkingRunningDistance")
        dashboard.flightsClimbed = value("flightsClimbed")
        dashboard.daylightMinutes = value("daylightTime")

        if let wrist = value("wristTemperature"), let base = value("bodyTemperature") {
            dashboard.wristTemperatureDelta = wrist - base
        } else {
            dashboard.wristTemperatureDelta = nil
        }

        dashboard.recoveryScore = Self.recoveryScore(
            hrv: dashboard.hrv,
            restingHeartRate: dashboard.restingHeartRate,
            sleepMinutes: dashboard.sleepMinutes
        )
        dashboard.sleepScore = Self.sleepScore(minutes: dashboard.sleepMinutes, phases: sleepPhases)

        if let energy = dashboard.activeEnergy {
            dashboard.strainScore = min(100, max(0, Int((energy / 700 * 100).rounded())))
        } else if let exercise = dashboard.exerciseMinutes {
            dashboard.strainScore = min(100, max(0, Int((exercise / 60 * 100).rounded())))
        } else {
            dashboard.strainScore = nil
        }
    }

    // MARK: Lecture affichable d'une métrique

    func displayReading(for metric: MetricDefinition) -> MetricReading {
        if let manual = manualReadings[metric.id]?.sorted(by: { $0.date > $1.date }).first {
            return MetricReading(
                value: manual.value,
                text: manual.text,
                date: manual.date,
                source: .manual,
                note: nil
            )
        }
        if let reading = readings[metric.id], reading.hasValue {
            return reading
        }
        if let reading = readings[metric.id], let note = reading.note, !note.isEmpty {
            return reading
        }
        return readings[metric.id] ?? .unavailable(nil)
    }

    // MARK: Nutrition

    func addNutritionEntry(_ entry: NutritionEntry, syncToHealth: Bool = true) {
        nutrition.add(entry)
        save()
        showToast(ToastMessage(
            title: entry.name,
            subtitle: "+\(HealthFormatter.number(entry.calories)) kcal ajoutées au journal",
            icon: entry.icon.isEmpty ? "fork.knife" : entry.icon,
            accent: .green
        ))

        guard syncToHealth, healthAvailable else { return }
        Task { [weak self] in
            guard let self else { return }
            let result = await self.health.saveNutrition(entry.nutrients, date: entry.date)
            if !result.failed.isEmpty {
                self.showToast(ToastMessage(
                    title: "Synchronisation partielle",
                    subtitle: result.summary,
                    icon: "arrow.triangle.2.circlepath",
                    accent: .amber
                ))
            }
        }
    }

    func addWater(_ milliliters: Double) {
        var values = NutrientValues()
        values["water"] = milliliters
        let entry = NutritionEntry(
            moment: MealMoment.snack.rawValue,
            name: "Eau (\(HealthFormatter.number(milliliters)) ml)",
            source: "Saisie rapide",
            icon: "💧",
            nutrients: values
        )
        addNutritionEntry(entry)
    }

    func addCaffeine(_ milligrams: Double) {
        var values = NutrientValues()
        values["caffeine"] = milligrams
        let entry = NutritionEntry(
            moment: MealMoment.snack.rawValue,
            name: "Caféine (\(HealthFormatter.number(milligrams)) mg)",
            source: "Saisie rapide",
            icon: "☕",
            nutrients: values
        )
        addNutritionEntry(entry)
    }

    func removeNutritionEntry(_ entry: NutritionEntry) {
        nutrition.meals.removeAll { $0.id == entry.id }
        nutrition.totals = NutrientValues()
        for meal in nutrition.meals {
            nutrition.totals.add(meal.nutrients)
        }
        save()
    }

    func recordScannedProduct(_ product: BarcodeProduct) {
        scannedProducts.removeAll { $0.ean == product.ean }
        scannedProducts.insert(product, at: 0)
        if scannedProducts.count > 12 {
            scannedProducts = Array(scannedProducts.prefix(12))
        }
        save()
    }

    func removeScannedProduct(_ product: BarcodeProduct) {
        scannedProducts.removeAll { $0.ean == product.ean }
        save()
    }

    // MARK: Activité

    func addWorkout(_ entry: WorkoutEntry) {
        workouts.insert(entry, at: 0)
        save()
        showToast(ToastMessage(
            title: "Séance enregistrée",
            subtitle: "\(entry.activityName) • \(HealthFormatter.duration(minutes: entry.durationMinutes))",
            icon: entry.symbol,
            accent: .orange
        ))
        Task { [weak self] in
            guard let self, self.healthAvailable else { return }
            do {
                try await self.health.saveWorkout(entry)
            } catch {
                self.lastHealthError = error.localizedDescription
            }
        }
    }

    func removeWorkout(_ entry: WorkoutEntry) {
        workouts.removeAll { $0.id == entry.id }
        save()
    }

    // MARK: Symptômes

    func addSymptom(metric: MetricDefinition, severity: Int) {
        let entry = SymptomEntry(
            metricID: metric.id,
            name: metric.name,
            severity: severity
        )
        symptoms.insert(entry, at: 0)
        manualReadings[metric.id, default: []].insert(
            ManualReading(metricID: metric.id, value: Double(severity), text: entry.severityLabel),
            at: 0
        )
        save()
        showToast(ToastMessage(
            title: "Symptôme noté",
            subtitle: "\(metric.name) • \(entry.severityLabel)",
            icon: metric.symbol,
            accent: .orange
        ))
        Task { [weak self] in
            guard let self, self.healthAvailable else { return }
            do {
                try await self.health.saveSymptom(metric: metric, severity: severity)
            } catch {
                self.lastHealthError = error.localizedDescription
            }
        }
    }

    func removeSymptom(_ entry: SymptomEntry) {
        symptoms.removeAll { $0.id == entry.id }
        save()
    }

    // MARK: Hygiène & traitements

    func addHygiene(kind: HygieneKind, name: String, detail: String? = nil) {
        let entry = HygieneEntry(kind: kind, name: name, detail: detail)
        hygiene.insert(entry, at: 0)
        save()
        showToast(ToastMessage(
            title: "\(kind.label) enregistré",
            subtitle: detail ?? name,
            icon: kind.icon,
            accent: kind.accent
        ))
        Task { [weak self] in
            guard let self, self.healthAvailable else { return }
            do {
                switch kind {
                case .handwashing:
                    try await self.health.saveHandwashing()
                case .toothbrushing:
                    try await self.health.saveToothbrushing()
                default:
                    break
                }
            } catch {
                self.lastHealthError = error.localizedDescription
            }
        }
    }

    func removeHygiene(_ entry: HygieneEntry) {
        hygiene.removeAll { $0.id == entry.id }
        save()
    }

    // MARK: Saisie manuelle

    func saveManual(metric: MetricDefinition, value: Double?, text: String?, date: Date = Date()) {
        let reading = ManualReading(metricID: metric.id, value: value, text: text, date: date)
        manualReadings[metric.id, default: []].insert(reading, at: 0)
        save()
        showToast(ToastMessage(
            title: "Mesure enregistrée",
            subtitle: metric.name,
            icon: metric.symbol,
            accent: .sky
        ))
        Task { [weak self] in
            guard let self, self.healthAvailable else { return }
            do {
                if metric.kind == .quantity, let value {
                    try await self.health.saveQuantity(metric: metric, value: value, date: date)
                } else if metric.kind == .category, let raw = Int(text ?? "") {
                    try await self.health.saveCategorySelection(metric: metric, value: raw, date: date)
                }
            } catch {
                self.lastHealthError = error.localizedDescription
            }
        }
    }

    func saveCategory(metric: MetricDefinition, option: CategoryOption, date: Date = Date()) {
        let reading = ManualReading(metricID: metric.id, value: Double(option.id), text: option.label, date: date)
        manualReadings[metric.id, default: []].insert(reading, at: 0)
        save()
        showToast(ToastMessage(
            title: metric.name,
            subtitle: option.label,
            icon: metric.symbol,
            accent: .mint
        ))
        Task { [weak self] in
            guard let self, self.healthAvailable else { return }
            do {
                try await self.health.saveCategorySelection(metric: metric, value: option.id, date: date)
            } catch {
                self.lastHealthError = error.localizedDescription
            }
        }
    }

    // MARK: Profil & identité

    func updateProfile(_ profile: UserProfile) {
        self.profile = profile
        save()
    }

    func signInWithApple(_ identity: AppleIdentity) {
        profile.apply(identity)
        hasCompletedOnboarding = true
        save()
        showToast(ToastMessage(
            title: "Bienvenue\(profile.firstName.isEmpty ? "" : " \(profile.firstName)")",
            subtitle: "Votre identité Apple est enregistrée localement.",
            icon: "apple.logo",
            accent: .indigo
        ))
    }

    func completeOnboarding() {
        hasCompletedOnboarding = true
        save()
    }

    func setAppearance(_ mode: AppearanceMode) {
        appearance = mode
        save()
    }

    // MARK: Effacement

    func clearAllData() {
        profile = UserProfile()
        nutrition = NutritionState()
        workouts = []
        symptoms = []
        hygiene = []
        manualReadings = [:]
        dashboard = DashboardSnapshot()
        readings = [:]
        hrvHistory = []
        sleepPhases = []
        scannedProducts = []
        healthAuthRequested = false
        healthAuthorized = false
        hasCompletedOnboarding = false
        lastHealthError = healthAvailable ? nil : "Apple Santé n’est pas disponible sur cet appareil. Les saisies restent locales."
        persistence.reset()
        save()
    }

    // MARK: Toasts

    func showToast(_ message: ToastMessage) {
        toastTask?.cancel()
        withAnimation(.spring(response: 0.42, dampingFraction: 0.82)) {
            toast = message
        }
        toastTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 3_200_000_000)
            guard !Task.isCancelled else { return }
            await MainActor.run {
                withAnimation(.easeOut(duration: 0.25)) {
                    self?.toast = nil
                }
            }
        }
    }

    // MARK: Persistance

    func save() {
        let snapshot = AppSnapshot(
            profile: profile,
            nutrition: nutrition,
            workouts: workouts,
            symptoms: symptoms,
            hygiene: hygiene,
            manualReadings: manualReadings,
            dashboard: dashboard,
            appearance: appearance,
            healthAuthRequested: healthAuthRequested,
            hasCompletedOnboarding: hasCompletedOnboarding,
            scannedProducts: scannedProducts
        )
        persistence.save(snapshot)
    }

    // MARK: Calculs

    static func recoveryScore(hrv: Double?, restingHeartRate: Double?, sleepMinutes: Double?) -> Int? {
        var components: [Double] = []
        if let hrv {
            components.append(min(max((hrv - 30) / 90, 0), 1))
        }
        if let restingHeartRate {
            components.append(min(max((70 - restingHeartRate) / 30, 0), 1))
        }
        if let sleepMinutes {
            components.append(min(max(sleepMinutes / 480, 0), 1))
        }
        guard !components.isEmpty else { return nil }
        let average = components.reduce(0, +) / Double(components.count)
        return min(100, max(0, Int((average * 100).rounded())))
    }

    static func sleepScore(minutes: Double?, phases: [SleepPhase]) -> Int? {
        guard minutes != nil || phases.contains(where: { $0.minutes > 0 }) else { return nil }
        let durationScore = min(max((minutes ?? 0) / 480, 0), 1) * 60
        let deep = phases.first { $0.id == "deep" }?.minutes ?? 0
        let rem = phases.first { $0.id == "rem" }?.minutes ?? 0
        let qualityScore = min(max((deep + rem) / 210, 0), 1) * 40
        return min(100, max(0, Int((durationScore + qualityScore).rounded())))
    }

    // MARK: Agrégats affichés

    var todayNutritionCalories: Double { nutrition.totals.calories }
    var todayWater: Double { nutrition.totals.water }
    var todayProtein: Double { nutrition.totals.protein }
    var todayCaffeine: Double { nutrition.totals.caffeine }

    var hasAnyHealthData: Bool {
        readings.values.contains { $0.source == .healthKit && $0.hasValue }
    }

    var hasAnyLocalData: Bool {
        !nutrition.meals.isEmpty || !workouts.isEmpty || !symptoms.isEmpty
            || !hygiene.isEmpty || !manualReadings.isEmpty
    }

    var recentSymptoms: [SymptomEntry] {
        symptoms.sorted { $0.date > $1.date }
    }

    var todayHygiene: [HygieneEntry] {
        let calendar = Calendar.current
        return hygiene.filter { calendar.isDateInToday($0.date) }
    }

    var todayWorkouts: [WorkoutEntry] {
        let calendar = Calendar.current
        return workouts.filter { calendar.isDateInToday($0.start) }
    }

    var sleepTotalText: String? {
        guard let minutes = dashboard.sleepMinutes, minutes > 0 else { return nil }
        return HealthFormatter.duration(minutes: minutes)
    }

    var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<12: return "Bonjour"
        case 12..<18: return "Bon après-midi"
        default: return "Bonsoir"
        }
    }
}

// MARK: - Découpage utilitaire

extension Array {
    func chunked(into size: Int) -> [[Element]] {
        guard size > 0 else { return [self] }
        var result: [[Element]] = []
        var index = 0
        while index < count {
            let end = Swift.min(index + size, count)
            result.append(Array(self[index..<end]))
            index = end
        }
        return result
    }
}
