import SwiftUI

// MARK: - Premier lancement

struct WelcomeView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var appleError: String?

    var body: some View {
        ZStack {
            LiquidBackground(accent: .indigo)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 22) {
                    Spacer(minLength: 40)

                    logo
                    headline
                    privacyCard
                    actions
                    manualButton

                    Spacer(minLength: 20)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 30)
            }
        }
        .interactiveDismissDisabled()
    }

    // MARK: Logo

    private var logo: some View {
        ZStack {
            Circle()
                .fill(AppTheme.brandGradient)
                .frame(width: 96, height: 96)
                .shadow(color: Color(hex: "#6366f1").opacity(0.55), radius: 28, x: 0, y: 14)
            Circle()
                .stroke(Color.white.opacity(0.5), lineWidth: 1.2)
                .frame(width: 96, height: 96)
            Image(systemName: "bolt.heart.fill")
                .font(.system(size: 40, weight: .semibold))
                .foregroundStyle(.white)
        }
        .padding(.top, 12)
    }

    private var headline: some View {
        VStack(spacing: 8) {
            Text("SparkTrack")
                .font(AppTheme.display(34))
                .foregroundStyle(AppTheme.textPrimary)
            Text("Votre santé, vos données, aucun exemple.")
                .font(AppTheme.body(15))
                .foregroundStyle(AppTheme.textSecondary)
                .multilineTextAlignment(.center)
            Text("Connectez Apple Santé pour lire vos mesures réelles et « Se connecter avec Apple » pour récupérer votre identité. Tout reste sur cet iPhone.")
                .font(AppTheme.caption(12))
                .foregroundStyle(AppTheme.textTertiary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var privacyCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            privacyRow(icon: "person.crop.circle.badge.checkmark", title: "Identité", text: "Prénom, nom et e-mail fournis par Apple, jamais préremplis.")
            privacyRow(icon: "heart.text.square.fill", title: "Santé", text: "Uniquement les types que vous autorisez dans HealthKit.")
            privacyRow(icon: "iphone", title: "Stockage", text: "Journal local dans Application Support, sans serveur.")
        }
        .glassCard(tint: Color(hex: "#6366f1"))
    }

    private func privacyRow(icon: String, title: String, text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            IconBubble(icon: icon, accent: .indigo, size: 32)
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(AppTheme.headline(12))
                    .foregroundStyle(AppTheme.textPrimary)
                Text(text)
                    .font(AppTheme.caption(10))
                    .foregroundStyle(AppTheme.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
    }

    private var actions: some View {
        VStack(spacing: 10) {
            AppleSignInButton(style: .black) { identity in
                appleError = nil
                store.signInWithApple(identity)
                dismiss()
            } onFailure: { message in
                appleError = message
            }

            Button {
                Task {
                    await store.requestHealthAccess()
                    if let error = store.lastHealthError {
                        appleError = error
                    } else {
                        store.completeOnboarding()
                        dismiss()
                    }
                }
            } label: {
                Label("Connecter Apple Santé", systemImage: "heart.text.square.fill")
                    .font(AppTheme.headline(14))
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(GlassButtonStyle(filled: true))
            .disabled(store.isLoadingHealth || !store.healthAvailable)

            if !store.healthAvailable {
                Text("Apple Santé est indisponible sur cet appareil.")
                    .font(AppTheme.caption(10))
                    .foregroundStyle(AppTheme.textTertiary)
                    .multilineTextAlignment(.center)
            }

            if let appleError {
                Text(appleError)
                    .font(AppTheme.caption(10))
                    .foregroundStyle(AppTheme.warning)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var manualButton: some View {
        VStack(spacing: 10) {
            Button {
                store.completeOnboarding()
                dismiss()
            } label: {
                Text("Configurer plus tard")
                    .font(AppTheme.caption(13))
                    .foregroundStyle(AppTheme.textSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background {
                        Capsule()
                            .fill(AppTheme.surfaceStrong)
                            .overlay {
                                Capsule().strokeBorder(AppTheme.border, lineWidth: 1)
                            }
                    }
            }
            .buttonStyle(.plain)

            Text("Sans connexion Apple, l’app reste utilisable : le profil demeure vide et toutes les mesures se saisissent à la main.")
                .font(AppTheme.caption(9))
                .foregroundStyle(AppTheme.textTertiary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
