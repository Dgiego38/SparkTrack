# SparkTrack

Application iOS **SwiftUI + HealthKit** de suivi santé, sommeil, activité et nutrition, inspirée de l'esthétique **Liquid Glass / Bevel / Apple Santé** de la maquette `SparkTrack.html`.

- 4 onglets : **Accueil**, **Explorer**, **Nutrition**, **Santé** + bouton central **+** (ajout rapide).
- 11 catégories de santé, ~200 métriques, 84 disciplines sportives, 40 nutriments, 3 modes nutritionnels.
- Journal local des repas, séances, symptômes, hygiène, traitements et mesures manuelles.
- Aucune donnée personnelle réelle codée en dur : uniquement des espaces réservés éditables (`[Prénom Nom]`, `[JJ/MM/AAAA]`, `[XX kg]`, `[XXX cm]`, `[Groupe sanguin]`, …).
- Aucun serveur, aucun compte, aucun traqueur. Les données restent sur l'iPhone (Application Support) et dans Apple Santé lorsque vous l'autorisez.

> SparkTrack est un projet de démonstration. Les scores (récupération, sommeil, effort) sont des estimations locales et **ne constituent pas un avis médical**.

---

## 1. Prérequis

| Outil | Usage |
| --- | --- |
| macOS + Xcode 16 ou plus récent | Compilation locale / signatures (SDK iOS 18+ pour `HKStateOfMind`) |
| [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`) | Génère `SparkTrack.xcodeproj` depuis `project.yml` |
| Compte GitHub | Exécution de la CI et récupération de l'`.ipa` |
| iPhone sous iOS 17+ | Installation via sideloading |
| Sideloadly, AltStore ou Xcode | Ré-signature de l'`.ipa` non signé |

Le projet **ne contient pas** de `.xcodeproj` versionné : il est régénéré à partir de `project.yml`, ce qui évite les conflits de projet et permet à GitHub Actions de compiler sans configuration locale.

---

## 2. Ouvrir et compiler dans VS Code (Windows, Linux ou macOS)

1. Installer [VS Code](https://code.visualstudio.com/) et l'extension **Swift** (`swiftlang.swift-vscode`).
2. Ouvrir le dossier du projet :

   ```bash
   git clone https://github.com/Dgiego38/SparkTrack.git
   cd SparkTrack
   code .
   ```

3. Vérifier la structure :

   ```text
   SparkTrack/
   ├── .github/workflows/build-ipa.yml   # CI : archive + .ipa non signé
   ├── project.yml                       # configuration XcodeGen
   ├── SparkTrack/
   │   ├── App/                          # point d'entrée + navigation
   │   ├── Design/                       # thème Liquid Glass, jauges, composants
   │   ├── HealthKit/                    # HealthKitManager (lectures/écritures)
   │   ├── Models/                       # profil, journaux, catalogue santé, nutrition
   │   ├── Resources/Assets.xcassets     # icône + couleur d'accent
   │   ├── Store/                        # AppStore + persistance JSON
   │   ├── Utilities/                    # formatage FR
   │   ├── Views/                        # tous les écrans SwiftUI
   │   ├── Info.plist                    # permissions FR
   │   └── SparkTrack.entitlements       # entitlement HealthKit
   └── README.md
   ```

4. La compilation iOS réelle nécessite **Xcode sur macOS** (Windows ne peut pas produire d'app iOS). Sur macOS :

   ```bash
   brew install xcodegen
   xcodegen generate
   open SparkTrack.xcodeproj
   ```

   Choisir un simulateur iPhone, puis **Run** (⌘R). Pour un appareil physique, sélectionner votre équipe dans **Signing & Capabilities**.

5. Sur Windows, la validation possible se limite à la syntaxe Swift :

   ```powershell
   swiftc -parse (Get-ChildItem -Recurse -Filter *.swift SparkTrack | ForEach-Object FullName)
   ```

   La compilation complète est déléguée à la CI macOS.

---

## 3. Publier sur GitHub

Le dépôt cible est **https://github.com/Dgiego38/SparkTrack.git**.

```bash
git init
git add .
git commit -m "SparkTrack: app SwiftUI + HealthKit + CI IPA"
git branch -M main
git remote add origin https://github.com/Dgiego38/SparkTrack.git
git push -u origin main
```

Si le dépôt distant existe déjà avec un README, utilisez :

```bash
git pull --rebase origin main
git push -u origin main
```

---

## 4. Récupérer l'`.ipa` depuis GitHub Actions

1. Ouvrir l'onglet **Actions** du dépôt.
2. Sélectionner le workflow **Build unsigned IPA** (dernier run sur `main`, ou lancer **Run workflow**).
3. Attendre la fin du job `Archive & package SparkTrack.ipa` (environ 5 à 12 minutes).
4. En bas de la page du run, télécharger l'artefact **`SparkTrack-unsigned-ipa`**.
5. Décompresser l'artefact. Il contient :
   - `SparkTrack-unsigned.ipa` — l'application non signée (`Payload/SparkTrack.app`) ;
   - `SparkTrack-unsigned.ipa.sha256` — empreinte de vérification ;
   - `SparkTrack.entitlements` — entitlements HealthKit à réutiliser lors de la ré-signature.

L'`.ipa` est **non signé** : iOS refuse de l'installer tel quel. Il doit être re-signé avec **votre** certificat et **votre** profil de provisionnement.

---

## 5. Installer sur iPhone (sideloading)

### Option A — Sideloadly (Windows / macOS)

1. Télécharger [Sideloadly](https://sideloadly.io/).
2. Brancher l'iPhone, faire confiance à l'ordinateur.
3. Glisser `SparkTrack-unsigned.ipa` dans Sideloadly.
4. Saisir son Apple ID (un compte gratuit suffit pour les fonctions de base, voir limites ci-dessous).
5. Cliquer sur **Start**. Puis sur l'iPhone : **Réglages → Général → VPN et gestion de l'appareil → Faire confiance**.
6. Activer le **Mode développeur** si iOS le demande (**Réglages → Confidentialité et sécurité → Mode développeur**).

### Option B — AltStore / SideStore

1. Installer AltStore sur l'iPhone et sur l'ordinateur.
2. Dans AltStore : **My Apps → + →** sélectionner `SparkTrack-unsigned.ipa`.
3. AltStore re-signe avec le certificat du compte configuré.

### Option C — Xcode (macOS, recommandé pour HealthKit)

1. `xcodegen generate && open SparkTrack.xcodeproj`.
2. Cible **SparkTrack → Signing & Capabilities** : choisir votre équipe, vérifier que **HealthKit** est bien présent.
3. Brancher l'iPhone et lancer **Run**.

> Un compte Apple gratuit impose une limite de 3 apps et une re-signature tous les 7 jours. Un compte **Apple Developer Program** (payant) est recommandé, surtout pour HealthKit.

---

## 6. HealthKit : ce qui fonctionne vraiment

L'app est conçue pour **ne jamais planter** si HealthKit est absent ou refusé :

- `HKHealthStore.isHealthDataAvailable()` est vérifié avant toute opération ;
- toutes les lectures utilisent `guard let` / `if let` et des identifiants `String` (`HKQuantityTypeIdentifier(rawValue:)`, …) ;
- les types indisponibles affichent **« Non disponible »** ou **« Aucune donnée »** ;
- un **mode aperçu** fournit des valeurs d'exemple clairement identifiées (`Aperçu` vs `Apple Santé`).

### Autorisations demandées

- **Lecture** : activité, cœur, sommeil, respiratoire, oxygène, température, nutrition, symptômes, cycle, audition, etc.
- **Écriture** : repas/boissons, séances, symptômes, lavage des mains, brossage des dents, certaines mesures.
- **Dossiers cliniques** : volontairement **exclus** de la demande globale (entitlement `com.apple.developer.healthkit.access` spécifique requis). Ils s'affichent comme non disponibles.

### Limites importantes

- HealthKit exige l'entitlement **`com.apple.developer.healthkit`** et un **profil de provisionnement compatible**. Un `.ipa` non signé doit être re-signé avec un profil qui inclut cet entitlement.
- Un **compte Apple gratuit** peut suffire pour installer l'app, mais **pas toujours** pour HealthKit : selon les cas, l'entitlement est refusé ou les données restent inaccessibles. L'app reste utilisable en saisie locale.
- Les **dossiers cliniques** (`HKClinicalType`) nécessitent un entitlement et une autorisation supplémentaires ; ils ne sont pas demandés ici.
- L'**ECG**, l'**audiogramme** et certains types récents ne sont pas disponibles sur tous les appareils : l'app les gère comme des données optionnelles.
- SparkTrack **ne contourne aucune restriction iOS** (pas de jailbreak, pas de signature falsifiée). La CI produit uniquement un binaire non signé, à re-signer légalement avec votre compte.

---

## 7. Fonctionnalités

### Accueil
- Score de récupération, de sommeil et d'effort (anneaux animés).
- VFC, fréquence cardiaque au repos, température du poignet, SpO₂, respiration.
- Sommeil détaillé (éveillé / paradoxal / léger / profond).
- Activité du jour : pas, énergie active, exercice, debout, distance, étages, lumière du jour.
- Cartes nutrition et raccourcis vers les catégories.

### Explorer
- Recherche dans les 11 catégories et ~200 métriques.
- Fiches détaillées avec graphiques, séries, unités, sources et saisie manuelle.

### Nutrition
- 3 profils nutritionnels (Équilibré / Performance / Low-carb) et 3 modes de saisie (scan code-barres, recherche, manuel).
- 40 nutriments : calories, macros, fibres, sucres, 13 vitamines, 14 minéraux, alcool.
- Eau, caféine, repas par moment de la journée.
- Recherche d'aliments, aliments personnalisés, produits scannés.
- Écriture dans Apple Santé (calories, macros, eau, caféine, micronutriments).

### Santé
- 11 catégories : Activité, Cœur, Sommeil, Corps, Nutrition, Respiration, Cycle, Symptômes, Audition, Santé mentale, Dossiers cliniques.
- Journal des symptômes (30+ symptômes, intensité 1–5).
- Hygiène & traitements : lavage des mains, brossage, médicaments, vitamines, insuline, alcool.
- Autorisations détaillées et état de synchronisation.

### Ajout rapide (+)
- Scanner un code-barres / QR (AVFoundation).
- Recherche alimentaire.
- Saisie manuelle d'une métrique.
- Séance de sport (84 disciplines).
- Symptôme.
- Hygiène / traitement.

---

## 8. Structure technique

- **SwiftUI**, cible **iOS 17.0**, `ObservableObject` + `@Published`.
- **XcodeGen** : `project.yml` décrit la cible, les sources, les entitlements et le schéma.
- **Persistance** : JSON dans `Application Support/SparkTrack/sparktrack-state.json`.
- **HealthKit** : `HealthKitManager` (classe `@unchecked Sendable`, lectures asynchrones) + cache de lectures par métrique.
- **Design system** : `Theme.swift`, `Gauges.swift`, `GlassComponents.swift` (verre dépoli, bordures lumineuses, orbes, animations).
- **CI** : `.github/workflows/build-ipa.yml` (`macos-latest`, XcodeGen, `xcodebuild archive`, `Payload/SparkTrack.app` → `.ipa`).

### Identifiants

- Bundle : `com.dgiego.sparktrack`
- Entitlement : `com.apple.developer.healthkit`
- Deployment target : iOS 17.0

Pour changer le bundle ID, modifier `PRODUCT_BUNDLE_IDENTIFIER` dans `project.yml` et `com.dgiego.sparktrack` dans le profil de provisionnement.

---

## 9. Dépannage

| Problème | Cause probable | Solution |
| --- | --- | --- |
| `xcodegen: command not found` | XcodeGen absent | `brew install xcodegen` |
| Archive OK mais pas d'`.ipa` | Chemin `Payload` incorrect | Vérifier l'étape « Package Payload » dans les logs |
| « App non signée » à l'installation | `.ipa` brut de la CI | Re-signer avec Sideloadly / AltStore / Xcode |
| HealthKit « Non disponible » | Entitlement ou profil absent | Utiliser un profil avec HealthKit, ou rester en saisie locale |
| Données Apple Santé vides | Autorisations refusées | Réglages → Santé → Accès et appareils → SparkTrack |
| Icône manquante | `Assets.xcassets` non inclus | Vérifier `project.yml` → `resources` |

---

## 10. Licence et marques

Projet de démonstration personnel. **HealthKit™** et **Apple Santé** sont des marques d'Apple Inc. SparkTrack n'est pas affilié à Apple.

Aucune donnée de santé réelle n'est incluse dans le dépôt. Les valeurs affichées par défaut sont des exemples explicitement marqués **Aperçu**.
