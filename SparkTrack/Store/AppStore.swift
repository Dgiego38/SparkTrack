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
    @Published var isDemoMode: Bool
    @Published var healthAuthRequested: Bool

    // MARK: État HealthKit

    @Published var healthAvailable: Bool
    @Published var healthAuthorized: Bool = false
    @Published var isLoadingHealth: Bool = false
    @Published var lastHealthError: String?
    @Published var readings: [String: MetricReading] = [:]
    @Published var loadedCategories: Set<String> = []
    @Published var hrvHistory: [MetricPoint] = []
    @Published var sleepPhases: [SleepPhase] = DashboardSnapshot.defaultSleepPhases
    @Published var liveWorkouts: [WorkoutEntry] = []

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
            isDemoMode = snapshot.isDemoMode
            healthAuthRequested = snapshot.healthAuthRequested
        } else {
            profile = .demo
            nutrition = .demo
            workouts = WorkoutEntry.demoEntries
            symptoms = []
            hygiene = HygieneEntry.demoEntries
            manualReadings = [:]
            dashboard = .demo
            appearance = .system
            isDemoMode = true
            healthAuthRequested = false
        }

        hrvHistory = Self.demoHRVHistory()
        if !health.isAvailable {
            lastHealthError = "Apple Santé n’est pas disponible sur cet appareil. Le mode aperçu est actif."
        }
    }

    // MARK: Démarrage

    func bootstrap() async {
        guard health.isAvailable else {
            isDemoMode = true
            return
        }
        if healthAuthRequested {
            await refreshHealth()
        }
    }

    // MARK: Autorisation HealthKit

    func requestHealthAccess() async {
        guard health.isAvailable else {
            lastHealthError = HealthKitError.unavailable.localizedDescription
            isDemoMode = true
            healthAuthRequested = true
            save()
            return
        }

        isLoadingHealth = true
        defer { isLoadingHealth = false }

        do {
            try await health.requestAuthorization()
            healthAuthorized = true
            healthAuthRequested = true
            isDemoMode = false
            lastHealthError = nil
            await refreshHealth()
            showToast(ToastMessage(
                title: "Apple Santé connecté",
                subtitle: "Vos données se synchronisent automatiquement.",
                icon: "heart.fill",
                accent: .rose
            ))
        } catch {
            healthAuthorized = false
            healthAuthRequested = true
            lastHealthError = error.localizedDescription
            showToast(ToastMessage(
                title: "Accès non accordé",
                subtitle: "Le mode aperçu reste disponible.",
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

        let metrics = HealthCatalog.allMetrics.filter { metric in
            metric.kind != .clinical && metric.kind != .manual && metric.kind != .audiogram
        }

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
        }
        updateDashboardFromReadings()

        if let sleepMetric = HealthCatalog.metric(id: "sleepDeep") {
            await loadSleepPhases(metric: sleepMetric)
        }
        if let hrvMetric = HealthCatalog.metric(id: "heartRateVariability") {
            let series = await health.dailySeries(for: hrvMetric, days: 7)
            if !series.isEmpty {
                hrvHistory = series
            }
        }
        if let workoutMetric = HealthCatalog.metric(id: "workouts") {
            _ = workoutMetric
        }
        await loadRecentWorkouts()

        if readings.values.contains(where: { $0.hasValue }) {
            isDemoMode = false
        } else if healthAuthorized {
            isDemoMode = true
            lastHealthError = "Aucune donnée Apple Santé pour l’instant. Aperçu affiché."
        }
        save()
    }

    func loadCategoryIfNeeded(_ category: HealthCategory) async {
        guard health.isAvailable, !isDemoMode else { return }
        guard !loadedCategories.contains(category.id) else { return }

        var collected: [String: MetricReading] = [:]
        let metrics = category.metrics.filter {
            $0.kind != .clinical && $0.kind != .manual && $0.kind != .audiogram
        }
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
        guard health.isAvailable, !isDemoMode else { return }
        guard metric.kind != .clinical, metric.kind != .manual else { return }
        let reading = await health.latestReading(for: metric)
        readings[metric.id] = reading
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
        } catch {
            _ = metric
        }
    }

    private func loadRecentWorkouts() async {
        guard health.isAvailable else { return }
        // Les séances sont déjà résumées par la métrique « workouts ».
        if let reading = readings["workouts"], let count = reading.value, count > 0 {
            dashboard.strainScore = min(100, max(30, Int(count * 18 + 40)))
        }
    }

    private func updateDashboardFromReadings() {
        func value(_ id: String) -> Double? {
            guard let reading = readings[id], reading.source == .healthKit else { return nil }
            return reading.value
        }

        if let hrv = value("heartRateVariability") { dashboard.hrv = hrv }
        if let rhr = value("restingHeartRate") { dashboard.restingHeartRate = rhr }
        if let spo2 = value("oxygenSaturation") { dashboard.oxygenSaturation = spo2 }
        if let respiratory = value("respiratoryRate") { dashboard.respiratoryRate = respiratory }
        if let wrist = value("wristTemperature"), let base = readings["bodyTemperature"]?.value {
            dashboard.wristTemperatureDelta = wrist - base
        }
        if let steps = value("steps") { dashboard.steps = steps }
        if let energy = value("activeEnergy") { dashboard.activeEnergy = energy }
        if let exercise = value("exerciseMinutes") { dashboard.exerciseMinutes = exercise }
        if let stand = value("standMinutes") { dashboard.standHours = max(0, stand / 60) }
        if let distance = value("walkingRunningDistance") { dashboard.distanceKilometers = distance }
        if let flights = value("flightsClimbed") { dashboard.flightsClimbed = flights }
        if let daylight = value("daylightTime") { dashboard.daylightMinutes = daylight }

        dashboard.recoveryScore = Self.recoveryScore(
            hrv: dashboard.hrv,
            restingHeartRate: dashboard.restingHeartRate,
            sleepMinutes: dashboard.sleepMinutes
        )
        dashboard.sleepScore = Self.sleepScore(minutes: dashboard.sleepMinutes, phases: sleepPhases)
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
        if isDemoMode {
            return Self.demoReading(for: metric)
        }
        return readings[metric.id] ?? .unavailable(nil)
    }

    static func demoReading(for metric: MetricDefinition) -> MetricReading {
        if let value = metric.demoValue {
            var text: String? = nil
            if metric.id.hasPrefix("sleep") || metric.id == "mindfulMinutes" {
                text = HealthFormatter.duration(minutes: value)
            } else if metric.unit == "%" {
                text = HealthFormatter.percent(value)
            }
            return MetricReading(
                value: value,
                text: text,
                date: Date(),
                source: .demo,
                note: metric.note
            )
        }
        if let text = metric.demoText {
            return MetricReading(value: nil, text: text, date: Date(), source: .demo, note: metric.note)
        }
        return .unavailable(metric.note)
    }

    // MARK: Nutrition

    func addNutritionEntry(_ entry: NutritionEntry, syncToHealth: Bool = true) {
        nutrition.add(entry)
        save()
        showToast(ToastMessage(
            title: "\(entry.name)",
            subtitle: "+\(HealthFormatter.number(entry.calories)) kcal ajoutées au journal",
            icon: entry.icon.isEmpty ? "fork.knife" : entry.icon,
            accent: .green
        ))

        guard syncToHealth, !isDemoMode, healthAvailable else { return }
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

    func resetNutritionDemo() {
        nutrition = .demo
        save()
    }

    // MARK: Activité

    func addWorkout(_ entry: WorkoutEntry) {
        workouts.insert(entry, at: 0)
        dashboard.strainScore = min(100, dashboard.strainScore + 6)
        save()
        showToast(ToastMessage(
            title: "Séance enregistrée",
            subtitle: "\(entry.activityName) • \(HealthFormatter.duration(minutes: entry.durationMinutes))",
            icon: entry.symbol,
            accent: .orange
        ))
        Task { [weak self] in
            guard let self, !self.isDemoMode, self.healthAvailable else { return }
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
            guard let self, !self.isDemoMode, self.healthAvailable else { return }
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
            guard let self, !self.isDemoMode, self.healthAvailable else { return }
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
            guard let self, !self.isDemoMode, self.healthAvailable else { return }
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
            title: "\(metric.name)",
            subtitle: option.label,
            icon: metric.symbol,
            accent: .mint
        ))
        Task { [weak self] in
            guard let self, !self.isDemoMode, self.healthAvailable else { return }
            do {
                try await self.health.saveCategorySelection(metric: metric, value: option.id, date: date)
            } catch {
                self.lastHealthError = error.localizedDescription
            }
        }
    }

    // MARK: Profil

    func updateProfile(_ profile: UserProfile) {
        self.profile = profile
        save()
    }

    func setAppearance(_ mode: AppearanceMode) {
        appearance = mode
        save()
    }

    func toggleDemoMode() {
        isDemoMode.toggle()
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
            isDemoMode: isDemoMode,
            healthAuthRequested: healthAuthRequested
        )
        persistence.save(snapshot)
    }

    // MARK: Calculs

    static func recoveryScore(hrv: Double, restingHeartRate: Double, sleepMinutes: Double) -> Int {
        let hrvScore = min(max((hrv - 30) / 90, 0), 1) * 55
        let rhrScore = min(max((70 - restingHeartRate) / 30, 0), 1) * 25
        let sleepScore = min(max(sleepMinutes / 480, 0), 1) * 20
        return min(100, max(0, Int((hrvScore + rhrScore + sleepScore).rounded())))
    }

    static func sleepScore(minutes: Double, phases: [SleepPhase]) -> Int {
        let durationScore = min(max(minutes / 480, 0), 1) * 60
        let deep = phases.first { $0.id == "deep" }?.minutes ?? 0
        let rem = phases.first { $0.id == "rem" }?.minutes ?? 0
        let qualityScore = min(max((deep + rem) / 210, 0), 1) * 40
        return min(100, max(0, Int((durationScore + qualityScore).rounded())))
    }

    private static func demoHRVHistory() -> [MetricPoint] {
        let calendar = Calendar.current
        let values: [Double] = [61, 66, 70, 68, 74, 73, 76]
        return values.enumerated().compactMap { index, value in
            guard let date = calendar.date(byAdding: .day, value: index - (values.count - 1), to: Date()) else {
                return nil
            }
            return MetricPoint(date: calendar.startOfDay(for: date), value: value)
        }
    }

    // MARK: Agrégats affichés

    var todayNutritionCalories: Double { nutrition.totals.calories }
    var todayWater: Double { nutrition.totals.water }
    var todayProtein: Double { nutrition.totals.protein }
    var todayCaffeine: Double { nutrition.totals.caffeine }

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

    var sleepTotalText: String {
        HealthFormatter.duration(minutes: dashboard.sleepMinutes)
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

// MARK: - Données de démonstration des journaux

extension WorkoutEntry {
    static var demoEntries: [WorkoutEntry] {
        let calendar = Calendar.current
        let today = Date()
        func at(_ hour: Int, _ minute: Int) -> Date {
            calendar.date(bySettingHour: hour, minute: minute, second: 0, of: today) ?? today
        }
        return [
            WorkoutEntry(
                activityName: "Course à pied",
                activityRawValue: 37,
                symbol: "figure.run",
                start: at(7, 10),
                durationMinutes: 42,
                activeEnergy: 468,
                distanceKilometers: 7.4,
                note: "Allure stable, sensation facile."
            ),
            WorkoutEntry(
                activityName: "Renforcement fonctionnel",
                activityRawValue: 20,
                symbol: "figure.strengthtraining.traditional",
                start: at(18, 5),
                durationMinutes: 35,
                activeEnergy: 245,
                distanceKilometers: nil,
                note: "Gainage & haut du corps."
            )
        ]
    }
}

extension HygieneEntry {
    static var demoEntries: [HygieneEntry] {
        let calendar = Calendar.current
        let today = Date()
        func at(_ hour: Int, _ minute: Int) -> Date {
            calendar.date(bySettingHour: hour, minute: minute, second: 0, of: today) ?? today
        }
        return [
            HygieneEntry(kind: .toothbrushing, name: "Brossage du matin", detail: "2 min", date: at(7, 2)),
            HygieneEntry(kind: .handwashing, name: "Lavage des mains", detail: "20 s", date: at(9, 14)),
            HygieneEntry(kind: .vitamins, name: "Vitamine D", detail: "1 000 UI", date: at(8, 0)),
            HygieneEntry(kind: .medication, name: "Traitement quotidien", detail: "1 prise", date: at(8, 5)),
            HygieneEntry(kind: .handwashing, name: "Lavage des mains", detail: "20 s", date: at(12, 32)),
            HygieneEntry(kind: .toothbrushing, name: "Brossage du soir", detail: "2 min", date: at(22, 10))
        ]
    }
}
