import SwiftUI
import UIKit

// MARK: - Palette Liquid Glass

enum AppTheme {

    // MARK: Couleurs adaptatives

    static let background = Color.adaptive(
        light: Color(hex: "#e9eefb"),
        dark: Color(hex: "#050810")
    )

    static let backgroundSecondary = Color.adaptive(
        light: Color(hex: "#dfe7f7"),
        dark: Color(hex: "#0a1020")
    )

    static let surface = Color.adaptive(
        light: Color.white.opacity(0.58),
        dark: Color.white.opacity(0.07)
    )

    static let surfaceStrong = Color.adaptive(
        light: Color.white.opacity(0.82),
        dark: Color.white.opacity(0.11)
    )

    static let surfaceSubtle = Color.adaptive(
        light: Color.black.opacity(0.045),
        dark: Color.white.opacity(0.05)
    )

    /// Voile de contraste posé sous le texte pour garder une lisibilité
    /// parfaite, même sur un fond très coloré.
    static let glassScrim = Color.adaptive(
        light: Color.white.opacity(0.34),
        dark: Color.black.opacity(0.22)
    )

    static let border = Color.adaptive(
        light: Color.white.opacity(0.92),
        dark: Color.white.opacity(0.18)
    )

    static let borderSubtle = Color.adaptive(
        light: Color.black.opacity(0.07),
        dark: Color.white.opacity(0.10)
    )

    static let textPrimary = Color.adaptive(
        light: Color(hex: "#08101f"),
        dark: Color(hex: "#f7faff")
    )

    static let textSecondary = Color.adaptive(
        light: Color(hex: "#3d4a5f"),
        dark: Color(hex: "#c3cee1")
    )

    static let textTertiary = Color.adaptive(
        light: Color(hex: "#5f6d84"),
        dark: Color(hex: "#9aa9c0")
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
                Color.white.opacity(0.42),
                Color.white.opacity(0.10),
                Color.white.opacity(0.02)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    // MARK: Rayons & ombres

    static let cardRadius: CGFloat = 26
    static let smallRadius: CGFloat = 16
    static let pillRadius: CGFloat = 999

    static func cardShadow(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color.black.opacity(0.60) : Color(hex: "#3b4a66").opacity(0.20)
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
                    .fill(accent.color.opacity(colorScheme == .dark ? 0.48 : 0.34))
                    .frame(width: width * 0.95, height: width * 0.95)
                    .blur(radius: 95)
                    .offset(x: -width * 0.38, y: -height * 0.24)

                Circle()
                    .fill(Color(hex: "#38bdf8").opacity(colorScheme == .dark ? 0.34 : 0.26))
                    .frame(width: width * 0.8, height: width * 0.8)
                    .blur(radius: 105)
                    .offset(x: width * 0.44, y: -height * 0.08)

                Circle()
                    .fill(Color(hex: "#ec4899").opacity(colorScheme == .dark ? 0.26 : 0.18))
                    .frame(width: width * 0.85, height: width * 0.85)
                    .blur(radius: 115)
                    .offset(x: -width * 0.12, y: height * 0.44)

                Circle()
                    .fill(Color(hex: "#34d399").opacity(colorScheme == .dark ? 0.18 : 0.14))
                    .frame(width: width * 0.55, height: width * 0.55)
                    .blur(radius: 100)
                    .offset(x: width * 0.32, y: height * 0.30)
            }
            .ignoresSafeArea()
            .allowsHitTesting(false)

            // Voile supérieur : donne l’impression d’une vitre éclairée.
            LinearGradient(
                colors: [
                    Color.white.opacity(colorScheme == .dark ? 0.045 : 0.24),
                    Color.clear,
                    Color.black.opacity(colorScheme == .dark ? 0.12 : 0.02)
                ],
                startPoint: .top,
                endPoint: .bottom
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

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: radius, style: .continuous)
    }

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background {
                ZStack {
                    // 1. Verre dépoli natif.
                    shape
                        .fill(.ultraThinMaterial)

                    // 2. Voile de contraste adapté au thème.
                    shape
                        .fill(strong ? AppTheme.surfaceStrong : AppTheme.surface)

                    // 2b. Scrim dédié à la lisibilité du texte.
                    shape
                        .fill(AppTheme.glassScrim)

                    // 3. Teinte de la catégorie, très diffuse.
                    if let tint {
                        shape
                            .fill(
                                LinearGradient(
                                    colors: [tint.opacity(colorScheme == .dark ? 0.22 : 0.16), tint.opacity(0.015)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                    }

                    // 4. Reflet spéculaire en haut à gauche.
                    shape
                        .fill(
                            LinearGradient(
                                stops: [
                                    .init(color: Color.white.opacity(colorScheme == .dark ? 0.14 : 0.34), location: 0),
                                    .init(color: Color.white.opacity(0.02), location: 0.42),
                                    .init(color: Color.clear, location: 1)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .blendMode(.plusLighter)

                    // 5. Double bord lumineux.
                    shape
                        .strokeBorder(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(colorScheme == .dark ? 0.34 : 0.95),
                                    Color.white.opacity(colorScheme == .dark ? 0.06 : 0.30),
                                    Color.white.opacity(colorScheme == .dark ? 0.16 : 0.55)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1.1
                        )
                }
                .compositingGroup()
                .shadow(color: AppTheme.cardShadow(colorScheme), radius: 22, x: 0, y: 12)
                .shadow(color: (tint ?? AppTheme.accentMid).opacity(colorScheme == .dark ? 0.22 : 0.10), radius: 26, x: 0, y: 6)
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
                            .fill(
                                LinearGradient(
                                    colors: [Color.white.opacity(filled ? 0.22 : 0.12), Color.clear],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                    }
                    .overlay {
                        Capsule(style: .continuous)
                            .strokeBorder(filled ? Color.white.opacity(0.35) : AppTheme.border, lineWidth: 1)
                    }
                    .shadow(color: filled ? Color(hex: "#6366f1").opacity(0.35) : Color.black.opacity(0.10), radius: 10, x: 0, y: 5)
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
                .fill(reading.source.accent.color.opacity(0.16))
                .overlay {
                    Capsule().strokeBorder(reading.source.accent.color.opacity(0.24), lineWidth: 0.8)
                }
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
