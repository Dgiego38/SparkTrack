import Foundation
import HealthKit

// MARK: - Options de saisie pour les catégories

struct CategoryOption: Identifiable, Hashable {
    let id: Int
    let label: String
}

struct NutritionSyncResult {
    var written: [String] = []
    var failed: [String] = []

    var summary: String {
        if written.isEmpty && failed.isEmpty { return "Aucune valeur à synchroniser" }
        if failed.isEmpty { return "\(written.count) nutriment(s) synchronisé(s)" }
        if written.isEmpty { return "Synchronisation indisponible" }
        return "\(written.count) synchronisé(s) • \(failed.count) ignoré(s)"
    }
}

// MARK: - Erreurs

enum HealthKitError: LocalizedError {
    case unavailable
    case notAuthorized
    case typeUnavailable(String)
    case unitUnavailable(String)
    case noData
    case saveFailed(String)

    var errorDescription: String? {
        switch self {
        case .unavailable:
            return "Apple Santé n’est pas disponible sur cet appareil."
        case .notAuthorized:
            return "L’accès à Apple Santé n’a pas été autorisé."
        case .typeUnavailable(let type):
            return "Ce type de donnée n’est pas disponible sur cette version d’iOS : \(type)."
        case .unitUnavailable(let unit):
            return "Unité non prise en charge : \(unit)."
        case .noData:
            return "Aucune donnée disponible."
        case .saveFailed(let message):
            return "Enregistrement impossible : \(message)"
        }
    }
}

// MARK: - Gestionnaire HealthKit (zéro crash)

final class HealthKitManager: @unchecked Sendable {
    private let healthStore: HKHealthStore?
    let isAvailable: Bool
    /// Passe à `true` si iOS refuse certains types en écriture : la lecture reste disponible.
    private(set) var writeAuthorizationFailed = false

    init() {
        if HKHealthStore.isHealthDataAvailable() {
            healthStore = HKHealthStore()
            isAvailable = true
        } else {
            healthStore = nil
            isAvailable = false
        }
    }

    // MARK: Autorisation

    func requestAuthorization() async throws {
        guard isAvailable, let store = healthStore else {
            throw HealthKitError.unavailable
        }

        var readTypes = Set<HKObjectType>()
        var shareTypes = Set<HKSampleType>()

        for metric in HealthCatalog.allMetrics {
            // Les dossiers cliniques nécessitent un entitlement supplémentaire.
            if metric.kind == .clinical { continue }
            guard let type = objectType(for: metric) else { continue }
            readTypes.insert(type)
            if metric.isWritable, let sampleType = type as? HKSampleType {
                shareTypes.insert(sampleType)
            }
        }

        // Les 40 nutriments sont tous lus et écrits lorsqu’un identifiant existe.
        for nutrient in NutrientCatalog.all {
            guard let identifier = nutrient.hkIdentifier else { continue }
            guard let type = HKObjectType.quantityType(
                forIdentifier: HKQuantityTypeIdentifier(rawValue: identifier)
            ) else { continue }
            readTypes.insert(type)
            shareTypes.insert(type)
        }

        let workoutType = HKObjectType.workoutType()
        readTypes.insert(workoutType)
        shareTypes.insert(workoutType)

        if #available(iOS 14.0, *) {
            readTypes.insert(HKObjectType.electrocardiogramType())
        }
        if #available(iOS 13.0, *) {
            readTypes.insert(HKObjectType.audiogramSampleType())
        }
        if #available(iOS 18.0, *) {
            readTypes.insert(HKObjectType.stateOfMindType())
        }

        do {
            try await store.requestAuthorization(toShare: shareTypes, read: readTypes)
        } catch {
            // Certains types (ECG, audiogramme, données générées par Apple Watch…)
            // peuvent être refusés en écriture selon l'appareil ou la version d'iOS.
            // On retente en lecture seule pour ne jamais bloquer l'application.
            try await store.requestAuthorization(toShare: [], read: readTypes)
            writeAuthorizationFailed = true
        }
    }

    // MARK: Lecture

    func latestReading(for metric: MetricDefinition) async -> MetricReading {
        guard isAvailable, healthStore != nil else {
            return .unavailable("Apple Santé n’est pas disponible sur cet appareil.")
        }

        do {
            switch metric.kind {
            case .quantity:
                return try await quantityReading(for: metric)
            case .category:
                return try await categoryReading(for: metric)
            case .characteristic:
                return try await characteristicReading(for: metric)
            case .workout:
                return try await workoutReading()
            case .electrocardiogram:
                return try await electrocardiogramReading()
            case .audiogram:
                return try await audiogramReading()
            case .stateOfMind:
                return try await stateOfMindReading()
            case .clinical:
                return .unavailable("Nécessite l’entitlement « Dossiers de santé » et un profil de provisionnement compatible.")
            case .manual:
                return .unavailable("Cette métrique est enregistrée localement.")
            }
        } catch {
            return .unavailable(error.localizedDescription)
        }
    }

    func history(for metric: MetricDefinition, days: Int = 14) async -> [MetricReading] {
        guard isAvailable, healthStore != nil else { return [] }
        // `objectType(for:)` renvoie un `HKObjectType` (qui couvre aussi les
        // caractéristiques) : les lectures d'échantillons exigent un `HKSampleType`.
        guard let type = objectType(for: metric) as? HKSampleType else { return [] }

        let calendar = Calendar.current
        let end = Date()
        let start = calendar.date(byAdding: .day, value: -max(days, 1), to: end) ?? end
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end, options: .strictStartDate)

        do {
            switch metric.kind {
            case .quantity:
                guard let unit = hkUnit(for: metric.unit) else { return [] }
                let samples = try await samples(type: type, predicate: predicate, limit: 30, ascending: false)
                return samples.compactMap { sample in
                    guard let quantitySample = sample as? HKQuantitySample else { return nil }
                    return MetricReading(
                        value: quantitySample.quantity.doubleValue(for: unit),
                        text: nil,
                        date: quantitySample.endDate,
                        source: .healthKit,
                        note: nil
                    )
                }
            case .category:
                let samples = try await samples(type: type, predicate: predicate, limit: 30, ascending: false)
                return samples.compactMap { sample in
                    guard let categorySample = sample as? HKCategorySample else { return nil }
                    return MetricReading(
                        value: nil,
                        text: categoryText(for: metric, sample: categorySample),
                        date: categorySample.endDate,
                        source: .healthKit,
                        note: nil
                    )
                }
            default:
                return []
            }
        } catch {
            return []
        }
    }

    func dailySeries(for metric: MetricDefinition, days: Int = 7) async -> [MetricPoint] {
        guard isAvailable, healthStore != nil else { return [] }
        guard metric.kind == .quantity,
              let type = objectType(for: metric) as? HKQuantityType,
              let unit = hkUnit(for: metric.unit) else {
            return []
        }

        let calendar = Calendar.current
        let end = Date()
        let start = calendar.startOfDay(
            for: calendar.date(byAdding: .day, value: -(max(days, 1) - 1), to: end) ?? end
        )
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end, options: .strictStartDate)
        let options: HKStatisticsOptions = metric.aggregation == .sum ? .cumulativeSum : .discreteAverage

        do {
            return try await statisticsCollection(
                type: type,
                predicate: predicate,
                options: options,
                unit: unit,
                start: start,
                end: end
            )
        } catch {
            return []
        }
    }

    // MARK: Écriture

    func saveQuantity(metric: MetricDefinition, value: Double, date: Date = Date()) async throws {
        guard isAvailable, let store = healthStore else { throw HealthKitError.unavailable }
        guard let type = objectType(for: metric) as? HKQuantityType else {
            throw HealthKitError.typeUnavailable(metric.hkIdentifier ?? metric.name)
        }
        guard let unit = hkUnit(for: metric.unit) else {
            throw HealthKitError.unitUnavailable(metric.unit ?? "")
        }
        let quantity = HKQuantity(unit: unit, doubleValue: value)
        let sample = HKQuantitySample(type: type, quantity: quantity, start: date, end: date)
        do {
            try await store.save(sample)
        } catch {
            throw HealthKitError.saveFailed(error.localizedDescription)
        }
    }

    func saveCategory(metric: MetricDefinition, value: Int, date: Date = Date(), duration: TimeInterval = 0) async throws {
        guard isAvailable, let store = healthStore else { throw HealthKitError.unavailable }
        guard let type = objectType(for: metric) as? HKCategoryType else {
            throw HealthKitError.typeUnavailable(metric.hkIdentifier ?? metric.name)
        }
        let start = date.addingTimeInterval(-max(duration, 0))
        let sample = HKCategorySample(type: type, value: value, start: start, end: date)
        do {
            try await store.save(sample)
        } catch {
            throw HealthKitError.saveFailed(error.localizedDescription)
        }
    }

    func saveSymptom(metric: MetricDefinition, severity: Int, date: Date = Date()) async throws {
        let value: Int
        switch severity {
        case 1, 2:
            value = HKCategoryValueSeverity.mild.rawValue
        case 3:
            value = HKCategoryValueSeverity.moderate.rawValue
        default:
            value = HKCategoryValueSeverity.severe.rawValue
        }
        try await saveCategory(metric: metric, value: value, date: date)
    }

    func saveCategorySelection(metric: MetricDefinition, value: Int, date: Date = Date()) async throws {
        if metric.categoryStyle == .severity {
            try await saveSymptom(metric: metric, severity: value, date: date)
        } else {
            try await saveCategory(metric: metric, value: value, date: date)
        }
    }

    func saveHandwashing(date: Date = Date(), duration: TimeInterval = 20) async throws {
        guard let metric = HealthCatalog.metric(id: "handwashing") else { return }
        try await saveCategory(
            metric: metric,
            value: HKCategoryValue.notApplicable.rawValue,
            date: date,
            duration: duration
        )
    }

    func saveToothbrushing(date: Date = Date(), duration: TimeInterval = 120) async throws {
        guard let metric = HealthCatalog.metric(id: "toothbrushing") else { return }
        try await saveCategory(
            metric: metric,
            value: HKCategoryValue.notApplicable.rawValue,
            date: date,
            duration: duration
        )
    }

    func saveNutrition(_ values: NutrientValues, date: Date = Date()) async -> NutritionSyncResult {
        var result = NutritionSyncResult()
        guard isAvailable, let store = healthStore else {
            result.failed = NutrientCatalog.all
                .filter { values[$0.id] > 0 }
                .map(\.name)
            return result
        }

        for nutrient in NutrientCatalog.all {
            let value = values[nutrient.id]
            guard value > 0 else { continue }
            guard let identifier = nutrient.hkIdentifier else { continue }
            guard let type = HKObjectType.quantityType(
                forIdentifier: HKQuantityTypeIdentifier(rawValue: identifier)
            ) else {
                result.failed.append(nutrient.name)
                continue
            }
            guard let unit = hkUnit(for: nutrient.unit) else {
                result.failed.append(nutrient.name)
                continue
            }
            let quantity = HKQuantity(unit: unit, doubleValue: value)
            let sample = HKQuantitySample(type: type, quantity: quantity, start: date, end: date)
            do {
                try await store.save(sample)
                result.written.append(nutrient.name)
            } catch {
                result.failed.append(nutrient.name)
            }
        }
        return result
    }

    func saveWorkout(_ entry: WorkoutEntry) async throws {
        guard isAvailable, let store = healthStore else { throw HealthKitError.unavailable }
        let activityType = HKWorkoutActivityType(rawValue: entry.activityRawValue) ?? .other
        let energy = HKQuantity(unit: .kilocalorie(), doubleValue: max(entry.activeEnergy, 0))
        let distance: HKQuantity? = {
            guard let kilometers = entry.distanceKilometers, kilometers > 0 else { return nil }
            return HKQuantity(unit: .meter(), doubleValue: kilometers * 1000)
        }()
        let workout = HKWorkout(
            activityType: activityType,
            start: entry.start,
            end: entry.end,
            duration: max(entry.durationMinutes * 60, 1),
            totalEnergyBurned: energy,
            totalDistance: distance,
            metadata: [HKMetadataKeyIndoorWorkout: false]
        )
        do {
            try await store.save(workout)
        } catch {
            throw HealthKitError.saveFailed(error.localizedDescription)
        }
    }

    // MARK: Options de catégorie

    func categoryOptions(for metric: MetricDefinition) -> [CategoryOption] {
        if metric.categoryStyle == .severity {
            return (1...5).map { level in
                CategoryOption(id: level, label: severityLabel(level))
            }
        }

        switch metric.id {
        case "menstrualFlow":
            return [
                CategoryOption(id: HKCategoryValueMenstrualFlow.light.rawValue, label: "Léger"),
                CategoryOption(id: HKCategoryValueMenstrualFlow.medium.rawValue, label: "Moyen"),
                CategoryOption(id: HKCategoryValueMenstrualFlow.heavy.rawValue, label: "Abondant"),
                CategoryOption(id: HKCategoryValueMenstrualFlow.none.rawValue, label: "Aucun")
            ]
        case "cervicalMucus":
            return [
                CategoryOption(id: HKCategoryValueCervicalMucusQuality.dry.rawValue, label: "Sèche"),
                CategoryOption(id: HKCategoryValueCervicalMucusQuality.sticky.rawValue, label: "Collante"),
                CategoryOption(id: HKCategoryValueCervicalMucusQuality.creamy.rawValue, label: "Crémeuse"),
                CategoryOption(id: HKCategoryValueCervicalMucusQuality.watery.rawValue, label: "Aqueuse"),
                CategoryOption(id: HKCategoryValueCervicalMucusQuality.eggWhite.rawValue, label: "Blanc d’œuf")
            ]
        case "ovulationTest":
            return [
                CategoryOption(id: HKCategoryValueOvulationTestResult.negative.rawValue, label: "Négatif"),
                CategoryOption(id: HKCategoryValueOvulationTestResult.luteinizingHormoneSurge.rawValue, label: "Pic LH"),
                CategoryOption(id: HKCategoryValueOvulationTestResult.estrogenSurge.rawValue, label: "Pic d’œstrogènes"),
                CategoryOption(id: HKCategoryValueOvulationTestResult.indeterminate.rawValue, label: "Indéterminé")
            ]
        case "pregnancyTest":
            return [
                CategoryOption(id: HKCategoryValuePregnancyTestResult.negative.rawValue, label: "Négatif"),
                CategoryOption(id: HKCategoryValuePregnancyTestResult.positive.rawValue, label: "Positif"),
                CategoryOption(id: HKCategoryValuePregnancyTestResult.indeterminate.rawValue, label: "Indéterminé")
            ]
        case "progesteroneTest":
            return [
                CategoryOption(id: HKCategoryValueProgesteroneTestResult.negative.rawValue, label: "Négatif"),
                CategoryOption(id: HKCategoryValueProgesteroneTestResult.positive.rawValue, label: "Positif"),
                CategoryOption(id: HKCategoryValueProgesteroneTestResult.indeterminate.rawValue, label: "Indéterminé")
            ]
        case "contraceptive":
            return [
                CategoryOption(id: HKCategoryValueContraceptive.oral.rawValue, label: "Pilule"),
                CategoryOption(id: HKCategoryValueContraceptive.patch.rawValue, label: "Patch"),
                CategoryOption(id: HKCategoryValueContraceptive.intravaginalRing.rawValue, label: "Anneau vaginal"),
                CategoryOption(id: HKCategoryValueContraceptive.injection.rawValue, label: "Injection"),
                CategoryOption(id: HKCategoryValueContraceptive.implant.rawValue, label: "Implant"),
                CategoryOption(id: HKCategoryValueContraceptive.intrauterineDevice.rawValue, label: "DIU")
            ]
        default:
            return [CategoryOption(id: HKCategoryValue.notApplicable.rawValue, label: "Marquer comme présent")]
        }
    }

    // MARK: Lecture quantité

    private func quantityReading(for metric: MetricDefinition) async throws -> MetricReading {
        guard let type = objectType(for: metric) as? HKQuantityType else {
            throw HealthKitError.typeUnavailable(metric.hkIdentifier ?? metric.name)
        }
        guard let unit = hkUnit(for: metric.unit) else {
            throw HealthKitError.unitUnavailable(metric.unit ?? "")
        }

        switch metric.aggregation {
        case .sum:
            let start = Calendar.current.startOfDay(for: Date())
            let predicate = HKQuery.predicateForSamples(withStart: start, end: Date(), options: .strictStartDate)
            let statistics = try await statistics(type: type, predicate: predicate, options: .cumulativeSum)
            guard let quantity = statistics?.sumQuantity() else {
                throw HealthKitError.noData
            }
            return MetricReading(
                value: quantity.doubleValue(for: unit),
                text: nil,
                date: Date(),
                source: .healthKit,
                note: nil
            )
        case .average:
            let end = Date()
            let start = Calendar.current.date(byAdding: .day, value: -7, to: end) ?? end
            let predicate = HKQuery.predicateForSamples(withStart: start, end: end, options: .strictStartDate)
            let statistics = try await statistics(type: type, predicate: predicate, options: .discreteAverage)
            guard let quantity = statistics?.averageQuantity() else {
                throw HealthKitError.noData
            }
            return MetricReading(
                value: quantity.doubleValue(for: unit),
                text: nil,
                date: Date(),
                source: .healthKit,
                note: nil
            )
        case .latest:
            guard let sample = try await samples(type: type, predicate: nil, limit: 1, ascending: false).first as? HKQuantitySample else {
                throw HealthKitError.noData
            }
            return MetricReading(
                value: sample.quantity.doubleValue(for: unit),
                text: nil,
                date: sample.endDate,
                source: .healthKit,
                note: nil
            )
        }
    }

    // MARK: Lecture catégorie

    private func categoryReading(for metric: MetricDefinition) async throws -> MetricReading {
        if metric.id.hasPrefix("sleep") {
            let breakdown = try await sleepBreakdown()
            switch metric.id {
            case "sleepTotal":
                return MetricReading(value: breakdown.totalMinutes, text: HealthFormatter.duration(minutes: breakdown.totalMinutes), date: breakdown.end, source: .healthKit)
            case "sleepInBed":
                return MetricReading(value: breakdown.inBedMinutes, text: HealthFormatter.duration(minutes: breakdown.inBedMinutes), date: breakdown.end, source: .healthKit)
            case "sleepDeep":
                return MetricReading(value: breakdown.deepMinutes, text: HealthFormatter.duration(minutes: breakdown.deepMinutes), date: breakdown.end, source: .healthKit)
            case "sleepREM":
                return MetricReading(value: breakdown.remMinutes, text: HealthFormatter.duration(minutes: breakdown.remMinutes), date: breakdown.end, source: .healthKit)
            case "sleepLight":
                return MetricReading(value: breakdown.lightMinutes, text: HealthFormatter.duration(minutes: breakdown.lightMinutes), date: breakdown.end, source: .healthKit)
            case "sleepAwake":
                return MetricReading(value: breakdown.awakeMinutes, text: HealthFormatter.duration(minutes: breakdown.awakeMinutes), date: breakdown.end, source: .healthKit)
            default:
                break
            }
        }

        guard let type = objectType(for: metric) as? HKCategoryType else {
            throw HealthKitError.typeUnavailable(metric.hkIdentifier ?? metric.name)
        }

        if metric.id == "mindfulMinutes" {
            let minutes = try await categoryDurationToday(type: type)
            return MetricReading(
                value: minutes,
                text: HealthFormatter.duration(minutes: minutes),
                date: Date(),
                source: .healthKit,
                note: nil
            )
        }

        if metric.id == "handwashing" || metric.id == "toothbrushing" {
            let count = try await categoryCountToday(type: type)
            return MetricReading(
                value: Double(count),
                text: "\(count) validation(s)",
                date: Date(),
                source: .healthKit,
                note: nil
            )
        }

        if metric.id == "standHours" {
            let count = try await categoryCountToday(type: type)
            return MetricReading(
                value: Double(count),
                text: "\(count) h",
                date: Date(),
                source: .healthKit,
                note: nil
            )
        }

        guard let sample = try await samples(type: type, predicate: nil, limit: 1, ascending: false).first as? HKCategorySample else {
            throw HealthKitError.noData
        }
        return MetricReading(
            value: nil,
            text: categoryText(for: metric, sample: sample),
            date: sample.endDate,
            source: .healthKit,
            note: nil
        )
    }

    // MARK: Lecture caractéristique

    private func characteristicReading(for metric: MetricDefinition) async throws -> MetricReading {
        guard isAvailable, let store = healthStore else { throw HealthKitError.unavailable }
        switch metric.id {
        case "dateOfBirth":
            let components = try store.dateOfBirthComponents()
            guard let date = Calendar.current.date(from: components) else { throw HealthKitError.noData }
            let formatter = DateFormatter()
            formatter.locale = HealthFormatter.frenchLocale
            formatter.dateFormat = "dd/MM/yyyy"
            return MetricReading(value: nil, text: formatter.string(from: date), date: date, source: .healthKit)
        case "biologicalSex":
            let sex = try store.biologicalSex()
            return MetricReading(value: nil, text: biologicalSexLabel(sex.biologicalSex), date: nil, source: .healthKit)
        case "bloodType":
            let bloodType = try store.bloodType()
            return MetricReading(value: nil, text: bloodTypeLabel(bloodType.bloodType), date: nil, source: .healthKit)
        case "fitzpatrick":
            let skinType = try store.fitzpatrickSkinType()
            return MetricReading(value: nil, text: fitzpatrickLabel(skinType.skinType), date: nil, source: .healthKit)
        case "wheelchairUse":
            let wheelchair = try store.wheelchairUse()
            return MetricReading(value: nil, text: wheelchairLabel(wheelchair.wheelchairUse), date: nil, source: .healthKit)
        default:
            throw HealthKitError.typeUnavailable(metric.name)
        }
    }

    // MARK: Lecture activité

    private func workoutReading() async throws -> MetricReading {
        let end = Date()
        let start = Calendar.current.date(byAdding: .day, value: -7, to: end) ?? end
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end, options: .strictStartDate)
        let samples = try await samples(type: HKObjectType.workoutType(), predicate: predicate, limit: 40, ascending: false)
        let workouts = samples.compactMap { $0 as? HKWorkout }
        guard !workouts.isEmpty else { throw HealthKitError.noData }
        let totalMinutes = workouts.reduce(0) { $0 + $1.duration / 60 }
        let names = workouts.prefix(3).map { WorkoutCatalog.name(forRawValue: $0.workoutActivityType.rawValue) }
        let detail = names.joined(separator: " • ")
        return MetricReading(
            value: Double(workouts.count),
            text: "\(workouts.count) séances • \(HealthFormatter.duration(minutes: totalMinutes))\(detail.isEmpty ? "" : " — \(detail)")",
            date: workouts.first?.endDate,
            source: .healthKit,
            note: nil
        )
    }

    // MARK: Lecture ECG

    private func electrocardiogramReading() async throws -> MetricReading {
        if #available(iOS 14.0, *) {
            // `electrocardiogramType()` est non optionnel et déjà un `HKSampleType`.
            let type = HKObjectType.electrocardiogramType()
            let samples = try await samples(type: type, predicate: nil, limit: 10, ascending: false)
            guard let latest = samples.first as? HKElectrocardiogram else {
                throw HealthKitError.noData
            }
            let classification = String(describing: latest.classification)
            let label = Self.ecgLabels[classification] ?? "Lecture disponible"
            return MetricReading(
                value: Double(samples.count),
                text: "Dernier : \(label) • \(samples.count) ECG",
                date: latest.endDate,
                source: .healthKit,
                note: nil
            )
        }
        throw HealthKitError.typeUnavailable("ECG (iOS 14+)")
    }

    // MARK: Lecture audiogramme

    private func audiogramReading() async throws -> MetricReading {
        if #available(iOS 13.0, *) {
            // `audiogramSampleType()` est non optionnel et déjà un `HKSampleType`.
            let type = HKObjectType.audiogramSampleType()
            let samples = try await samples(type: type, predicate: nil, limit: 1, ascending: false)
            guard let latest = samples.first as? HKAudiogramSample else {
                throw HealthKitError.noData
            }
            let points = latest.sensitivityPoints.count
            return MetricReading(
                value: Double(points),
                text: "Audiogramme • \(points) fréquence(s)",
                date: latest.endDate,
                source: .healthKit,
                note: nil
            )
        }
        throw HealthKitError.typeUnavailable("Audiogramme (iOS 13+)")
    }

    // MARK: Lecture état d’esprit

    private func stateOfMindReading() async throws -> MetricReading {
        if #available(iOS 18.0, *) {
            // `stateOfMindType()` est non optionnel et déjà un `HKSampleType`.
            let type = HKObjectType.stateOfMindType()
            let samples = try await samples(type: type, predicate: nil, limit: 1, ascending: false)
            guard let latest = samples.first as? HKStateOfMind else {
                throw HealthKitError.noData
            }
            let valence = latest.valence
            return MetricReading(
                value: valence,
                text: valenceLabel(valence),
                date: latest.endDate,
                source: .healthKit,
                note: nil
            )
        }
        throw HealthKitError.typeUnavailable("État d’esprit (iOS 18+)")
    }

    // MARK: Sommeil

    struct SleepBreakdown {
        var totalMinutes: Double = 0
        var inBedMinutes: Double = 0
        var awakeMinutes: Double = 0
        var remMinutes: Double = 0
        var deepMinutes: Double = 0
        var lightMinutes: Double = 0
        var start: Date?
        var end: Date?
    }

    func sleepBreakdown() async throws -> SleepBreakdown {
        guard let type = objectType(for: HealthCatalog.metric(id: "sleepTotal") ?? MetricDefinition(
            id: "sleepTotal", name: "Sommeil", group: "Sommeil", kind: .category,
            hkIdentifier: "HKCategoryTypeIdentifierSleepAnalysis", demoText: nil, symbol: "bed.double.fill"
        )) as? HKCategoryType else {
            throw HealthKitError.typeUnavailable("Sommeil")
        }
        let end = Date()
        let start = Calendar.current.date(byAdding: .hour, value: -36, to: end) ?? end
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end, options: .strictStartDate)
        let samples = try await samples(type: type, predicate: predicate, limit: 0, ascending: true)
        var breakdown = SleepBreakdown()
        for sample in samples {
            guard let categorySample = sample as? HKCategorySample else { continue }
            let minutes = max(0, categorySample.endDate.timeIntervalSince(categorySample.startDate) / 60)
            switch categorySample.value {
            case 0:
                breakdown.inBedMinutes += minutes
            case 1, 6:
                breakdown.totalMinutes += minutes
                breakdown.lightMinutes += minutes
            case 2:
                breakdown.awakeMinutes += minutes
            case 3:
                breakdown.totalMinutes += minutes
                breakdown.lightMinutes += minutes
            case 4:
                breakdown.totalMinutes += minutes
                breakdown.deepMinutes += minutes
            case 5:
                breakdown.totalMinutes += minutes
                breakdown.remMinutes += minutes
            default:
                break
            }
            if breakdown.start == nil || categorySample.startDate < (breakdown.start ?? end) {
                breakdown.start = categorySample.startDate
            }
            if breakdown.end == nil || categorySample.endDate > (breakdown.end ?? start) {
                breakdown.end = categorySample.endDate
            }
        }
        if breakdown.totalMinutes == 0 && breakdown.inBedMinutes > 0 {
            breakdown.totalMinutes = max(0, breakdown.inBedMinutes - breakdown.awakeMinutes)
            breakdown.lightMinutes = breakdown.totalMinutes
        }
        guard breakdown.totalMinutes > 0 || breakdown.inBedMinutes > 0 else {
            throw HealthKitError.noData
        }
        return breakdown
    }

    // MARK: Requêtes asynchrones

    private func samples(type: HKSampleType, predicate: NSPredicate?, limit: Int, ascending: Bool) async throws -> [HKSample] {
        guard let store = healthStore else { throw HealthKitError.unavailable }
        return try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<[HKSample], Error>) in
            let sort = NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: ascending)
            let query = HKSampleQuery(sampleType: type, predicate: predicate, limit: limit, sortDescriptors: [sort]) { _, samples, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }
                continuation.resume(returning: samples ?? [])
            }
            store.execute(query)
        }
    }

    private func statistics(type: HKQuantityType, predicate: NSPredicate?, options: HKStatisticsOptions) async throws -> HKStatistics? {
        guard let store = healthStore else { throw HealthKitError.unavailable }
        return try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<HKStatistics?, Error>) in
            let query = HKStatisticsQuery(quantityType: type, quantitySamplePredicate: predicate, options: options) { _, statistics, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }
                continuation.resume(returning: statistics)
            }
            store.execute(query)
        }
    }

    private func statisticsCollection(
        type: HKQuantityType,
        predicate: NSPredicate?,
        options: HKStatisticsOptions,
        unit: HKUnit,
        start: Date,
        end: Date
    ) async throws -> [MetricPoint] {
        guard let store = healthStore else { throw HealthKitError.unavailable }
        return try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<[MetricPoint], Error>) in
            let query = HKStatisticsCollectionQuery(
                quantityType: type,
                quantitySamplePredicate: predicate,
                options: options,
                anchorDate: start,
                intervalComponents: DateComponents(day: 1)
            )
            query.initialResultsHandler = { _, collection, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }
                guard let collection else {
                    continuation.resume(returning: [])
                    return
                }
                var points: [MetricPoint] = []
                collection.enumerateStatistics(from: start, to: end) { statistics, _ in
                    let quantity = options.contains(.cumulativeSum)
                        ? statistics.sumQuantity()
                        : statistics.averageQuantity()
                    if let quantity {
                        points.append(MetricPoint(date: statistics.startDate, value: quantity.doubleValue(for: unit)))
                    }
                }
                continuation.resume(returning: points)
            }
            store.execute(query)
        }
    }

    private func categoryDurationToday(type: HKCategoryType) async throws -> Double {
        let start = Calendar.current.startOfDay(for: Date())
        let predicate = HKQuery.predicateForSamples(withStart: start, end: Date(), options: .strictStartDate)
        let samples = try await samples(type: type, predicate: predicate, limit: 0, ascending: false)
        let seconds = samples.reduce(0) { partial, sample in
            partial + max(0, sample.endDate.timeIntervalSince(sample.startDate))
        }
        return seconds / 60
    }

    private func categoryCountToday(type: HKCategoryType) async throws -> Int {
        let start = Calendar.current.startOfDay(for: Date())
        let predicate = HKQuery.predicateForSamples(withStart: start, end: Date(), options: .strictStartDate)
        let samples = try await samples(type: type, predicate: predicate, limit: 0, ascending: false)
        return samples.count
    }

    // MARK: Types & unités

    private func objectType(for metric: MetricDefinition) -> HKObjectType? {
        guard let identifier = metric.hkIdentifier else {
            switch metric.kind {
            case .workout:
                return HKObjectType.workoutType()
            case .electrocardiogram:
                if #available(iOS 14.0, *) {
                    return HKObjectType.electrocardiogramType()
                }
                return nil
            case .audiogram:
                if #available(iOS 13.0, *) {
                    return HKObjectType.audiogramSampleType()
                }
                return nil
            case .stateOfMind:
                if #available(iOS 18.0, *) {
                    return HKObjectType.stateOfMindType()
                }
                return nil
            default:
                return nil
            }
        }

        switch metric.kind {
        case .quantity:
            return HKObjectType.quantityType(
                forIdentifier: HKQuantityTypeIdentifier(rawValue: identifier)
            )
        case .category:
            return HKObjectType.categoryType(
                forIdentifier: HKCategoryTypeIdentifier(rawValue: identifier)
            )
        case .characteristic:
            return HKObjectType.characteristicType(
                forIdentifier: HKCharacteristicTypeIdentifier(rawValue: identifier)
            )
        case .clinical:
            return HKObjectType.clinicalType(
                forIdentifier: HKClinicalTypeIdentifier(rawValue: identifier)
            )
        case .workout:
            return HKObjectType.workoutType()
        case .electrocardiogram:
            if #available(iOS 14.0, *) {
                return HKObjectType.electrocardiogramType()
            }
            return nil
        case .audiogram:
            if #available(iOS 13.0, *) {
                return HKObjectType.audiogramSampleType()
            }
            return nil
        case .stateOfMind:
            if #available(iOS 18.0, *) {
                return HKObjectType.stateOfMindType()
            }
            return nil
        case .manual:
            return nil
        }
    }

    private func hkUnit(for unit: String?) -> HKUnit? {
        guard let unit, !unit.isEmpty else { return nil }
        switch unit {
        case "pas", "count", "score", "étages", "verres", "index":
            return HKUnit.count()
        case "kcal":
            return HKUnit.kilocalorie()
        case "g":
            return HKUnit.gram()
        case "mg":
            return HKUnit.gramUnit(with: .milli)
        case "µg":
            return HKUnit.gramUnit(with: .micro)
        case "kg":
            return HKUnit.gramUnit(with: .kilo)
        case "ml", "mL":
            return HKUnit.literUnit(with: .milli)
        case "L":
            return HKUnit.liter()
        case "m":
            return HKUnit.meter()
        case "km":
            return HKUnit.meterUnit(with: .kilo)
        case "cm":
            return HKUnit.meterUnit(with: .centi)
        case "mm":
            return HKUnit.meterUnit(with: .milli)
        case "ms":
            return HKUnit.secondUnit(with: .milli)
        case "s":
            return HKUnit.second()
        case "min":
            return HKUnit.minute()
        case "h":
            return HKUnit.hour()
        case "bpm", "count/min", "rpm":
            return HKUnit.count().unitDivided(by: HKUnit.minute())
        case "km/h":
            return HKUnit.meterUnit(with: .kilo).unitDivided(by: HKUnit.hour())
        case "m/s":
            return HKUnit.meter().unitDivided(by: HKUnit.second())
        case "mmHg":
            return HKUnit.millimeterOfMercury()
        case "mg/dL":
            return HKUnit.gramUnit(with: .milli).unitDivided(by: HKUnit.literUnit(with: .deci))
        case "°C":
            return HKUnit.degreeCelsius()
        case "%":
            return HKUnit.percent()
        case "W":
            return HKUnit.watt()
        case "L/min":
            return HKUnit.liter().unitDivided(by: HKUnit.minute())
        case "mL/kg/min":
            return HKUnit.literUnit(with: .milli)
                .unitDivided(by: HKUnit.gramUnit(with: .kilo))
                .unitDivided(by: HKUnit.minute())
        case "kcal/h/kg":
            return HKUnit.kilocalorie()
                .unitDivided(by: HKUnit.hour())
                .unitDivided(by: HKUnit.gramUnit(with: .kilo))
        case "UI":
            return HKUnit.internationalUnit()
        case "µS":
            return HKUnit.siemenUnit(with: .micro)
        case "dB":
            return HKUnit.decibelAWeightedSoundPressureLevel()
        case "dB HL":
            return HKUnit.decibelHearingLevel()
        default:
            return nil
        }
    }

    // MARK: Libellés

    private func categoryText(for metric: MetricDefinition, sample: HKCategorySample) -> String {
        switch metric.categoryStyle {
        case .severity:
            return severityText(sample.value)
        case .menstrualFlow:
            return menstrualText(sample.value)
        case .cervicalMucus:
            return cervicalText(sample.value)
        case .testResult:
            return testResultText(metricID: metric.id, value: sample.value)
        case .duration:
            let minutes = max(0, sample.endDate.timeIntervalSince(sample.startDate) / 60)
            return minutes > 0 ? HealthFormatter.duration(minutes: minutes) : "Validé"
        case .standHour:
            return "Debout"
        case .event:
            return "Notification"
        case .sleep:
            return "Sommeil"
        case .generic:
            return "Enregistré"
        }
    }

    private func severityText(_ rawValue: Int) -> String {
        guard let severity = HKCategoryValueSeverity(rawValue: rawValue) else {
            return "Sévérité \(rawValue)"
        }
        switch severity {
        case .notPresent: return "Absent"
        case .mild: return "Légère"
        case .moderate: return "Modérée"
        case .severe: return "Sévère"
        case .unspecified: return "Non précisé"
        @unknown default: return "Sévérité \(rawValue)"
        }
    }

    private func severityLabel(_ level: Int) -> String {
        switch level {
        case 1: return "1 / 5 — Très légère"
        case 2: return "2 / 5 — Légère"
        case 3: return "3 / 5 — Modérée"
        case 4: return "4 / 5 — Importante"
        default: return "5 / 5 — Sévère"
        }
    }

    private func menstrualText(_ rawValue: Int) -> String {
        guard let flow = HKCategoryValueMenstrualFlow(rawValue: rawValue) else { return "Enregistré" }
        switch flow {
        case .light: return "Léger"
        case .medium: return "Moyen"
        case .heavy: return "Abondant"
        case .none: return "Aucun"
        case .unspecified: return "Non précisé"
        @unknown default: return "Enregistré"
        }
    }

    private func cervicalText(_ rawValue: Int) -> String {
        guard let quality = HKCategoryValueCervicalMucusQuality(rawValue: rawValue) else { return "Enregistré" }
        switch quality {
        case .dry: return "Sèche"
        case .sticky: return "Collante"
        case .creamy: return "Crémeuse"
        case .watery: return "Aqueuse"
        case .eggWhite: return "Blanc d’œuf"
        @unknown default: return "Enregistré"
        }
    }

    private func testResultText(metricID: String, value: Int) -> String {
        if metricID == "ovulationTest" {
            guard let result = HKCategoryValueOvulationTestResult(rawValue: value) else { return "Enregistré" }
            switch result {
            case .negative: return "Négatif"
            case .luteinizingHormoneSurge: return "Pic LH"
            case .estrogenSurge: return "Pic d’œstrogènes"
            case .indeterminate: return "Indéterminé"
            @unknown default: return "Enregistré"
            }
        }
        if metricID == "pregnancyTest" {
            guard let result = HKCategoryValuePregnancyTestResult(rawValue: value) else { return "Enregistré" }
            switch result {
            case .negative: return "Négatif"
            case .positive: return "Positif"
            case .indeterminate: return "Indéterminé"
            @unknown default: return "Enregistré"
            }
        }
        if metricID == "progesteroneTest" {
            guard let result = HKCategoryValueProgesteroneTestResult(rawValue: value) else { return "Enregistré" }
            switch result {
            case .negative: return "Négatif"
            case .positive: return "Positif"
            case .indeterminate: return "Indéterminé"
            @unknown default: return "Enregistré"
            }
        }
        return "Enregistré"
    }

    private func biologicalSexLabel(_ sex: HKBiologicalSex) -> String {
        switch sex {
        case .female: return "Femme"
        case .male: return "Homme"
        case .other: return "Autre"
        case .notSet: return "Non renseigné"
        @unknown default: return "Non renseigné"
        }
    }

    private func bloodTypeLabel(_ bloodType: HKBloodType) -> String {
        switch bloodType {
        case .aPositive: return "A+"
        case .aNegative: return "A−"
        case .bPositive: return "B+"
        case .bNegative: return "B−"
        case .abPositive: return "AB+"
        case .abNegative: return "AB−"
        case .oPositive: return "O+"
        case .oNegative: return "O−"
        case .notSet: return "Non renseigné"
        @unknown default: return "Non renseigné"
        }
    }

    private func fitzpatrickLabel(_ skinType: HKFitzpatrickSkinType) -> String {
        switch skinType {
        case .I: return "Type I"
        case .II: return "Type II"
        case .III: return "Type III"
        case .IV: return "Type IV"
        case .V: return "Type V"
        case .VI: return "Type VI"
        case .notSet: return "Non renseigné"
        @unknown default: return "Non renseigné"
        }
    }

    private func wheelchairLabel(_ use: HKWheelchairUse) -> String {
        switch use {
        case .yes: return "Oui"
        case .no: return "Non"
        case .notSet: return "Non renseigné"
        @unknown default: return "Non renseigné"
        }
    }

    private func valenceLabel(_ valence: Double) -> String {
        switch valence {
        case ..<(-0.6): return "Très désagréable"
        case ..<(-0.2): return "Désagréable"
        case ..<0.2: return "Neutre"
        case ..<0.6: return "Agréable"
        default: return "Très agréable"
        }
    }

    private static let ecgLabels: [String: String] = [
        "sinusRhythm": "rythme sinusal",
        "atrialFibrillation": "fibrillation auriculaire",
        "inconclusiveLowHeartRate": "non concluant — fréquence basse",
        "inconclusiveHighHeartRate": "non concluant — fréquence élevée",
        "inconclusivePoorReading": "non concluant — signal faible",
        "inconclusiveOther": "non concluant",
        "unrecognized": "non reconnu",
        "notSet": "non renseigné"
    ]
}
