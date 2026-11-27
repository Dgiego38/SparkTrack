import SwiftUI
import UIKit

// MARK: - Palette Liquid Glass

enum AppTheme {

    // MARK: Couleurs adaptatives

    static let background = Color.adaptive(
        light: Color(hex: "#eef2fa"),
        dark: Color(hex: "#070b14")
    )

    static let backgroundSecondary = Color.adaptive(
        light: Color(hex: "#e4eaf6"),
        dark: Color(hex: "#0b1120")
    )

    static let surface = Color.adaptive(
        light: Color.white.opacity(0.72),
        dark: Color.white.opacity(0.06)
    )

    static let surfaceStrong = Color.adaptive(
        light: Color.white.opacity(0.9),
        dark: Color.white.opacity(0.09)
    )

    static let surfaceSubtle = Color.adaptive(
        light: Color.black.opacity(0.035),
        dark: Color.white.opacity(0.035)
    )

    static let border = Color.adaptive(
        light: Color.white.opacity(0.9),
        dark: Color.white.opacity(0.14)
    )

    static let borderSubtle = Color.adaptive(
        light: Color.black.opacity(0.06),
        dark: Color.white.opacity(0.08)
    )

    static let textPrimary = Color.adaptive(
        light: Color(hex: "#0d1526"),
        dark: Color(hex: "#f5f8ff")
    )

    static let textSecondary = Color.adaptive(
        light: Color(hex: "#4a5568"),
        dark: Color(hex: "#a6b3c9")
    )

    static let textTertiary = Color.adaptive(
        light: Color(hex: "#7b879b"),
        dark: Color(hex: "#6c7a90")
    )

    static let accentStart = Color(hex: "#38bdf8")
    static let accentMid = Color(hex: "#6366f1")
    static let accentEnd = Color(hex: "#ec4899")

    static let danger = Color(hex: "#fb7185")
    static let success = Color(hex: "#34d399")
    static let warning = Color(hex: "#fbbf24")

    static var brandGradient: LinearGradient {
        LinearGradient(
            colors: [accentStart, accentMid, accentEnd],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    static var brandGradientHorizontal: LinearGradient {
        LinearGradient(
            colors: [accentStart, accentMid, accentEnd],
            startPoint: .leading,
            endPoint: .trailing
        )
    }

    static var glassHighlight: LinearGradient {
        LinearGradient(
            colors: [
                Color.white.opacity(0.35),
                Color.white.opacity(0.08),
                Color.white.opacity(0.02)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    // MARK: Rayons & ombres

    static let cardRadius: CGFloat = 24
    static let smallRadius: CGFloat = 16
    static let pillRadius: CGFloat = 999

    static func cardShadow(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color.black.opacity(0.55) : Color(hex: "#64748b").opacity(0.22)
    }

    // MARK: Typographie

    static func display(_ size: CGFloat = 34) -> Font {
        .system(size: size, weight: .bold, design: .rounded)
    }

    static func title(_ size: CGFloat = 22) -> Font {
        .system(size: size, weight: .semibold, design: .rounded)
    }

    static func headline(_ size: CGFloat = 17) -> Font {
        .system(size: size, weight: .semibold, design: .default)
    }

    static func body(_ size: CGFloat = 15) -> Font {
        .system(size: size, weight: .regular, design: .default)
    }

    static func caption(_ size: CGFloat = 12) -> Font {
        .system(size: size, weight: .medium, design: .default)
    }

    static func number(_ size: CGFloat = 32) -> Font {
        .system(size: size, weight: .bold, design: .rounded)
    }

    static func mono(_ size: CGFloat = 13) -> Font {
        .system(size: size, weight: .medium, design: .monospaced)
    }
}

// MARK: - Couleur adaptative

extension Color {
    static func adaptive(light: Color, dark: Color) -> Color {
        Color(uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark ? UIColor(dark) : UIColor(light)
        })
    }
}

// MARK: - Fond Liquid Glass avec orbes

struct LiquidBackground: View {
    @Environment(\.colorScheme) private var colorScheme
    var accent: AccentToken = .indigo

    var body: some View {
        ZStack {
            AppTheme.background
                .ignoresSafeArea()

            GeometryReader { proxy in
                let width = proxy.size.width
                let height = proxy.size.height

                Circle()
                    .fill(accent.color.opacity(colorScheme == .dark ? 0.42 : 0.30))
                    .frame(width: width * 0.9, height: width * 0.9)
                    .blur(radius: 90)
                    .offset(x: -width * 0.35, y: -height * 0.22)

                Circle()
                    .fill(Color(hex: "#38bdf8").opacity(colorScheme == .dark ? 0.28 : 0.22))
                    .frame(width: width * 0.75, height: width * 0.75)
                    .blur(radius: 100)
                    .offset(x: width * 0.42, y: -height * 0.05)

                Circle()
                    .fill(Color(hex: "#ec4899").opacity(colorScheme == .dark ? 0.22 : 0.16))
                    .frame(width: width * 0.8, height: width * 0.8)
                    .blur(radius: 110)
                    .offset(x: -width * 0.1, y: height * 0.42)
            }
            .ignoresSafeArea()
            .allowsHitTesting(false)

            // Grain très léger pour éviter les dégradés « plats ».
            LinearGradient(
                colors: [
                    Color.white.opacity(colorScheme == .dark ? 0.02 : 0.16),
                    Color.clear
                ],
                startPoint: .top,
                endPoint: .center
            )
            .ignoresSafeArea()
            .allowsHitTesting(false)
        }
    }
}

// MARK: - Carte de verre

struct GlassCardModifier: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme
    var radius: CGFloat = AppTheme.cardRadius
    var padding: CGFloat = 18
    var tint: Color? = nil
    var strong: Bool = false

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background {
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(strong ? AppTheme.surfaceStrong : AppTheme.surface)
                    .background {
                        RoundedRectangle(cornerRadius: radius, style: .continuous)
                            .fill(.ultraThinMaterial)
                            .opacity(colorScheme == .dark ? 0.55 : 0.4)
                    }
                    .overlay {
                        if let tint {
                            RoundedRectangle(cornerRadius: radius, style: .continuous)
                                .fill(
                                    LinearGradient(
                                        colors: [tint.opacity(0.18), tint.opacity(0.02)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                        }
                    }
                    .overlay {
                        RoundedRectangle(cornerRadius: radius, style: .continuous)
                            .strokeBorder(
                                LinearGradient(
                                    colors: [
                                        Color.white.opacity(colorScheme == .dark ? 0.22 : 0.85),
                                        Color.white.opacity(colorScheme == .dark ? 0.04 : 0.35),
                                        Color.white.opacity(colorScheme == .dark ? 0.10 : 0.5)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1
                            )
                    }
                    .shadow(color: AppTheme.cardShadow(colorScheme), radius: 18, x: 0, y: 10)
            }
    }
}

extension View {
    func glassCard(
        radius: CGFloat = AppTheme.cardRadius,
        padding: CGFloat = 18,
        tint: Color? = nil,
        strong: Bool = false
    ) -> some View {
        modifier(GlassCardModifier(radius: radius, padding: padding, tint: tint, strong: strong))
    }

    func glassPill(tint: Color? = nil) -> some View {
        modifier(GlassCardModifier(radius: AppTheme.pillRadius, padding: 10, tint: tint))
    }
}

// MARK: - Bouton principal

struct GlassButtonStyle: ButtonStyle {
    var tint: Color = .white
    var filled: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(AppTheme.headline(15))
            .foregroundStyle(filled ? Color.white : AppTheme.textPrimary)
            .padding(.horizontal, 16)
            .padding(.vertical, 11)
            .background {
                Capsule(style: .continuous)
                    .fill(filled ? AnyShapeStyle(AppTheme.brandGradientHorizontal) : AnyShapeStyle(AppTheme.surfaceStrong))
                    .overlay {
                        Capsule(style: .continuous)
                            .strokeBorder(AppTheme.border, lineWidth: 1)
                    }
            }
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .opacity(configuration.isPressed ? 0.9 : 1)
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

// MARK: - Badge

struct SourceBadge: View {
    let reading: MetricReading
    var compact: Bool = false

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: reading.source.icon)
                .font(.system(size: compact ? 8 : 9, weight: .bold))
            if !compact {
                Text(reading.source.label)
                    .font(AppTheme.caption(10))
            }
        }
        .foregroundStyle(reading.source.accent.color)
        .padding(.horizontal, compact ? 5 : 8)
        .padding(.vertical, compact ? 3 : 4)
        .background {
            Capsule()
                .fill(reading.source.accent.color.opacity(0.14))
        }
    }
}

// MARK: - Titre de section

struct SectionHeader: View {
    let title: String
    var subtitle: String? = nil
    var action: (() -> Void)? = nil
    var actionLabel: String = "Tout voir"

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(AppTheme.title(19))
                    .foregroundStyle(AppTheme.textPrimary)
                if let subtitle {
                    Text(subtitle)
                        .font(AppTheme.caption(12))
                        .foregroundStyle(AppTheme.textTertiary)
                }
            }
            Spacer()
            if let action {
                Button(action: action) {
                    HStack(spacing: 3) {
                        Text(actionLabel)
                        Image(systemName: "chevron.right")
                            .font(.system(size: 9, weight: .bold))
                    }
                    .font(AppTheme.caption(12))
                    .foregroundStyle(AppTheme.textSecondary)
                }
                .buttonStyle(.plain)
            }
        }
    }
}
