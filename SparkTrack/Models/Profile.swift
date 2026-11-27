import SwiftUI

// MARK: - Profil générique (aucune donnée personnelle codée en dur)

struct UserProfile: Codable, Equatable {
    var fullName: String = "[Prénom Nom]"
    var birthDate: String = "[JJ/MM/AAAA]"
    var weight: String = "[XX kg]"
    var height: String = "[XXX cm]"
    var bloodGroup: String = "[Groupe sanguin]"
    var skinType: String = "[Type X]"
    var imc: String = "[XX.X]"
    var location: String = "[Ville / Pays]"

    var firstName: String {
        if fullName.hasPrefix("[") { return "[Prénom]" }
        return fullName.split(separator: " ").first.map(String.init) ?? fullName
    }

    var initials: String {
        if fullName.hasPrefix("[") { return "[PN]" }
        let letters = fullName
            .split(separator: " ")
            .compactMap { $0.first }
            .prefix(2)
            .map(String.init)
            .joined()
            .uppercased()
        return letters.isEmpty ? "[PN]" : letters
    }

    static let demo = UserProfile()
}

// MARK: - Apparence

enum AppearanceMode: String, Codable, CaseIterable, Identifiable {
    case system
    case light
    case dark

    var id: String { rawValue }

    var label: String {
        switch self {
        case .system: return "Système"
        case .light: return "Clair"
        case .dark: return "Sombre"
        }
    }

    var icon: String {
        switch self {
        case .system: return "circle.lefthalf.filled"
        case .light: return "sun.max.fill"
        case .dark: return "moon.stars.fill"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

// MARK: - Navigation

enum AppTab: String, CaseIterable, Identifiable {
    case home
    case explore
    case nutrition
    case health

    var id: String { rawValue }

    var label: String {
        switch self {
        case .home: return "Accueil"
        case .explore: return "Explorer"
        case .nutrition: return "Nutrition"
        case .health: return "Santé"
        }
    }

    var icon: String {
        switch self {
        case .home: return "sparkles"
        case .explore: return "safari.fill"
        case .nutrition: return "fork.knife"
        case .health: return "heart.fill"
        }
    }
}

enum QuickAddTab: String, CaseIterable, Identifiable {
    case scan
    case search
    case manual
    case sport
    case symptom
    case hygiene

    var id: String { rawValue }

    var label: String {
        switch self {
        case .scan: return "Scanner"
        case .search: return "Recherche"
        case .manual: return "Manuel"
        case .sport: return "Sport"
        case .symptom: return "Symptôme"
        case .hygiene: return "Hygiène"
        }
    }

    var longLabel: String {
        switch self {
        case .scan: return "Scanner QR / Code"
        case .search: return "Recherche"
        case .manual: return "Manuel"
        case .sport: return "Sport"
        case .symptom: return "Symptôme"
        case .hygiene: return "Hygiène"
        }
    }

    var icon: String {
        switch self {
        case .scan: return "barcode.viewfinder"
        case .search: return "magnifyingglass"
        case .manual: return "square.and.pencil"
        case .sport: return "figure.run"
        case .symptom: return "cross.case.fill"
        case .hygiene: return "hands.sparkles.fill"
        }
    }
}

enum MealMoment: String, Codable, CaseIterable, Identifiable {
    case breakfast = "Petit-déjeuner"
    case lunch = "Déjeuner"
    case dinner = "Dîner"
    case snack = "Collation / Boisson"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .breakfast: return "sunrise.fill"
        case .lunch: return "sun.max.fill"
        case .dinner: return "moon.stars.fill"
        case .snack: return "apple.logo"
        }
    }

    var shortLabel: String {
        switch self {
        case .breakfast: return "Petit-déj."
        case .lunch: return "Déjeuner"
        case .dinner: return "Dîner"
        case .snack: return "Collation"
        }
    }
}

// MARK: - Accents

enum AccentToken: String, Codable, CaseIterable {
    case mint
    case sky
    case indigo
    case rose
    case amber
    case purple
    case teal
    case orange
    case pink
    case green
    case blue
    case cyan

    var color: Color {
        switch self {
        case .mint: return Color(hex: "#34d399")
        case .sky: return Color(hex: "#38bdf8")
        case .indigo: return Color(hex: "#6366f1")
        case .rose: return Color(hex: "#fb7185")
        case .amber: return Color(hex: "#fbbf24")
        case .purple: return Color(hex: "#c084fc")
        case .teal: return Color(hex: "#2dd4bf")
        case .orange: return Color(hex: "#fb923c")
        case .pink: return Color(hex: "#ec4899")
        case .green: return Color(hex: "#4ade80")
        case .blue: return Color(hex: "#60a5fa")
        case .cyan: return Color(hex: "#22d3ee")
        }
    }

    var gradient: [Color] {
        switch self {
        case .mint: return [Color(hex: "#34d399"), Color(hex: "#06b6d4")]
        case .sky: return [Color(hex: "#38bdf8"), Color(hex: "#6366f1")]
        case .indigo: return [Color(hex: "#6366f1"), Color(hex: "#c084fc")]
        case .rose: return [Color(hex: "#fb7185"), Color(hex: "#f43f5e")]
        case .amber: return [Color(hex: "#fbbf24"), Color(hex: "#fb923c")]
        case .purple: return [Color(hex: "#c084fc"), Color(hex: "#818cf8")]
        case .teal: return [Color(hex: "#2dd4bf"), Color(hex: "#0ea5e9")]
        case .orange: return [Color(hex: "#fb923c"), Color(hex: "#f43f5e")]
        case .pink: return [Color(hex: "#ec4899"), Color(hex: "#8b5cf6")]
        case .green: return [Color(hex: "#4ade80"), Color(hex: "#16a34a")]
        case .blue: return [Color(hex: "#60a5fa"), Color(hex: "#2563eb")]
        case .cyan: return [Color(hex: "#22d3ee"), Color(hex: "#0ea5e9")]
        }
    }
}

// MARK: - Helpers couleur

extension Color {
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var value: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&value)
        let r, g, b, a: Double
        switch cleaned.count {
        case 8:
            r = Double((value & 0xFF00_0000) >> 24) / 255
            g = Double((value & 0x00FF_0000) >> 16) / 255
            b = Double((value & 0x0000_FF00) >> 8) / 255
            a = Double(value & 0x0000_00FF) / 255
        case 6:
            r = Double((value & 0xFF0000) >> 16) / 255
            g = Double((value & 0x00FF00) >> 8) / 255
            b = Double(value & 0x0000FF) / 255
            a = 1
        default:
            r = 1; g = 1; b = 1; a = 1
        }
        self.init(.sRGB, red: r, green: g, blue: b, opacity: a)
    }
}
