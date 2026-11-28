import SwiftUI
import AuthenticationServices

// MARK: - Identité Apple

struct AppleIdentity: Equatable {
    var userID: String
    var givenName: String?
    var familyName: String?
    var email: String?
}

// MARK: - Bouton natif « Se connecter avec Apple »

struct AppleSignInButton: View {
    var style: SignInWithAppleButton.Style = .black
    var onIdentity: (AppleIdentity) -> Void
    var onFailure: (String) -> Void

    var body: some View {
        SignInWithAppleButton(.continue) { request in
            request.requestedScopes = [.fullName, .email]
        } onCompletion: { result in
            switch result {
            case .success(let authorization):
                guard let credential = authorization.credential as? ASAuthorizationAppleIDCredential else {
                    onFailure("Réponse Apple inattendue. Réessayez ou saisissez vos informations manuellement.")
                    return
                }
                onIdentity(
                    AppleIdentity(
                        userID: credential.user,
                        givenName: credential.fullName?.givenName,
                        familyName: credential.fullName?.familyName,
                        email: credential.email
                    )
                )
            case .failure(let error):
                onFailure(Self.message(for: error))
            }
        }
        .signInWithAppleButtonStyle(style)
        .frame(height: 52)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Color.white.opacity(0.18), lineWidth: 1)
        }
    }

    static func message(for error: Error) -> String {
        if let authError = error as? ASAuthorizationError {
            switch authError.code {
            case .canceled:
                return "Connexion Apple annulée."
            case .failed:
                return "La connexion Apple a échoué. La capacité « Sign in with Apple » doit être activée dans le profil de provisionnement utilisé pour signer l’app."
            case .invalidResponse:
                return "Réponse Apple invalide. Réessayez."
            case .notHandled:
                return "Connexion Apple non prise en charge par ce profil de provisionnement."
            case .unknown:
                return "Connexion Apple indisponible sur cette installation. Un profil de provisionnement avec la capacité Sign in with Apple est requis ; vous pouvez aussi saisir vos informations à la main."
            default:
                return "Connexion Apple indisponible (code \(authError.code.rawValue))."
            }
        }
        return error.localizedDescription
    }
}

// MARK: - État du lien Apple

enum AppleCredentialState {
    static func isAuthorized(userID: String) async -> Bool {
        guard !userID.isEmpty else { return false }
        return await withCheckedContinuation { continuation in
            ASAuthorizationAppleIDProvider().getCredentialState(forUserID: userID) { state, _ in
                continuation.resume(returning: state == .authorized)
            }
        }
    }
}
