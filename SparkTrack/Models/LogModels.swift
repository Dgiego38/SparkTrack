import Foundation

// MARK: - Lecture d'une métrique

enum ReadingSource: String, Codable {
    case healthKit
    case manual
    case demo
    case unavailable

    var label: String {
        switch self {
        case .healthKit: return "Apple Santé"
        case .manual: return "Saisie locale"
        case .demo: return "Aperçu"
        case .unavailable: return "Non disponible"
        }
    }

    var icon: String {
        switch self {
        case .healthKit: return "heart.fill"
        case .manual: return "square.and.pencil"
        case .demo: return "sparkles"
        case .unavailable: return "exclamationmark.triangle.fill"
        }
    }

    var accent: AccentToken {
        switch self {
        case .healthKit: return .rose
        case .manual: return .sky
        case .demo: return .indigo
        case .unavailable: return .amber
        }
    }
}

struct MetricReading: Equatable {
    var value: Double?
    var text: String?
    var date: Date?
    var source: ReadingSource
    var note: String?

    var hasValue: Bool {
        value != nil || !(text?.isEmpty ?? true)
    }

    static func unavailable(_ note: String? = nil) -> MetricReading {
        MetricReading(value: nil, text: nil, date: nil, source: .unavailable, note: note)
    }

    static func demo(value: Double? = nil, text: String? = nil, note: String? = nil) -> MetricReading {
        MetricReading(value: value, text: text, date: Date(), source: .demo, note: note)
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

struct DashboardSnapshot: Codable, Equatable {
    var recoveryScore: Int = 88
    var sleepScore: Int = 91
    var strainScore: Int = 64
    var strainTarget: Int = 75

    var hrv: Double = 76
    var restingHeartRate: Double = 50
    var wristTemperatureDelta: Double = 0.1
    var oxygenSaturation: Double = 99
    var respiratoryRate: Double = 14.2

    var sleepMinutes: Double = 474
    var sleepPhases: [SleepPhase] = DashboardSnapshot.defaultSleepPhases
    var hrvHistory: [Double] = [61, 66, 70, 68, 74, 73, 76]

    var steps: Double = 8420
    var activeEnergy: Double = 520
    var exerciseMinutes: Double = 38
    var standHours: Double = 9
    var distanceKilometers: Double = 6.2
    var flightsClimbed: Double = 7
    var daylightMinutes: Double = 46

    static let defaultSleepPhases: [SleepPhase] = [
        SleepPhase(id: "awake", name: "Éveillé", minutes: 24, accent: .amber),
        SleepPhase(id: "rem", name: "Paradoxal", minutes: 96, accent: .purple),
        SleepPhase(id: "light", name: "Léger", minutes: 246, accent: .sky),
        SleepPhase(id: "deep", name: "Profond", minutes: 108, accent: .indigo)
    ]

    static let demo = DashboardSnapshot()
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
    var version: Int = 1
    var profile: UserProfile
    var nutrition: NutritionState
    var workouts: [WorkoutEntry]
    var symptoms: [SymptomEntry]
    var hygiene: [HygieneEntry]
    var manualReadings: [String: [ManualReading]]
    var dashboard: DashboardSnapshot
    var appearance: AppearanceMode
    var isDemoMode: Bool
    var healthAuthRequested: Bool
}
