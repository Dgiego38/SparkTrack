import SwiftUI

// MARK: - Anneau de score principal

struct ScoreRing: View {
    var score: Int
    var title: String
    var caption: String
    var accent: AccentToken = .mint
    var lineWidth: CGFloat = 14
    var size: CGFloat = 168

    @State private var animated: Double = 0

    private var progress: Double {
        min(max(Double(score) / 100, 0), 1)
    }

    var body: some View {
        ZStack {
            Circle()
                .stroke(AppTheme.surfaceSubtle, lineWidth: lineWidth)
                .overlay {
                    Circle()
                        .stroke(AppTheme.borderSubtle, lineWidth: 1)
                }

            Circle()
                .trim(from: 0, to: animated)
                .stroke(
                    AngularGradient(
                        colors: accent.gradient + [accent.gradient.first ?? accent.color],
                        center: .center,
                        startAngle: .degrees(-90),
                        endAngle: .degrees(270)
                    ),
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .shadow(color: accent.color.opacity(0.5), radius: 10, x: 0, y: 0)

            Circle()
                .trim(from: 0, to: animated)
                .stroke(
                    LinearGradient(
                        colors: [Color.white.opacity(0.65), Color.white.opacity(0.0)],
                        startPoint: .top,
                        endPoint: .bottom
                    ),
                    style: StrokeStyle(lineWidth: lineWidth * 0.34, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .blendMode(.plusLighter)

            VStack(spacing: 1) {
                Text("\(score)")
                    .font(AppTheme.number(size * 0.30))
                    .foregroundStyle(AppTheme.textPrimary)
                    .contentTransition(.numericText())
                Text(title.uppercased())
                    .font(.system(size: size * 0.055, weight: .semibold, design: .rounded))
                    .tracking(1.4)
                    .foregroundStyle(AppTheme.textTertiary)
                Text(caption)
                    .font(AppTheme.caption(size * 0.06))
                    .foregroundStyle(accent.color)
                    .padding(.top, 2)
            }
        }
        .frame(width: size, height: size)
        .onAppear {
            withAnimation(.spring(response: 1.1, dampingFraction: 0.85).delay(0.15)) {
                animated = progress
            }
        }
        .onChange(of: score) { _, _ in
            withAnimation(.spring(response: 0.7, dampingFraction: 0.8)) {
                animated = progress
            }
        }
    }
}

// MARK: - Anneau sans donnée

struct EmptyScoreRing: View {
    var title: String
    var caption: String
    var accent: AccentToken = .mint
    var lineWidth: CGFloat = 14
    var size: CGFloat = 168

    var body: some View {
        ZStack {
            Circle()
                .stroke(AppTheme.surfaceSubtle, lineWidth: lineWidth)
            Circle()
                .stroke(
                    AppTheme.textTertiary.opacity(0.35),
                    style: StrokeStyle(lineWidth: 1.2, dash: [4, 7])
                )
                .padding(lineWidth * 0.6)

            VStack(spacing: 2) {
                Text("—")
                    .font(AppTheme.number(size * 0.30))
                    .foregroundStyle(AppTheme.textTertiary)
                Text(title.uppercased())
                    .font(.system(size: size * 0.055, weight: .semibold, design: .rounded))
                    .tracking(1.4)
                    .foregroundStyle(AppTheme.textTertiary)
                Text(caption)
                    .font(AppTheme.caption(size * 0.06))
                    .foregroundStyle(accent.color.opacity(0.85))
                    .padding(.top, 2)
            }
        }
        .frame(width: size, height: size)
    }
}

// MARK: - Anneau compact

struct MiniRing: View {
    var progress: Double
    var accent: AccentToken
    var lineWidth: CGFloat = 6
    var size: CGFloat = 44
    var icon: String? = nil

    @State private var animated: Double = 0

    var body: some View {
        ZStack {
            Circle()
                .stroke(AppTheme.surfaceSubtle, lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: animated)
                .stroke(
                    AngularGradient(
                        colors: accent.gradient,
                        center: .center,
                        startAngle: .degrees(-90),
                        endAngle: .degrees(270)
                    ),
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
            if let icon {
                Image(systemName: icon)
                    .font(.system(size: size * 0.32, weight: .semibold))
                    .foregroundStyle(accent.color)
            }
        }
        .frame(width: size, height: size)
        .onAppear {
            withAnimation(.spring(response: 0.9, dampingFraction: 0.85).delay(0.1)) {
                animated = min(max(progress, 0), 1)
            }
        }
    }
}

// MARK: - Jauge linéaire

struct LinearGauge: View {
    var progress: Double
    var accent: AccentToken
    var height: CGFloat = 8
    var background: Color = AppTheme.surfaceSubtle

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(background)
                Capsule()
                    .fill(
                        LinearGradient(
                            colors: accent.gradient,
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: max(0, min(proxy.size.width * progress, proxy.size.width)))
                    .overlay(alignment: .leading) {
                        Capsule()
                            .fill(Color.white.opacity(0.35))
                            .frame(height: height * 0.35)
                            .padding(.horizontal, 3)
                            .padding(.top, 1)
                    }
            }
        }
        .frame(height: height)
        .animation(.spring(response: 0.6, dampingFraction: 0.85), value: progress)
    }
}

// MARK: - Sparkline

struct Sparkline: View {
    var values: [Double]
    var accent: AccentToken = .sky
    var lineWidth: CGFloat = 2.4
    var showFill: Bool = true
    var showLastDot: Bool = true

    private var normalized: [Double] {
        guard let min = values.min(), let max = values.max(), max > min else {
            return values.map { _ in 0.5 }
        }
        return values.map { ($0 - min) / (max - min) }
    }

    var body: some View {
        GeometryReader { proxy in
            let points = normalized
            let stepX = points.count > 1 ? proxy.size.width / CGFloat(points.count - 1) : proxy.size.width
            let path = Path { path in
                for (index, value) in points.enumerated() {
                    let x = CGFloat(index) * stepX
                    let y = proxy.size.height - CGFloat(value) * (proxy.size.height - 6) - 3
                    if index == 0 {
                        path.move(to: CGPoint(x: x, y: y))
                    } else {
                        let previousX = CGFloat(index - 1) * stepX
                        let previousValue = points[index - 1]
                        let previousY = proxy.size.height - CGFloat(previousValue) * (proxy.size.height - 6) - 3
                        let midX = (previousX + x) / 2
                        path.addCurve(
                            to: CGPoint(x: x, y: y),
                            control1: CGPoint(x: midX, y: previousY),
                            control2: CGPoint(x: midX, y: y)
                        )
                    }
                }
            }

            ZStack {
                if showFill {
                    path
                        .strokedPath(StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                        .foregroundStyle(accent.color.opacity(0.18))
                        .blur(radius: 3)
                }

                if showFill, points.count > 1 {
                    Path { fillPath in
                        fillPath.move(to: CGPoint(x: 0, y: proxy.size.height))
                        fillPath.addLine(to: CGPoint(x: 0, y: proxy.size.height - CGFloat(points[0]) * (proxy.size.height - 6) - 3))
                        for (index, value) in points.enumerated() {
                            let x = CGFloat(index) * stepX
                            let y = proxy.size.height - CGFloat(value) * (proxy.size.height - 6) - 3
                            if index > 0 { fillPath.addLine(to: CGPoint(x: x, y: y)) }
                        }
                        fillPath.addLine(to: CGPoint(x: proxy.size.width, y: proxy.size.height))
                        fillPath.closeSubpath()
                    }
                    .fill(
                        LinearGradient(
                            colors: [accent.color.opacity(0.28), accent.color.opacity(0.0)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                }

                path
                    .stroke(
                        LinearGradient(
                            colors: accent.gradient,
                            startPoint: .leading,
                            endPoint: .trailing
                        ),
                        style: StrokeStyle(lineWidth: lineWidth, lineCap: .round, lineJoin: .round)
                    )

                if showLastDot, let last = points.last {
                    Circle()
                        .fill(accent.color)
                        .frame(width: 7, height: 7)
                        .overlay {
                            Circle().stroke(Color.white.opacity(0.9), lineWidth: 1.5)
                        }
                        .shadow(color: accent.color.opacity(0.6), radius: 4)
                        .position(
                            x: proxy.size.width,
                            y: proxy.size.height - CGFloat(last) * (proxy.size.height - 6) - 3
                        )
                }
            }
        }
        .frame(minHeight: 44)
    }
}

// MARK: - Barres

struct MiniBarChart: View {
    var values: [Double]
    var accent: AccentToken = .indigo
    var highlightLast: Bool = true
    var height: CGFloat = 56

    private var maxValue: Double {
        max(values.max() ?? 1, 0.0001)
    }

    var body: some View {
        HStack(alignment: .bottom, spacing: 5) {
            ForEach(Array(values.enumerated()), id: \.offset) { index, value in
                let isLast = index == values.count - 1
                Capsule()
                    .fill(
                        isLast && highlightLast
                            ? AnyShapeStyle(LinearGradient(colors: accent.gradient, startPoint: .bottom, endPoint: .top))
                            : AnyShapeStyle(accent.color.opacity(0.32))
                    )
                    .frame(maxWidth: .infinity)
                    .frame(height: max(6, height * CGFloat(value / maxValue)))
            }
        }
        .frame(height: height)
    }
}

// MARK: - Barre de sommeil empilée

struct SleepPhaseBar: View {
    var phases: [SleepPhase]
    var height: CGFloat = 14

    private var total: Double {
        max(phases.reduce(0) { $0 + $1.minutes }, 1)
    }

    var body: some View {
        GeometryReader { proxy in
            HStack(spacing: 2) {
                ForEach(phases) { phase in
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: phase.accent.gradient,
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: max(2, proxy.size.width * CGFloat(phase.minutes / total) - 2))
                }
            }
        }
        .frame(height: height)
    }
}

// MARK: - Verre d'eau

struct WaterGlass: View {
    var progress: Double
    var accent: AccentToken = .cyan

    @State private var wave: Double = 0

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(AppTheme.border, lineWidth: 1.4)

            GeometryReader { proxy in
                let clamped = min(max(progress, 0), 1)
                let fillHeight = proxy.size.height * clamped

                ZStack(alignment: .bottom) {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: accent.gradient.map { $0.opacity(0.85) },
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .frame(height: max(4, fillHeight))
                        .overlay(alignment: .top) {
                            Capsule()
                                .fill(Color.white.opacity(0.55))
                                .frame(height: 2)
                                .padding(.horizontal, 4)
                                .offset(y: -1)
                        }
                }
                .frame(maxHeight: .infinity, alignment: .bottom)
            }
            .padding(4)
        }
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .onAppear {
            withAnimation(.easeInOut(duration: 2.4).repeatForever(autoreverses: true)) {
                wave = 1
            }
        }
    }
}

// MARK: - Gauge demi-cercle

struct HalfGauge: View {
    var progress: Double
    var accent: AccentToken
    var label: String
    var value: String

    @State private var animated: Double = 0

    var body: some View {
        VStack(spacing: 6) {
            ZStack {
                Circle()
                    .trim(from: 0, to: 0.5)
                    .stroke(AppTheme.surfaceSubtle, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                    .rotationEffect(.degrees(180))

                Circle()
                    .trim(from: 0, to: 0.5 * min(max(animated, 0), 1))
                    .stroke(
                        AngularGradient(
                            colors: accent.gradient,
                            center: .center,
                            startAngle: .degrees(180),
                            endAngle: .degrees(360)
                        ),
                        style: StrokeStyle(lineWidth: 10, lineCap: .round)
                    )
                    .rotationEffect(.degrees(180))

                VStack(spacing: 0) {
                    Text(value)
                        .font(AppTheme.number(22))
                        .foregroundStyle(AppTheme.textPrimary)
                    Text(label)
                        .font(AppTheme.caption(10))
                        .foregroundStyle(AppTheme.textTertiary)
                }
                .offset(y: 12)
            }
            .frame(width: 108, height: 62)
        }
        .onAppear {
            withAnimation(.spring(response: 0.9, dampingFraction: 0.85).delay(0.1)) {
                animated = progress
            }
        }
    }
}
