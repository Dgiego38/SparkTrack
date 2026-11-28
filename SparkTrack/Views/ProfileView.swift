import SwiftUI
import UIKit

// MARK: - Profil

struct ProfileView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var draft: UserProfile = UserProfile()
    @State private var didLoad = false
    @State private var appleError: String?
    @State private var showDeleteConfirmation = false

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    identityCard
                    appleCard
                    fieldsCard
                    appearanceCard
                    healthCard
                    dataCard
                    aboutCard
                }
                .padding(.horizontal, 18)
                .padding(.top, 8)
                .padding(.bottom, 30)
            }
            .background(LiquidBackground(accent: .indigo).ignoresSafeArea())
            .navigationTitle("Profil")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Fermer") { dismiss() }
                        .foregroundStyle(AppTheme.textSecondary)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Enregistrer") {
                        store.updateProfile(draft)
                        Haptics.success()
                        dismiss()
                    }
                    .font(AppTheme.headline(14))
                    .foregroundStyle(Color(hex: "#6366f1"))
                }
            }
            .onAppear {
                guard !didLoad else { return }
                draft = store.profile
                didLoad = true
            }
            .alert("Effacer toutes les données ?", isPresented: $showDeleteConfirmation) {
                Button("Annuler", role: .cancel) {}
                Button("Tout effacer", role: .destructive) {
                    store.clearAllData()
                    draft = UserProfile()
                    Haptics.success()
                    dismiss()
                }
            } message: {
                Text("Le profil, le journal nutritionnel, les séances, les symptômes, les mesures et le lien Apple seront supprimés de cet iPhone. Cette action est irréversible.")
            }
        }
    }

    // MARK: Identité

    private var identityCard: some View {
        HStack(spacing: 14) {
            AvatarView(initials: draft.initials, size: 64, accent: .indigo)
            VStack(alignment: .leading, spacing: 3) {
                Text(draft.displayName)
                    .font(AppTheme.title(19))
                    .foregroundStyle(AppTheme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(draft.email.isEmpty ? "Aucune adresse enregistrée" : draft.email)
                    .font(AppTheme.caption(11))
                    .foregroundStyle(AppTheme.textTertiary)
                    .lineLimit(1)
                HStack(spacing: 6) {
                    TagPill(
                        text: draft.hasAppleLink ? "Apple" : "Profil local",
                        icon: draft.hasAppleLink ? "apple.logo" : "person.fill",
                        accent: draft.hasAppleLink ? .indigo : .sky
                    )
                    if !draft.bloodGroup.trimmingCharacters(in: .whitespaces).isEmpty {
                        TagPill(text: draft.bloodGroup, icon: "drop.fill", accent: .rose)
                    }
                }
                .padding(.top, 2)
            }
            Spacer(minLength: 0)
        }
        .glassCard(tint: Color(hex: "#6366f1"))
    }

    private var appleCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(
                title: "Se connecter avec Apple",
                subtitle: "Récupère prénom, nom et adresse e-mail"
            )

            if draft.hasAppleLink {
                HStack(spacing: 10) {
                    IconBubble(icon: "apple.logo", accent: .indigo, size: 36)
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Compte Apple lié")
                            .font(AppTheme.headline(13))
                            .foregroundStyle(AppTheme.textPrimary)
                        Text(draft.email.isEmpty ? "Identité enregistrée localement" : draft.email)
                            .font(AppTheme.caption(10))
                            .foregroundStyle(AppTheme.textTertiary)
                            .lineLimit(1)
                    }
                    Spacer()
                    Button("Dissocier") {
                        draft.usesAppleSignIn = false
                        draft.appleUserID = ""
                        store.updateProfile(draft)
                        Haptics.selection()
                    }
                    .buttonStyle(GlassButtonStyle())
                }
            } else {
                AppleSignInButton(style: .black) { identity in
                    appleError = nil
                    draft.apply(identity)
                    store.updateProfile(draft)
                    Haptics.success()
                } onFailure: { message in
                    appleError = message
                }
            }

            if let appleError {
                Text(appleError)
                    .font(AppTheme.caption(10))
                    .foregroundStyle(AppTheme.warning)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Text("Apple ne transmet le prénom, le nom et l’e-mail qu’à la première autorisation. SparkTrack les conserve uniquement sur cet iPhone. La connexion Apple exige la capacité « Sign in with Apple » dans le profil de provisionnement utilisé pour signer l’app.")
                .font(AppTheme.caption(9))
                .foregroundStyle(AppTheme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .glassCard()
    }

    // MARK: Champs

    private var fieldsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "Identité", subtitle: "Aucune valeur n’est préremplie")

            HStack(spacing: 10) {
                field("Prénom", text: $draft.givenName, placeholder: "[Prénom]")
                field("Nom", text: $draft.familyName, placeholder: "[Nom]")
            }
            field("Adresse e-mail", text: $draft.email, placeholder: "[adresse@exemple.com]", keyboard: .emailAddress)
            field("Date de naissance", text: $draft.birthDate, placeholder: "[JJ/MM/AAAA]")
            field("Ville / Pays", text: $draft.location, placeholder: "[Ville / Pays]")
            HStack(spacing: 10) {
                field("Poids", text: $draft.weight, placeholder: "[XX kg]", keyboard: .decimalPad)
                field("Taille", text: $draft.height, placeholder: "[XXX cm]", keyboard: .decimalPad)
            }
            HStack(spacing: 10) {
                field("Groupe sanguin", text: $draft.bloodGroup, placeholder: "[Groupe sanguin]")
                field("Phototype", text: $draft.skinType, placeholder: "[Type X]")
            }
            field("IMC", text: $draft.imc, placeholder: "[XX.X]", keyboard: .decimalPad)

            Text("Ces champs restent vides tant que vous ne les renseignez pas. Ils ne sont jamais envoyés à un serveur.")
                .font(AppTheme.caption(10))
                .foregroundStyle(AppTheme.textTertiary)
        }
        .glassCard()
    }

    private func field(
        _ label: String,
        text: Binding<String>,
        placeholder: String,
        keyboard: UIKeyboardType = .default
    ) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(AppTheme.caption(10))
                .foregroundStyle(AppTheme.textTertiary)
            TextField(placeholder, text: text)
                .font(AppTheme.body(14))
                .foregroundStyle(AppTheme.textPrimary)
                .keyboardType(keyboard)
                .textInputAutocapitalization(keyboard == .emailAddress ? .never : .words)
                .autocorrectionDisabled(keyboard == .emailAddress)
                .padding(.horizontal, 11)
                .padding(.vertical, 9)
                .background {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(AppTheme.surfaceSubtle)
                        .overlay {
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .strokeBorder(AppTheme.borderSubtle, lineWidth: 1)
                        }
                }
        }
    }

    // MARK: Apparence

    private var appearanceCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "Apparence", subtitle: "Liquid Glass clair ou sombre")

            HStack(spacing: 8) {
                ForEach(AppearanceMode.allCases) { mode in
                    Button {
                        store.setAppearance(mode)
                        Haptics.selection()
                    } label: {
                        VStack(spacing: 5) {
                            Image(systemName: mode.icon)
                                .font(.system(size: 15, weight: .semibold))
                            Text(mode.label)
                                .font(AppTheme.caption(10))
                        }
                        .foregroundStyle(store.appearance == mode ? .white : AppTheme.textSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background {
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(
                                    store.appearance == mode
                                        ? AnyShapeStyle(AppTheme.brandGradientHorizontal)
                                        : AnyShapeStyle(AppTheme.surfaceSubtle)
                                )
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .glassCard()
    }

    // MARK: Apple Santé

    private var healthCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "Apple Santé", subtitle: "Autorisations & synchronisation")

            HStack(spacing: 10) {
                IconBubble(
                    icon: store.healthAvailable ? "heart.text.square.fill" : "heart.slash.fill",
                    accent: .rose,
                    size: 36
                )
                VStack(alignment: .leading, spacing: 1) {
                    Text(store.healthAvailable ? "HealthKit disponible" : "HealthKit indisponible")
                        .font(AppTheme.headline(13))
                        .foregroundStyle(AppTheme.textPrimary)
                    Text(store.healthAuthorized
                         ? "\(store.readings.values.filter(\.hasValue).count) métriques lues"
                         : (store.healthAuthRequested ? "Autorisation demandée" : "Pas encore connecté"))
                        .font(AppTheme.caption(10))
                        .foregroundStyle(AppTheme.textTertiary)
                }
                Spacer()
                Button {
                    Task { await store.requestHealthAccess() }
                } label: {
                    Text(store.healthAuthorized ? "Actualiser" : "Connecter")
                        .font(AppTheme.caption(11))
                }
                .buttonStyle(GlassButtonStyle(filled: true))
                .disabled(!store.healthAvailable)
            }

            Text("SparkTrack n’affiche jamais de valeurs d’exemple : une métrique sans échantillon autorisé reste à « Aucune donnée ».")
                .font(AppTheme.caption(9))
                .foregroundStyle(AppTheme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .glassCard()
    }

    // MARK: Données locales

    private var dataCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "Données locales", subtitle: "Journal, mesures et profil")

            HStack(spacing: 8) {
                dataTile(value: "\(store.nutrition.meals.count)", label: "repas", accent: .green)
                dataTile(value: "\(store.workouts.count)", label: "séances", accent: .orange)
                dataTile(value: "\(store.symptoms.count)", label: "symptômes", accent: .rose)
                dataTile(value: "\(store.manualReadings.values.reduce(0) { $0 + $1.count })", label: "mesures", accent: .sky)
            }

            Button(role: .destructive) {
                showDeleteConfirmation = true
            } label: {
                Label("Effacer toutes les données", systemImage: "trash")
                    .font(AppTheme.caption(12))
                    .foregroundStyle(Color(hex: "#fb7185"))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background {
                        RoundedRectangle(cornerRadius: 13, style: .continuous)
                            .fill(Color(hex: "#fb7185").opacity(0.10))
                    }
            }
            .buttonStyle(.plain)
        }
        .glassCard()
    }

    private func dataTile(value: String, label: String, accent: AccentToken) -> some View {
        VStack(spacing: 1) {
            Text(value)
                .font(AppTheme.number(17))
                .foregroundStyle(AppTheme.textPrimary)
            Text(label)
                .font(AppTheme.caption(9))
                .foregroundStyle(AppTheme.textTertiary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 9)
        .background {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(accent.color.opacity(0.10))
        }
    }

    private var aboutCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("SparkTrack")
                    .font(AppTheme.headline(13))
                    .foregroundStyle(AppTheme.textPrimary)
                Spacer()
                Text("1.0 • iOS 17+")
                    .font(AppTheme.caption(10))
                    .foregroundStyle(AppTheme.textTertiary)
            }
            Text("Suivi santé et nutrition inspiré d’Apple Santé. Les scores (récupération, sommeil, effort) sont des estimations locales calculées uniquement à partir de vos données et ne constituent pas un avis médical.")
                .font(AppTheme.caption(10))
                .foregroundStyle(AppTheme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
            Text("HealthKit™ et Apple Santé sont des marques d’Apple Inc. SparkTrack n’est pas affilié à Apple.")
                .font(AppTheme.caption(9))
                .foregroundStyle(AppTheme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .glassCard(radius: 18, padding: 14)
    }
}

// MARK: - Permissions

struct PermissionsView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    private var readableCount: Int {
        HealthCatalog.allMetrics.filter { $0.hkIdentifier != nil && $0.kind != .clinical }.count
    }

    private var writableCount: Int {
        HealthCatalog.allMetrics.filter { $0.isWritable && $0.kind != .clinical }.count
    }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    hero
                    healthKitCard
                    cameraCard
                    categoriesCard
                    provisioningCard
                }
                .padding(.horizontal, 18)
                .padding(.top, 8)
                .padding(.bottom, 30)
            }
            .background(LiquidBackground(accent: .rose).ignoresSafeArea())
            .navigationTitle("Autorisations")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fermer") { dismiss() }
                        .foregroundStyle(AppTheme.textSecondary)
                }
            }
        }
    }

    private var hero: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 11) {
                IconBubble(icon: "lock.shield.fill", accent: .rose, size: 44)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Vos données restent les vôtres")
                        .font(AppTheme.title(17))
                        .foregroundStyle(AppTheme.textPrimary)
                    Text("Aucun serveur, aucun compte SparkTrack, aucun traqueur.")
                        .font(AppTheme.caption(11))
                        .foregroundStyle(AppTheme.textTertiary)
                }
            }
            Text("SparkTrack stocke son journal dans le dossier Application Support de l’app. HealthKit fournit uniquement les échantillons que vous autorisez explicitement.")
                .font(AppTheme.caption(11))
                .foregroundStyle(AppTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .glassCard(tint: Color(hex: "#fb7185"))
    }

    private var healthKitCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                IconBubble(icon: "heart.text.square.fill", accent: .rose, size: 36)
                VStack(alignment: .leading, spacing: 1) {
                    Text("Apple Santé")
                        .font(AppTheme.headline(14))
                        .foregroundStyle(AppTheme.textPrimary)
                    Text(store.healthAvailable ? "Disponible sur cet appareil" : "Non disponible sur cet appareil")
                        .font(AppTheme.caption(10))
                        .foregroundStyle(AppTheme.textTertiary)
                }
                Spacer()
                Text(store.healthAuthorized ? "Connecté" : "Non connecté")
                    .font(AppTheme.caption(10))
                    .foregroundStyle(store.healthAuthorized ? Color(hex: "#34d399") : AppTheme.textTertiary)
            }

            HStack(spacing: 8) {
                permissionStat(value: "\(readableCount)", label: "types lus", accent: .sky)
                permissionStat(value: "\(writableCount)", label: "types écrits", accent: .mint)
                permissionStat(value: "40", label: "nutriments", accent: .green)
                permissionStat(value: "\(WorkoutCatalog.all.count)", label: "sports", accent: .orange)
            }

            Button {
                Task { await store.requestHealthAccess() }
            } label: {
                Label(
                    store.healthAuthRequested ? "Actualiser les autorisations" : "Demander l’accès HealthKit",
                    systemImage: "heart.fill"
                )
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(GlassButtonStyle(filled: true))
            .disabled(!store.healthAvailable)
            .opacity(store.healthAvailable ? 1 : 0.5)

            if let error = store.lastHealthError {
                Text(error)
                    .font(AppTheme.caption(10))
                    .foregroundStyle(AppTheme.warning)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .glassCard()
    }

    private func permissionStat(value: String, label: String, accent: AccentToken) -> some View {
        VStack(spacing: 1) {
            Text(value)
                .font(AppTheme.number(16))
                .foregroundStyle(AppTheme.textPrimary)
            Text(label)
                .font(AppTheme.caption(8))
                .foregroundStyle(AppTheme.textTertiary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(accent.color.opacity(0.10))
        }
    }

    private var cameraCard: some View {
        HStack(spacing: 11) {
            IconBubble(icon: "camera.fill", accent: .sky, size: 36)
            VStack(alignment: .leading, spacing: 1) {
                Text("Caméra")
                    .font(AppTheme.headline(13))
                    .foregroundStyle(AppTheme.textPrimary)
                Text("Utilisée uniquement pour scanner un code-barres. Aucune photo n’est enregistrée.")
                    .font(AppTheme.caption(10))
                    .foregroundStyle(AppTheme.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .glassCard(radius: 18, padding: 14)
    }

    private var categoriesCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "Catégories demandées", subtitle: "Les dossiers cliniques sont exclus")

            ForEach(HealthCatalog.categories) { category in
                HStack(spacing: 9) {
                    Image(systemName: category.icon)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(category.accent.color)
                        .frame(width: 18)
                    Text(category.title)
                        .font(AppTheme.body(12))
                        .foregroundStyle(AppTheme.textPrimary)
                        .lineLimit(1)
                    Spacer()
                    Text("\(category.metrics.filter { $0.hkIdentifier != nil && $0.kind != .clinical }.count)")
                        .font(AppTheme.caption(10))
                        .foregroundStyle(AppTheme.textTertiary)
                }
                .padding(.vertical, 4)
            }
        }
        .glassCard()
    }

    private var provisioningCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 11))
                    .foregroundStyle(AppTheme.warning)
                Text("Sideloading & provisioning")
                    .font(AppTheme.caption(11))
                    .foregroundStyle(AppTheme.textSecondary)
            }
            Text("HealthKit exige l’entitlement com.apple.developer.healthkit et un profil de provisionnement compatible. Un .ipa non signé doit être re-signé (AltStore, Sideloadly, Xcode) avec un compte autorisant HealthKit. Les dossiers cliniques ajoutent l’entitlement Health Records. Sans cela, l’app reste pleinement utilisable en saisie locale et affiche « Aucune donnée » au lieu de planter.")
                .font(AppTheme.caption(10))
                .foregroundStyle(AppTheme.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .glassCard(radius: 18, padding: 14)
    }
}
