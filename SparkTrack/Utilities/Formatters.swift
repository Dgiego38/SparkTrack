import Foundation

enum HealthFormatter {
    static let frenchLocale = Locale(identifier: "fr_FR")

    private static let numberFormatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.locale = frenchLocale
        formatter.numberStyle = .decimal
        formatter.usesGroupingSeparator = true
        formatter.maximumFractionDigits = 2
        formatter.minimumFractionDigits = 0
        return formatter
    }()

    private static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = frenchLocale
        formatter.dateFormat = "HH:mm"
        return formatter
    }()

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = frenchLocale
        formatter.dateFormat = "d MMM yyyy"
        return formatter
    }()

    private static let shortDayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = frenchLocale
        formatter.dateFormat = "EEE"
        return formatter
    }()

    static func number(_ value: Double, decimals: Int = 0) -> String {
        numberFormatter.minimumFractionDigits = max(0, decimals)
        numberFormatter.maximumFractionDigits = max(0, decimals)
        return numberFormatter.string(from: NSNumber(value: value)) ?? String(format: "%.\(decimals)f", value)
    }

    static func compact(_ value: Double) -> String {
        if abs(value) >= 10_000 {
            return number(value / 1000, decimals: 1) + " k"
        }
        return number(value, decimals: 0)
    }

    static func value(_ value: Double, unit: String?, decimals: Int = 0) -> String {
        let formatted = number(value, decimals: decimals)
        guard let unit, !unit.isEmpty else { return formatted }
        switch unit {
        case "count", "score":
            return formatted
        case "%":
            return "\(formatted) %"
        default:
            return "\(formatted) \(unit)"
        }
    }

    static func signed(_ value: Double, unit: String? = nil, decimals: Int = 1) -> String {
        let prefix = value > 0 ? "+" : ""
        let formatted = prefix + number(value, decimals: decimals)
        guard let unit, !unit.isEmpty else { return formatted }
        return "\(formatted) \(unit)"
    }

    static func duration(minutes: Double) -> String {
        let total = max(0, Int(minutes.rounded()))
        let hours = total / 60
        let remaining = total % 60
        if hours == 0 { return "\(remaining) min" }
        if remaining == 0 { return "\(hours) h" }
        return "\(hours) h \(remaining) min"
    }

    static func shortDuration(minutes: Double) -> String {
        let total = max(0, Int(minutes.rounded()))
        let hours = total / 60
        let remaining = total % 60
        if hours == 0 { return "\(remaining) min" }
        return String(format: "%dh%02d", hours, remaining)
    }

    static func time(_ date: Date) -> String {
        timeFormatter.string(from: date)
    }

    static func date(_ date: Date) -> String {
        dateFormatter.string(from: date)
    }

    static func shortDay(_ date: Date) -> String {
        shortDayFormatter.string(from: date).capitalized
    }

    static func relativeDay(_ date: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(date) { return "Aujourd'hui" }
        if calendar.isDateInYesterday(date) { return "Hier" }
        return self.date(date)
    }

    static func percent(_ value: Double) -> String {
        "\(Int(value.rounded())) %"
    }

    static func distance(_ kilometers: Double) -> String {
        number(kilometers, decimals: kilometers < 10 ? 2 : 1) + " km"
    }
}
