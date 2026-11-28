import SwiftUI
import UIKit

// MARK: - Racine

struct RootView: View {
    @EnvironmentObject private var store: AppStore

    var body: some View {
        ZStack {
            LiquidBackground(accent: accentForTab(store.selectedTab))
                .animation(.easeInOut(duration: 0.5), value: store.selectedTab)

            Group {
                switch store.selectedTab {
                case .home:
                    HomeView()
                        .transition(.asymmetric(
                            insertion: .opacity.combined(with: .scale(scale: 0.985)),
                            removal: .opacity
                        ))
                case .explore:
                    ExploreView()
                        .transition(.asymmetric(
                            insertion: .opacity.combined(with: .scale(scale: 0.985)),
                            removal: .opacity
                        ))
                case .nutrition:
                    NutritionView()
                        .transition(.asymmetric(
                            insertion: .opacity.combined(with: .scale(scale: 0.985)),
                            removal: .opacity
                        ))
                case .health:
                    HealthHubView()
                        .transition(.asymmetric(
                            insertion: .opacity.combined(with: .scale(scale: 0.985)),
                            removal: .opacity
                        ))
                }
            }
            .animation(.easeInOut(duration: 0.28), value: store.selectedTab)

            VStack {
                Spacer()
                FloatingTabBar()
            }
            .ignoresSafeArea(.keyboard, edges: .bottom)

            if let toast = store.toast {
                VStack {
                    ToastView(message: toast)
                        .padding(.top, 8)
                        .transition(.move(edge: .top).combined(with: .opacity))
                    Spacer()
                }
                .zIndex(10)
            }
        }
        .sheet(isPresented: $store.showQuickAdd) {
            QuickAddSheet()
                .environmentObject(store)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
                .presentationCornerRadius(32)
                .presentationBackground(.ultraThinMaterial)
        }
        .sheet(isPresented: $store.showProfileSheet) {
            ProfileView()
                .environmentObject(store)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
                .presentationCornerRadius(32)
                .presentationBackground(.ultraThinMaterial)
        }
        .sheet(isPresented: $store.showPermissionsSheet) {
            PermissionsView()
                .environmentObject(store)
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
                .presentationCornerRadius(32)
                .presentationBackground(.ultraThinMaterial)
        }
        .fullScreenCover(isPresented: Binding(
            get: { !store.hasCompletedOnboarding },
            set: { _ in }
        )) {
            WelcomeView()
                .environmentObject(store)
        }
    }

    private func accentForTab(_ tab: AppTab) -> AccentToken {
        switch tab {
        case .home: return .indigo
        case .explore: return .sky
        case .nutrition: return .green
        case .health: return .rose
        }
    }
}

// MARK: - Barre d'onglets flottante

struct FloatingTabBar: View {
    @EnvironmentObject private var store: AppStore
    @Namespace private var selectionNamespace

    var body: some View {
        HStack(spacing: 0) {
            tabButton(.home)
            tabButton(.explore)
            plusButton
            tabButton(.nutrition)
            tabButton(.health)
        }
        .padding(.horizontal, 8)
        .frame(height: 66)
        .background {
            Capsule(style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay {
                    Capsule(style: .continuous)
                        .fill(AppTheme.surface.opacity(0.75))
                }
                .overlay {
                    Capsule(style: .continuous)
                        .strokeBorder(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(0.55),
                                    Color.white.opacity(0.08)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1
                        )
                }
                .shadow(color: Color.black.opacity(0.30), radius: 24, x: 0, y: 12)
        }
        .padding(.horizontal, 18)
        .padding(.bottom, 8)
    }

    private func tabButton(_ tab: AppTab) -> some View {
        Button {
            withAnimation(.spring(response: 0.38, dampingFraction: 0.82)) {
                store.selectedTab = tab
            }
            Haptics.selection()
        } label: {
            VStack(spacing: 3) {
                ZStack {
                    if store.selectedTab == tab {
                        Capsule(style: .continuous)
                            .fill(tabAccent(tab).color.opacity(0.16))
                            .matchedGeometryEffect(id: "tabSelection", in: selectionNamespace)
                            .frame(width: 42, height: 26)
                    }
                    Image(systemName: tab.icon)
                        .font(.system(size: 16, weight: store.selectedTab == tab ? .bold : .medium))
                        .foregroundStyle(
                            store.selectedTab == tab
                                ? tabAccent(tab).color
                                : AppTheme.textTertiary
                        )
                }
                .frame(height: 26)

                Text(tab.label)
                    .font(.system(size: 9, weight: store.selectedTab == tab ? .bold : .medium))
                    .foregroundStyle(
                        store.selectedTab == tab
                            ? AppTheme.textPrimary
                            : AppTheme.textTertiary
                    )
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var plusButton: some View {
        Button {
            store.quickAddTab = .scan
            store.showQuickAdd = true
            Haptics.impact(.medium)
        } label: {
            ZStack {
                Circle()
                    .fill(AppTheme.brandGradient)
                    .frame(width: 50, height: 50)
                    .shadow(color: Color(hex: "#6366f1").opacity(0.55), radius: 14, x: 0, y: 6)
                Circle()
                    .stroke(Color.white.opacity(0.45), lineWidth: 1)
                    .frame(width: 50, height: 50)
                Image(systemName: "plus")
                    .font(.system(size: 21, weight: .bold))
                    .foregroundStyle(.white)
            }
        }
        .buttonStyle(.plain)
        .frame(maxWidth: .infinity)
        .offset(y: -10)
    }

    private func tabAccent(_ tab: AppTab) -> AccentToken {
        switch tab {
        case .home: return .indigo
        case .explore: return .sky
        case .nutrition: return .green
        case .health: return .rose
        }
    }
}

// MARK: - Haptique

enum Haptics {
    static func selection() {
        #if canImport(UIKit)
        let generator = UISelectionFeedbackGenerator()
        generator.selectionChanged()
        #endif
    }

    static func impact(_ style: UIImpactFeedbackGenerator.FeedbackStyle = .light) {
        #if canImport(UIKit)
        let generator = UIImpactFeedbackGenerator(style: style)
        generator.impactOccurred()
        #endif
    }

    static func success() {
        #if canImport(UIKit)
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
        #endif
    }
}
