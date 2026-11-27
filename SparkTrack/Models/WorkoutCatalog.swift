import Foundation

// MARK: - 84+ disciplines HKWorkoutActivityType

struct WorkoutActivity: Identifiable, Hashable {
    let id: String
    let name: String
    let rawValue: UInt
    let group: String

    var symbol: String {
        switch group {
        case "Course & cardio": return "figure.run"
        case "Force & studio": return "figure.strengthtraining.traditional"
        case "Sports collectifs": return "figure.soccer"
        case "Raquettes": return "figure.tennis"
        case "Plein air": return "figure.hiking"
        case "Neige & glace": return "figure.skiing.downhill"
        case "Eau": return "figure.pool.swim"
        case "Arts martiaux": return "figure.martial.arts"
        case "Multisport": return "figure.swim.bike.run"
        case "Mobilité & récupération": return "figure.flexibility"
        default: return "figure.run"
        }
    }
}

enum WorkoutCatalog {
    static let all: [WorkoutActivity] = [
        // Course & cardio
        WorkoutActivity(id: "running", name: "Course à pied", rawValue: 37, group: "Course & cardio"),
        WorkoutActivity(id: "walking", name: "Marche", rawValue: 52, group: "Course & cardio"),
        WorkoutActivity(id: "cycling", name: "Cyclisme", rawValue: 13, group: "Course & cardio"),
        WorkoutActivity(id: "handCycling", name: "Handbike", rawValue: 74, group: "Course & cardio"),
        WorkoutActivity(id: "swimming", name: "Natation", rawValue: 46, group: "Course & cardio"),
        WorkoutActivity(id: "elliptical", name: "Vélo elliptique", rawValue: 16, group: "Course & cardio"),
        WorkoutActivity(id: "stairClimbing", name: "Montée d’escaliers", rawValue: 44, group: "Course & cardio"),
        WorkoutActivity(id: "stairs", name: "Escaliers", rawValue: 68, group: "Course & cardio"),
        WorkoutActivity(id: "stepTraining", name: "Step", rawValue: 69, group: "Course & cardio"),
        WorkoutActivity(id: "jumpRope", name: "Corde à sauter", rawValue: 64, group: "Course & cardio"),
        WorkoutActivity(id: "hiit", name: "HIIT", rawValue: 63, group: "Course & cardio"),
        WorkoutActivity(id: "mixedCardio", name: "Cardio mixte", rawValue: 73, group: "Course & cardio"),
        WorkoutActivity(id: "crossTraining", name: "Cross-training", rawValue: 11, group: "Course & cardio"),
        WorkoutActivity(id: "fitnessGaming", name: "Fitness gaming", rawValue: 76, group: "Course & cardio"),

        // Force & studio
        WorkoutActivity(id: "traditionalStrength", name: "Musculation", rawValue: 50, group: "Force & studio"),
        WorkoutActivity(id: "functionalStrength", name: "Renforcement fonctionnel", rawValue: 20, group: "Force & studio"),
        WorkoutActivity(id: "coreTraining", name: "Gainage", rawValue: 59, group: "Force & studio"),
        WorkoutActivity(id: "yoga", name: "Yoga", rawValue: 57, group: "Force & studio"),
        WorkoutActivity(id: "pilates", name: "Pilates", rawValue: 66, group: "Force & studio"),
        WorkoutActivity(id: "barre", name: "Barre", rawValue: 58, group: "Force & studio"),
        WorkoutActivity(id: "dance", name: "Danse", rawValue: 14, group: "Force & studio"),
        WorkoutActivity(id: "cardioDance", name: "Cardio danse", rawValue: 77, group: "Force & studio"),
        WorkoutActivity(id: "socialDance", name: "Danse sociale", rawValue: 78, group: "Force & studio"),
        WorkoutActivity(id: "mindAndBody", name: "Mind & Body", rawValue: 29, group: "Force & studio"),
        WorkoutActivity(id: "gymnastics", name: "Gymnastique", rawValue: 22, group: "Force & studio"),

        // Sports collectifs
        WorkoutActivity(id: "soccer", name: "Football", rawValue: 41, group: "Sports collectifs"),
        WorkoutActivity(id: "basketball", name: "Basket-ball", rawValue: 6, group: "Sports collectifs"),
        WorkoutActivity(id: "volleyball", name: "Volley-ball", rawValue: 51, group: "Sports collectifs"),
        WorkoutActivity(id: "handball", name: "Handball", rawValue: 23, group: "Sports collectifs"),
        WorkoutActivity(id: "rugby", name: "Rugby", rawValue: 36, group: "Sports collectifs"),
        WorkoutActivity(id: "hockey", name: "Hockey", rawValue: 25, group: "Sports collectifs"),
        WorkoutActivity(id: "lacrosse", name: "Lacrosse", rawValue: 27, group: "Sports collectifs"),
        WorkoutActivity(id: "baseball", name: "Baseball", rawValue: 5, group: "Sports collectifs"),
        WorkoutActivity(id: "softball", name: "Softball", rawValue: 42, group: "Sports collectifs"),
        WorkoutActivity(id: "cricket", name: "Cricket", rawValue: 10, group: "Sports collectifs"),
        WorkoutActivity(id: "americanFootball", name: "Football américain", rawValue: 1, group: "Sports collectifs"),
        WorkoutActivity(id: "australianFootball", name: "Football australien", rawValue: 3, group: "Sports collectifs"),
        WorkoutActivity(id: "discSports", name: "Sports de disque", rawValue: 75, group: "Sports collectifs"),

        // Raquettes
        WorkoutActivity(id: "tennis", name: "Tennis", rawValue: 48, group: "Raquettes"),
        WorkoutActivity(id: "tableTennis", name: "Tennis de table", rawValue: 47, group: "Raquettes"),
        WorkoutActivity(id: "badminton", name: "Badminton", rawValue: 4, group: "Raquettes"),
        WorkoutActivity(id: "squash", name: "Squash", rawValue: 43, group: "Raquettes"),
        WorkoutActivity(id: "racquetball", name: "Racquetball", rawValue: 34, group: "Raquettes"),
        WorkoutActivity(id: "pickleball", name: "Pickleball", rawValue: 79, group: "Raquettes"),

        // Plein air
        WorkoutActivity(id: "hiking", name: "Randonnée", rawValue: 24, group: "Plein air"),
        WorkoutActivity(id: "climbing", name: "Escalade", rawValue: 9, group: "Plein air"),
        WorkoutActivity(id: "golf", name: "Golf", rawValue: 21, group: "Plein air"),
        WorkoutActivity(id: "fishing", name: "Pêche", rawValue: 19, group: "Plein air"),
        WorkoutActivity(id: "hunting", name: "Chasse", rawValue: 26, group: "Plein air"),
        WorkoutActivity(id: "equestrian", name: "Sports équestres", rawValue: 17, group: "Plein air"),
        WorkoutActivity(id: "archery", name: "Tir à l’arc", rawValue: 2, group: "Plein air"),
        WorkoutActivity(id: "trackAndField", name: "Athlétisme", rawValue: 49, group: "Plein air"),
        WorkoutActivity(id: "play", name: "Jeu actif", rawValue: 32, group: "Plein air"),

        // Neige & glace
        WorkoutActivity(id: "downhillSkiing", name: "Ski alpin", rawValue: 61, group: "Neige & glace"),
        WorkoutActivity(id: "crossCountrySkiing", name: "Ski de fond", rawValue: 60, group: "Neige & glace"),
        WorkoutActivity(id: "snowboarding", name: "Snowboard", rawValue: 67, group: "Neige & glace"),
        WorkoutActivity(id: "snowSports", name: "Sports de neige", rawValue: 40, group: "Neige & glace"),
        WorkoutActivity(id: "skating", name: "Sports de glisse", rawValue: 39, group: "Neige & glace"),
        WorkoutActivity(id: "curling", name: "Curling", rawValue: 12, group: "Neige & glace"),

        // Eau
        WorkoutActivity(id: "waterFitness", name: "Aquagym", rawValue: 53, group: "Eau"),
        WorkoutActivity(id: "waterPolo", name: "Water-polo", rawValue: 54, group: "Eau"),
        WorkoutActivity(id: "waterSports", name: "Sports aquatiques", rawValue: 55, group: "Eau"),
        WorkoutActivity(id: "rowing", name: "Aviron", rawValue: 35, group: "Eau"),
        WorkoutActivity(id: "paddleSports", name: "Sports de pagaie", rawValue: 31, group: "Eau"),
        WorkoutActivity(id: "sailing", name: "Voile", rawValue: 38, group: "Eau"),
        WorkoutActivity(id: "surfing", name: "Surf", rawValue: 45, group: "Eau"),
        WorkoutActivity(id: "underwaterDiving", name: "Plongée sous-marine", rawValue: 84, group: "Eau"),

        // Arts martiaux
        WorkoutActivity(id: "boxing", name: "Boxe", rawValue: 8, group: "Arts martiaux"),
        WorkoutActivity(id: "kickboxing", name: "Kickboxing", rawValue: 65, group: "Arts martiaux"),
        WorkoutActivity(id: "martialArts", name: "Arts martiaux", rawValue: 28, group: "Arts martiaux"),
        WorkoutActivity(id: "taiChi", name: "Tai-chi", rawValue: 72, group: "Arts martiaux"),
        WorkoutActivity(id: "wrestling", name: "Lutte", rawValue: 56, group: "Arts martiaux"),
        WorkoutActivity(id: "fencing", name: "Escrime", rawValue: 18, group: "Arts martiaux"),
        WorkoutActivity(id: "bowling", name: "Bowling", rawValue: 7, group: "Arts martiaux"),

        // Multisport
        WorkoutActivity(id: "swimBikeRun", name: "Swim, Bike, Run", rawValue: 82, group: "Multisport"),
        WorkoutActivity(id: "transition", name: "Transition", rawValue: 83, group: "Multisport"),
        WorkoutActivity(id: "mixedMetabolic", name: "Cardio métabolique mixte", rawValue: 30, group: "Multisport"),

        // Mobilité & récupération
        WorkoutActivity(id: "flexibility", name: "Flexibilité", rawValue: 62, group: "Mobilité & récupération"),
        WorkoutActivity(id: "cooldown", name: "Récupération", rawValue: 80, group: "Mobilité & récupération"),
        WorkoutActivity(id: "preparation", name: "Préparation", rawValue: 33, group: "Mobilité & récupération"),
        WorkoutActivity(id: "wheelchairWalk", name: "Fauteuil roulant — marche", rawValue: 70, group: "Mobilité & récupération"),
        WorkoutActivity(id: "wheelchairRun", name: "Fauteuil roulant — course", rawValue: 71, group: "Mobilité & récupération"),

        // Autres
        WorkoutActivity(id: "other", name: "Autre activité", rawValue: 3000, group: "Autres")
    ]

    static var groups: [String] {
        var seen: [String] = []
        for activity in all where !seen.contains(activity.group) {
            seen.append(activity.group)
        }
        return seen
    }

    static func search(_ query: String, group: String? = nil) -> [WorkoutActivity] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return all.filter { activity in
            let matchesGroup = group == nil || group == "Tous" || activity.group == group
            let matchesQuery = trimmed.isEmpty || activity.name.localizedCaseInsensitiveContains(trimmed)
            return matchesGroup && matchesQuery
        }
    }

    static var defaultActivity: WorkoutActivity {
        all.first { $0.id == "running" } ?? WorkoutActivity(id: "other", name: "Autre activité", rawValue: 3000, group: "Autres")
    }

    static func name(forRawValue rawValue: UInt) -> String {
        all.first { $0.rawValue == rawValue }?.name ?? "Activité (\(rawValue))"
    }
}
