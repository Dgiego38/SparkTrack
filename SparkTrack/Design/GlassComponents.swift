import SwiftUI

// MARK: - Avatar

struct AvatarView: View {
    var initials: String
    var size: CGFloat = 40
    var accent: AccentToken = .indigo

    var body: some View {
        ZStack {
            Circle()
                .fill(
                    LinearGradient(
                        colors: accent.gradient,
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            Circle()
                .stroke(Color.white.opacity(0.45), lineWidth: 1)
                .padding(1)
            Text(initials)
                .font(.system(size: size * 0.34, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .minimumScaleFactor(0.5)
                .lineLimit(1)
        }
        .frame(width: size, height: size)
        .shadow(color: accent.color.opacity(0.4), radius: 8, x: 0, y: 4)
    }
}

// MARK: - Pastille d'icône

struct IconBubble: View {
    var icon: String
    var accent: AccentToken
    var size: CGFloat = 38

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.32, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            accent.color.opacity(0.28),
                            accent.color.opacity(0.10)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            RoundedRectangle(cornerRadius: size * 0.32, style: .continuous)
                .stroke(accent.color.opacity(0.28), lineWidth: 1)
            Image(systemName: icon)
                .font(.system(size: size * 0.42, weight: .semibold))
                .foregroundStyle(accent.color)
        }
        .frame(width: size, height: size)
    }
}

// MARK: - Formatage d'une lecture

enum ReadingFormatter {
    static func valueText(for metric: MetricDefinition, reading: MetricReading) -> String {
        if let text = reading.text, !text.isEmpty {
            return text
        }
        guard let value = reading.value else { return "—" }
        if metric.id.hasPrefix("sleep") || metric.id == "mindfulMinutes" {
            return HealthFormatter.duration(minutes: value)
        }
        if metric.unit == "%" {
            return HealthFormatter.percent(value)
        }
        let decimals: Int
        switch metric.unit {
        case "kg", "cm", "km/h", "km", "m", "°C", "mg/dL", "L", "L/min", "mL/kg/min", "kcal/h/kg", "µS":
            decimals = 1
        case "bpm", "ms", "W", "mmHg", "g", "mg", "µg", "pas", "count", "étages", "score", "verres", "index", "UI", "dB", "rpm":
            decimals = 0
        default:
            decimals = 1
        }
        return HealthFormatter.value(value, unit: metric.unit, decimals: decimals)
    }

    static func unitText(for metric: MetricDefinition, reading: MetricReading) -> String? {
        guard reading.text == nil, reading.value != nil, let unit = metric.unit, !unit.isEmpty else { return nil }
        switch unit {
        case "count", "score", "index":
            return nil
        default:
            return unit
        }
    }

    static func shortValue(for metric: MetricDefinition, reading: MetricReading) -> String {
        if let text = reading.text, !text.isEmpty {
            return text
        }
        guard let value = reading.value else { return "—" }
        if metric.id.hasPrefix("sleep") || metric.id == "mindfulMinutes" {
            return HealthFormatter.shortDuration(minutes: value)
        }
        if metric.unit == "%" {
            return HealthFormatter.percent(value)
        }
        let decimals = value >= 100 ? 0 : 1
        return HealthFormatter.number(value, decimals: decimals)
    }
}

// MARK: - Ligne de métrique

struct MetricRow: View {
    let metric: MetricDefinition
    let reading: MetricReading
    var accent: AccentToken = .indigo
    var showChevron: Bool = true

    var body: some View {
        HStack(spacing: 12) {
            IconBubble(icon: metric.symbol, accent: accent, size: 36)

            VStack(alignment: .leading, spacing: 2) {
                Text(metric.name)
                    .font(AppTheme.headline(14))
                    .foregroundStyle(AppTheme.textPrimary)
                    .lineLimit(1)
                HStack(spacing: 5) {
                    if reading.source == .unavailable {
                        Text("Non disponible")
                            .font(AppTheme.caption(11))
                            .foregroundStyle(AppTheme.textTertiary)
                    } else {
                        SourceBadge(reading: reading)
                        if let date = reading.date {
                            Text(HealthFormatter.relativeDay(date) + " • " + HealthFormatter.time(date))
                                .font(AppTheme.caption(10))
                                .foregroundStyle(AppTheme.textTertiary)
                                .lineLimit(1)
                        }
                    }
                }
            }

            Spacer(minLength: 6)

            VStack(alignment: .trailing, spacing: 0) {
                Text(ReadingFormatter.shortValue(for: metric, reading: reading))
                    .font(AppTheme.number(16))
                    .foregroundStyle(reading.source == .unavailable ? AppTheme.textTertiary : AppTheme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                if let unit = ReadingFormatter.unitText(for: metric, reading: reading) {
                    Text(unit)
                        .font(AppTheme.caption(10))
                        .foregroundStyle(AppTheme.textTertiary)
                }
            }

            if showChevron {
                Image(systemName: "chevron.right")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(AppTheme.textTertiary.opacity(0.7))
            }
        }
        .contentShape(Rectangle())
    }
}

// MARK: - Tuile statistique

struct StatTile: View {
    var title: String
    var value: String
    var unit: String? = nil
    var icon: String
    var accent: AccentToken
    var caption: String? = nil
    var progress: Double? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                IconBubble(icon: icon, accent: accent, size: 30)
                Spacer(minLength: 0)
                if let progress {
                    Text(HealthFormatter.percent(progress * 100))
                        .font(AppTheme.caption(10))
                        .foregroundStyle(accent.color)
                }
            }

            VStack(alignment: .leading, spacing: 1) {
                HStack(alignment: .firstTextBaseline, spacing: 3) {
                    Text(value)
                        .font(AppTheme.number(22))
                        .foregroundStyle(AppTheme.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                    if let unit {
                        Text(unit)
                            .font(AppTheme.caption(11))
                            .foregroundStyle(AppTheme.textTertiary)
                    }
                }
                Text(title)
                    .font(AppTheme.caption(11))
                    .foregroundStyle(AppTheme.textSecondary)
                    .lineLimit(1)
            }

            if let progress {
                LinearGauge(progress: min(max(progress, 0), 1), accent: accent, height: 5)
            } else if let caption {
                Text(caption)
                    .font(AppTheme.caption(10))
                    .foregroundStyle(AppTheme.textTertiary)
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard(radius: 20, padding: 14)
    }
}

// MARK: - Carte de catégorie

struct CategoryCard: View {
    let category: HealthCategory
    let preview: [(MetricDefinition, MetricReading)]

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 12) {
                IconBubble(icon: category.icon, accent: category.accent, size: 42)
                VStack(alignment: .leading, spacing: 3) {
                    Text(category.title)
                        .font(AppTheme.title(17))
                        .foregroundStyle(AppTheme.textPrimary)
                        .lineLimit(2)
                    Text(category.badge)
                        .font(AppTheme.caption(11))
                        .foregroundStyle(AppTheme.textTertiary)
                }
                Spacer(minLength: 0)
                Image(systemName: "arrow.up.right")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(category.accent.color)
                    .padding(7)
                    .background(Circle().fill(category.accent.color.opacity(0.14)))
            }

            VStack(spacing: 8) {
                ForEach(Array(preview.prefix(2).enumerated()), id: \.offset) { _, item in
                    HStack(spacing: 8) {
                        Circle()
                            .fill(category.accent.color.opacity(0.7))
                            .frame(width: 5, height: 5)
                        Text(item.0.name)
                            .font(AppTheme.body(12))
                            .foregroundStyle(AppTheme.textSecondary)
                            .lineLimit(1)
                        Spacer(minLength: 4)
                        Text(ReadingFormatter.shortValue(for: item.0, reading: item.1))
                            .font(AppTheme.number(12))
                            .foregroundStyle(AppTheme.textPrimary)
                        if let unit = ReadingFormatter.unitText(for: item.0, reading: item.1) {
                            Text(unit)
                                .font(AppTheme.caption(9))
                                .foregroundStyle(AppTheme.textTertiary)
                        }
                    }
                }
            }
            .padding(10)
            .background {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(AppTheme.surfaceSubtle)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard(tint: category.accent.color)
    }
}

// MARK: - Pastille

struct TagPill: View {
    var text: String
    var icon: String? = nil
    var accent: AccentToken = .indigo
    var selected: Bool = false

    var body: some View {
        HStack(spacing: 5) {
            if let icon {
                Image(systemName: icon)
                    .font(.system(size: 10, weight: .semibold))
            }
            Text(text)
                .font(AppTheme.caption(12))
                .lineLimit(1)
        }
        .foregroundStyle(selected ? Color.white : AppTheme.textSecondary)
        .padding(.horizontal, 11)
        .padding(.vertical, 7)
        .background {
            Capsule(style: .continuous)
                .fill(
                    selected
                        ? AnyShapeStyle(LinearGradient(colors: accent.gradient, startPoint: .leading, endPoint: .trailing))
                        : AnyShapeStyle(AppTheme.surfaceStrong)
                )
                .overlay {
                    Capsule(style: .continuous)
                        .strokeBorder(selected ? Color.white.opacity(0.3) : AppTheme.borderSubtle, lineWidth: 1)
                }
        }
    }
}

// MARK: - État vide

struct EmptyStateView: View {
    var icon: String
    var title: String
    var message: String
    var accent: AccentToken = .indigo
    var actionLabel: String? = nil
    var action: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: 12) {
            IconBubble(icon: icon, accent: accent, size: 52)
            Text(title)
                .font(AppTheme.title(17))
                .foregroundStyle(AppTheme.textPrimary)
                .multilineTextAlignment(.center)
            Text(message)
                .font(AppTheme.body(13))
                .foregroundStyle(AppTheme.textSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            if let actionLabel, let action {
                Button(actionLabel, action: action)
                    .buttonStyle(GlassButtonStyle(filled: true))
                    .padding(.top, 2)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
        .glassCard()
    }
}

// MARK: - Bannière HealthKit

struct HealthBanner: View {
    var title: String
    var message: String
    var accent: AccentToken = .amber
    var actionLabel: String? = nil
    var action: (() -> Void)? = nil

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            IconBubble(icon: "heart.text.square.fill", accent: accent, size: 36)
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(AppTheme.headline(13))
                    .foregroundStyle(AppTheme.textPrimary)
                Text(message)
                    .font(AppTheme.caption(11))
                    .foregroundStyle(AppTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                if let actionLabel, let action {
                    Button(actionLabel, action: action)
                        .buttonStyle(GlassButtonStyle(filled: true))
                        .padding(.top, 4)
                }
            }
            Spacer(minLength: 0)
        }
        .glassCard(radius: 20, padding: 14, tint: accent.color)
    }
}

// MARK: - Toast

struct ToastView: View {
    let message: ToastMessage

    var body: some View {
        HStack(spacing: 11) {
            IconBubble(icon: message.icon, accent: message.accent, size: 34)
            VStack(alignment: .leading, spacing: 1) {
                Text(message.title)
                    .font(AppTheme.headline(13))
                    .foregroundStyle(AppTheme.textPrimary)
                    .lineLimit(1)
                if let subtitle = message.subtitle {
                    Text(subtitle)
                        .font(AppTheme.caption(11))
                        .foregroundStyle(AppTheme.textSecondary)
                        .lineLimit(2)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(11)
        .background {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay {
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(AppTheme.surfaceStrong)
                }
                .overlay {
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .strokeBorder(message.accent.color.opacity(0.35), lineWidth: 1)
                }
                .shadow(color: Color.black.opacity(0.28), radius: 20, x: 0, y: 12)
        }
        .padding(.horizontal, 16)
    }
}

// MARK: - Barre de progression macro

struct MacroBar: View {
    var name: String
    var value: Double
    var goal: Double
    var unit: String
    var accent: AccentToken

    private var progress: Double {
        goal > 0 ? min(max(value / goal, 0), 1) : 0
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack {
                Text(name)
                    .font(AppTheme.caption(11))
                    .foregroundStyle(AppTheme.textSecondary)
                Spacer()
                Text("\(HealthFormatter.number(value, decimals: 0)) / \(HealthFormatter.number(goal, decimals: 0)) \(unit)")
                    .font(AppTheme.caption(10))
                    .foregroundStyle(AppTheme.textTertiary)
            }
            LinearGauge(progress: progress, accent: accent, height: 6)
        }
    }
}

// MARK: - Ligne de repas

struct MealRow: View {
    let entry: NutritionEntry

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .fill(AppTheme.surfaceSubtle)
                Text(entry.icon.isEmpty ? "🍽️" : entry.icon)
                    .font(.system(size: 20))
            }
            .frame(width: 42, height: 42)

            VStack(alignment: .leading, spacing: 2) {
                Text(entry.name)
                    .font(AppTheme.headline(13))
                    .foregroundStyle(AppTheme.textPrimary)
                    .lineLimit(2)
                HStack(spacing: 5) {
                    Text(entry.moment)
                        .font(AppTheme.caption(10))
                        .foregroundStyle(AppTheme.textTertiary)
                    Text("•")
                        .foregroundStyle(AppTheme.textTertiary)
                    Text(entry.timeLabel)
                        .font(AppTheme.caption(10))
                        .foregroundStyle(AppTheme.textTertiary)
                    Text("•")
                        .foregroundStyle(AppTheme.textTertiary)
                    Text(entry.source)
                        .font(AppTheme.caption(10))
                        .foregroundStyle(AppTheme.textTertiary)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 4)

            VStack(alignment: .trailing, spacing: 1) {
                Text(HealthFormatter.number(entry.calories))
                    .font(AppTheme.number(15))
                    .foregroundStyle(AppTheme.textPrimary)
                Text("kcal")
                    .font(AppTheme.caption(9))
                    .foregroundStyle(AppTheme.textTertiary)
            }
        }
    }
}
