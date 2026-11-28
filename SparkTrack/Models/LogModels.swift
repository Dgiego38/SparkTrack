import Foundation

// MARK: - Lecture d'une métrique

enum ReadingSource: String, Codable {
    case healthKit
    case manual
    case unavailable

    var label: String {
        switch self {
        case .healthKit: return "Apple Santé"
        case .manual: return "Saisie locale"
        case .unavailable: return "Aucune donnée"
        }
    }

    var icon: String {
        switch self {
        case .healthKit: return "heart.fill"
        case .manual: return "square.and.pencil"
        case .unavailable: return "minus.circle"
        }
    }

    var accent: AccentToken {
        switch self {
        case .healthKit: return .rose
        case .manual: return .sky
        case .unavailable: return .amber
        }
    }
}

struct MetricReading: Equatable {
    var value: Double? = nil
    var text: String? = nil
    var date: Date? = nil
    var source: ReadingSource
    var note: String? = nil

    var hasValue: Bool {
        value != nil || !(text?.isEmpty ?? true)
    }

    static func unavailable(_ note: String? = nil) -> MetricReading {
        MetricReading(value: nil, text: nil, date: nil, source: .unavailable, note: note)
    }
}

struct MetricPoint: Identifiable, Codable, Equatable {
    var date: Date
    var value: Double

    var id: Date { date }
}

// MARK: - Saisies manuelles persistées

struct ManualReading: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var metricID: String
    var value: Double?
    var text: String?
    var date: Date = Date()
    var source: String = "Saisie locale"
}

// MARK: - Journal activité

struct WorkoutEntry: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var activityName: String
    var activityRawValue: UInt
    var symbol: String
    var start: Date = Date()
    var durationMinutes: Double
    var activeEnergy: Double
    var distanceKilometers: Double?
    var note: String?

    var end: Date {
        start.addingTimeInterval(durationMinutes * 60)
    }
}

// MARK: - Journal symptômes

struct SymptomEntry: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var metricID: String
    var name: String
    var severity: Int
    var date: Date = Date()

    var severityLabel: String {
        switch severity {
        case 1: return "Très légère"
        case 2: return "Légère"
        case 3: return "Modérée"
        case 4: return "Importante"
        default: return "Sévère"
        }
    }
}

// MARK: - Journal hygiène / traitements

enum HygieneKind: String, Codable, CaseIterable {
    case handwashing
    case toothbrushing
    case medication
    case vitamins
    case insulin
    case alcohol

    var label: String {
        switch self {
        case .handwashing: return "Lavage des mains"
        case .toothbrushing: return "Brossage des dents"
        case .medication: return "Médicaments"
        case .vitamins: return "Vitamines & compléments"
        case .insulin: return "Insuline"
        case .alcohol: return "Alcool"
        }
    }

    var icon: String {
        switch self {
        case .handwashing: return "hands.sparkles.fill"
        case .toothbrushing: return "mouth.fill"
        case .medication: return "pills.fill"
        case .vitamins: return "leaf.fill"
        case .insulin: return "syringe.fill"
        case .alcohol: return "wineglass.fill"
        }
    }

    var accent: AccentToken {
        switch self {
        case .handwashing: return .cyan
        case .toothbrushing: return .mint
        case .medication: return .indigo
        case .vitamins: return .amber
        case .insulin: return .rose
        case .alcohol: return .purple
        }
    }
}

struct HygieneEntry: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var kind: HygieneKind
    var name: String
    var detail: String?
    var date: Date = Date()
}

// MARK: - Tableau de bord

struct SleepPhase: Identifiable, Codable, Equatable {
    var id: String
    var name: String
    var minutes: Double
    var accent: AccentToken
}

/// Aucune valeur par défaut : tout est optionnel tant qu’Apple Santé
/// ou une saisie locale n’a pas fourni de donnée réelle.
struct DashboardSnapshot: Codable, Equatable {
    var recoveryScore: Int? = nil
    var sleepScore: Int? = nil
    var strainScore: Int? = nil

    var hrv: Double? = nil
    var restingHeartRate: Double? = nil
    var wristTemperatureDelta: Double? = nil
    var oxygenSaturation: Double? = nil
    var respiratoryRate: Double? = nil

    var sleepMinutes: Double? = nil
    var sleepPhases: [SleepPhase] = []
    var hrvHistory: [Double] = []

    var steps: Double? = nil
    var activeEnergy: Double? = nil
    var exerciseMinutes: Double? = nil
    var standHours: Double? = nil
    var distanceKilometers: Double? = nil
    var flightsClimbed: Double? = nil
    var daylightMinutes: Double? = nil

    var hasAnyData: Bool {
        recoveryScore != nil || sleepScore != nil || strainScore != nil
            || hrv != nil || restingHeartRate != nil || sleepMinutes != nil
            || steps != nil || activeEnergy != nil || exerciseMinutes != nil
    }

    var hasSleepData: Bool {
        (sleepMinutes ?? 0) > 0 || sleepPhases.contains { $0.minutes > 0 }
    }
}

// MARK: - Toast

struct ToastMessage: Identifiable, Equatable {
    var id: UUID = UUID()
    var title: String
    var subtitle: String?
    var icon: String = "heart.fill"
    var accent: AccentToken = .mint
}

// MARK: - Snapshot persistant

struct AppSnapshot: Codable {
    var version: Int = 3
    var profile: UserProfile
    var nutrition: NutritionState
    var workouts: [WorkoutEntry]
    var symptoms: [SymptomEntry]
    var hygiene: [HygieneEntry]
    var manualReadings: [String: [ManualReading]]
    var dashboard: DashboardSnapshot
    var appearance: AppearanceMode
    var healthAuthRequested: Bool
    var hasCompletedOnboarding: Bool
    var scannedProducts: [BarcodeProduct]
}
