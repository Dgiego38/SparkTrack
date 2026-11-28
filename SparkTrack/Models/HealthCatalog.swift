import Foundation

// MARK: - Types de métriques

enum MetricKind: String, Codable {
    case quantity
    case category
    case characteristic
    case workout
    case electrocardiogram
    case audiogram
    case clinical
    case stateOfMind
    case manual

    var label: String {
        switch self {
        case .quantity: return "Quantité"
        case .category: return "Catégorie"
        case .characteristic: return "Caractéristique"
        case .workout: return "Activité"
        case .electrocardiogram: return "ECG"
        case .audiogram: return "Audiogramme"
        case .clinical: return "Dossier clinique"
        case .stateOfMind: return "État d’esprit"
        case .manual: return "Saisie locale"
        }
    }
}

enum MetricAggregation: String, Codable {
    case latest
    case sum
    case average
}

enum CategoryStyle: String, Codable {
    case generic
    case severity
    case sleep
    case menstrualFlow
    case cervicalMucus
    case testResult
    case duration
    case event
    case standHour
}

// MARK: - Définition d'une métrique

struct MetricDefinition: Identifiable, Hashable {
    let id: String
    let name: String
    let group: String
    let kind: MetricKind
    let hkIdentifier: String?
    let unit: String?
    let aggregation: MetricAggregation
    let symbol: String
    let note: String?
    let isWritable: Bool
    let categoryStyle: CategoryStyle

    init(
        id: String,
        name: String,
        group: String,
        kind: MetricKind,
        hkIdentifier: String? = nil,
        unit: String? = nil,
        aggregation: MetricAggregation = .latest,
        symbol: String = "waveform.path.ecg",
        note: String? = nil,
        isWritable: Bool = false,
        categoryStyle: CategoryStyle = .generic
    ) {
        self.id = id
        self.name = name
        self.group = group
        self.kind = kind
        self.hkIdentifier = hkIdentifier
        self.unit = unit
        self.aggregation = aggregation
        self.symbol = symbol
        self.note = note
        self.isWritable = isWritable
        self.categoryStyle = categoryStyle
    }

    var isManualOnly: Bool {
        kind == .manual || hkIdentifier == nil
    }
}

struct MetricGroup: Identifiable, Hashable {
    let id: String
    let name: String
    let metrics: [MetricDefinition]
}

struct HealthCategory: Identifiable, Hashable {
    let id: String
    let title: String
    let shortTitle: String
    let icon: String
    let badge: String
    let accent: AccentToken
    let groups: [MetricGroup]

    var metrics: [MetricDefinition] {
        groups.flatMap(\.metrics)
    }

    func replacingGroups(_ groups: [MetricGroup]) -> HealthCategory {
        HealthCategory(
            id: id,
            title: title,
            shortTitle: shortTitle,
            icon: icon,
            badge: badge,
            accent: accent,
            groups: groups
        )
    }
}

// MARK: - Catalogue santé complet

enum HealthCatalog {
    // MARK: Constructeurs

    private static func q(
        _ id: String,
        _ name: String,
        _ group: String,
        _ unit: String,
        hk: String,
        aggregation: MetricAggregation = .latest,
        symbol: String = "waveform.path.ecg",
        writable: Bool = false,
        note: String? = nil
    ) -> MetricDefinition {
        MetricDefinition(
            id: id, name: name, group: group, kind: .quantity,
            hkIdentifier: hk, unit: unit, aggregation: aggregation,
            symbol: symbol, note: note, isWritable: writable
        )
    }

    private static func cat(
        _ id: String,
        _ name: String,
        _ group: String,
        hk: String,
        style: CategoryStyle = .generic,
        symbol: String = "list.bullet.clipboard",
        writable: Bool = true,
        note: String? = nil
    ) -> MetricDefinition {
        MetricDefinition(
            id: id, name: name, group: group, kind: .category,
            hkIdentifier: hk, symbol: symbol,
            note: note, isWritable: writable, categoryStyle: style
        )
    }

    private static func characteristic(
        _ id: String,
        _ name: String,
        _ group: String,
        hk: String,
        symbol: String = "person.text.rectangle"
    ) -> MetricDefinition {
        MetricDefinition(
            id: id, name: name, group: group, kind: .characteristic,
            hkIdentifier: hk, symbol: symbol,
            note: "Caractéristique en lecture seule dans Apple Santé."
        )
    }

    private static func special(
        _ id: String,
        _ name: String,
        _ group: String,
        kind: MetricKind,
        hk: String? = nil,
        symbol: String,
        note: String? = nil,
        writable: Bool = false
    ) -> MetricDefinition {
        MetricDefinition(
            id: id, name: name, group: group, kind: kind,
            hkIdentifier: hk, symbol: symbol,
            note: note, isWritable: writable
        )
    }

    // MARK: 1. Activité & Sport

    static let activity = HealthCategory(
        id: "activity",
        title: "Activité & Sport",
        shortTitle: "Activité",
        icon: "figure.run",
        badge: "35+ métriques • 84 disciplines",
        accent: .orange,
        groups: [
            MetricGroup(id: "activity.daily", name: "Mouvement quotidien", metrics: [
                q("steps", "Pas", "Mouvement quotidien", "pas", hk: "HKQuantityTypeIdentifierStepCount", aggregation: .sum, symbol: "figure.walk"),
                q("walkingRunningDistance", "Distance marche + course", "Mouvement quotidien", "km", hk: "HKQuantityTypeIdentifierDistanceWalkingRunning", aggregation: .sum, symbol: "figure.walk"),
                q("flightsClimbed", "Étages montés", "Mouvement quotidien", "étages", hk: "HKQuantityTypeIdentifierFlightsClimbed", aggregation: .sum, symbol: "stairs"),
                q("exerciseMinutes", "Minutes « M’entraîner »", "Mouvement quotidien", "min", hk: "HKQuantityTypeIdentifierAppleExerciseTime", aggregation: .sum, symbol: "figure.run"),
                q("standMinutes", "Temps passé debout", "Mouvement quotidien", "min", hk: "HKQuantityTypeIdentifierAppleStandTime", aggregation: .sum, symbol: "figure.stand"),
                cat("standHours", "Heures « Me lever »", "Mouvement quotidien", hk: "HKCategoryTypeIdentifierAppleStandHour", style: .standHour, symbol: "figure.stand", writable: false),
                q("physicalEffort", "Effort physique", "Mouvement quotidien", "kcal/h/kg", hk: "HKQuantityTypeIdentifierPhysicalEffort", aggregation: .average, symbol: "bolt.fill")
            ]),
            MetricGroup(id: "activity.energy", name: "Énergie", metrics: [
                q("activeEnergy", "Énergie en activité", "Énergie", "kcal", hk: "HKQuantityTypeIdentifierActiveEnergyBurned", aggregation: .sum, symbol: "flame.fill"),
                q("basalEnergy", "Énergie au repos (métabolisme de base)", "Énergie", "kcal", hk: "HKQuantityTypeIdentifierBasalEnergyBurned", aggregation: .sum, symbol: "bed.double.fill"),
                q("moveMinutes", "Minutes de mouvement", "Énergie", "min", hk: "HKQuantityTypeIdentifierAppleMoveTime", aggregation: .sum, symbol: "figure.walk.motion")
            ]),
            MetricGroup(id: "activity.running", name: "Course & marche", metrics: [
                q("runningSpeed", "Vitesse de course", "Course & marche", "km/h", hk: "HKQuantityTypeIdentifierRunningSpeed", symbol: "figure.run"),
                q("runningPower", "Puissance en course", "Course & marche", "W", hk: "HKQuantityTypeIdentifierRunningPower", symbol: "bolt.fill"),
                q("runningStrideLength", "Longueur de foulée", "Course & marche", "m", hk: "HKQuantityTypeIdentifierRunningStrideLength", symbol: "figure.run"),
                q("runningGroundContactTime", "Temps de contact au sol", "Course & marche", "ms", hk: "HKQuantityTypeIdentifierRunningGroundContactTime", symbol: "timer"),
                q("runningVerticalOscillation", "Oscillation verticale", "Course & marche", "cm", hk: "HKQuantityTypeIdentifierRunningVerticalOscillation", symbol: "arrow.up.and.down"),
                q("walkingSpeed", "Vitesse de marche", "Course & marche", "km/h", hk: "HKQuantityTypeIdentifierWalkingSpeed", symbol: "figure.walk"),
                q("walkingStepLength", "Longueur des pas", "Course & marche", "cm", hk: "HKQuantityTypeIdentifierWalkingStepLength", symbol: "figure.walk")
            ]),
            MetricGroup(id: "activity.cycling", name: "Cyclisme", metrics: [
                q("cyclingDistance", "Distance à vélo", "Cyclisme", "km", hk: "HKQuantityTypeIdentifierDistanceCycling", aggregation: .sum, symbol: "bicycle"),
                q("cyclingSpeed", "Vitesse à vélo", "Cyclisme", "km/h", hk: "HKQuantityTypeIdentifierCyclingSpeed", symbol: "bicycle"),
                q("cyclingCadence", "Cadence", "Cyclisme", "rpm", hk: "HKQuantityTypeIdentifierCyclingCadence", symbol: "bicycle.circle"),
                q("cyclingPower", "Puissance", "Cyclisme", "W", hk: "HKQuantityTypeIdentifierCyclingPower", symbol: "bolt.fill"),
                q("cyclingFTP", "Seuil fonctionnel de puissance (FTP)", "Cyclisme", "W", hk: "HKQuantityTypeIdentifierCyclingFunctionalThresholdPower", symbol: "gauge.with.dots.needle.67percent")
            ]),
            MetricGroup(id: "activity.water", name: "Natation & sports d’eau", metrics: [
                q("swimmingDistance", "Distance de nage", "Natation & sports d’eau", "m", hk: "HKQuantityTypeIdentifierDistanceSwimming", aggregation: .sum, symbol: "figure.pool.swim"),
                q("swimmingStrokes", "Nombre de mouvements", "Natation & sports d’eau", "count", hk: "HKQuantityTypeIdentifierSwimmingStrokeCount", aggregation: .sum, symbol: "figure.pool.swim"),
                q("paddleDistance", "Distance en sports de pagaie", "Natation & sports d’eau", "km", hk: "HKQuantityTypeIdentifierDistancePaddleSports", aggregation: .sum, symbol: "figure.rower"),
                q("paddleSpeed", "Vitesse en sports de pagaie", "Natation & sports d’eau", "km/h", hk: "HKQuantityTypeIdentifierPaddleSportsSpeed", symbol: "figure.rower"),
                q("rowingSpeed", "Vitesse d’aviron", "Natation & sports d’eau", "km/h", hk: "HKQuantityTypeIdentifierRowingSpeed", symbol: "figure.rower"),
                q("rowingDistance", "Distance d’aviron", "Natation & sports d’eau", "km", hk: "HKQuantityTypeIdentifierDistanceRowing", aggregation: .sum, symbol: "figure.rower"),
                q("underwaterDepth", "Profondeur sous-marine", "Natation & sports d’eau", "m", hk: "HKQuantityTypeIdentifierUnderwaterDepth", symbol: "figure.open.water.swim"),
                q("waterTemperature", "Température de l’eau", "Natation & sports d’eau", "°C", hk: "HKQuantityTypeIdentifierWaterTemperature", symbol: "thermometer.medium")
            ]),
            MetricGroup(id: "activity.other", name: "Autres sports", metrics: [
                q("wheelchairDistance", "Distance en fauteuil roulant", "Autres sports", "km", hk: "HKQuantityTypeIdentifierDistanceWheelchair", aggregation: .sum, symbol: "figure.wheelchair"),
                q("pushCount", "Nombre de poussées", "Autres sports", "count", hk: "HKQuantityTypeIdentifierPushCount", aggregation: .sum, symbol: "figure.wheelchair"),
                q("snowDistance", "Distance en sports de glisse", "Autres sports", "km", hk: "HKQuantityTypeIdentifierDistanceDownhillSnowSports", aggregation: .sum, symbol: "figure.skiing.downhill"),
                q("crossCountrySkiingSpeed", "Vitesse en ski de fond", "Autres sports", "km/h", hk: "HKQuantityTypeIdentifierCrossCountrySkiingSpeed", symbol: "figure.cross.country.skiing"),
                q("workoutEffortScore", "Score d’effort d’entraînement", "Autres sports", "score", hk: "HKQuantityTypeIdentifierWorkoutEffortScore", symbol: "gauge.with.dots.needle.50percent"),
                special("workouts", "Séances & disciplines", "Autres sports", kind: .workout, symbol: "figure.run.circle.fill", note: "Plus de 80 disciplines reconnues via HKWorkoutActivityType.")
            ])
        ]
    )

    // MARK: 2. Cœur

    static let heart = HealthCategory(
        id: "heart",
        title: "Cœur & Système cardiovasculaire",
        shortTitle: "Cœur",
        icon: "heart.fill",
        badge: "12 métriques",
        accent: .rose,
        groups: [
            MetricGroup(id: "heart.rate", name: "Fréquence", metrics: [
                q("heartRate", "Fréquence cardiaque instantanée", "Fréquence", "bpm", hk: "HKQuantityTypeIdentifierHeartRate", symbol: "heart.fill"),
                q("restingHeartRate", "Fréquence cardiaque au repos", "Fréquence", "bpm", hk: "HKQuantityTypeIdentifierRestingHeartRate", symbol: "heart.fill"),
                q("walkingHeartRateAverage", "Fréquence moyenne en marchant", "Fréquence", "bpm", hk: "HKQuantityTypeIdentifierWalkingHeartRateAverage", symbol: "figure.walk"),
                q("heartRateVariability", "Variabilité de la fréquence cardiaque (VFC)", "Fréquence", "ms", hk: "HKQuantityTypeIdentifierHeartRateVariabilitySDNN", symbol: "waveform.path.ecg"),
                q("heartRateRecovery", "Récupération cardiaque post-effort", "Fréquence", "bpm", hk: "HKQuantityTypeIdentifierHeartRateRecoveryOneMinute", symbol: "arrow.down.heart.fill")
            ]),
            MetricGroup(id: "heart.alerts", name: "Alertes & diagnostic", metrics: [
                cat("highHeartRateEvent", "Notifications de fréquence élevée", "Alertes & diagnostic", hk: "HKCategoryTypeIdentifierHighHeartRateEvent", style: .event, symbol: "heart.fill", writable: false),
                cat("lowHeartRateEvent", "Notifications de fréquence faible", "Alertes & diagnostic", hk: "HKCategoryTypeIdentifierLowHeartRateEvent", style: .event, symbol: "heart.slash.fill", writable: false),
                cat("irregularHeartbeatEvent", "Notifications d’arythmie", "Alertes & diagnostic", hk: "HKCategoryTypeIdentifierIrregularHeartbeatEvent", style: .event, symbol: "waveform.path.ecg.rectangle", writable: false),
                cat("hypertensionEvent", "Notifications d’hypertension", "Alertes & diagnostic", hk: "HKCategoryTypeIdentifierHypertensionEvent", style: .event, symbol: "drop.triangle.fill", writable: false),
                special("ecg", "Électrocardiogrammes (ECG)", "Alertes & diagnostic", kind: .electrocardiogram, hk: nil, symbol: "waveform.path.ecg.rectangle", note: "Nécessite une Apple Watch compatible et l’app ECG."),
                q("afibBurden", "Historique de fibrillation auriculaire (FA)", "Alertes & diagnostic", "%", hk: "HKQuantityTypeIdentifierAtrialFibrillationBurden", symbol: "waveform.path.ecg"),
                q("vo2Max", "VO₂ max (capacité aérobique)", "Alertes & diagnostic", "mL/kg/min", hk: "HKQuantityTypeIdentifierVO2Max", symbol: "lungs.fill")
            ])
        ]
    )

    // MARK: 3. Signes vitaux & analyses

    static let vitals = HealthCategory(
        id: "vitals",
        title: "Signes vitaux & Analyses médicales",
        shortTitle: "Signes vitaux",
        icon: "stethoscope",
        badge: "17 métriques",
        accent: .cyan,
        groups: [
            MetricGroup(id: "vitals.general", name: "Mesures générales", metrics: [
                q("bloodPressureSystolic", "Tension artérielle systolique", "Mesures générales", "mmHg", hk: "HKQuantityTypeIdentifierBloodPressureSystolic", symbol: "heart.text.square.fill", writable: true),
                q("bloodPressureDiastolic", "Tension artérielle diastolique", "Mesures générales", "mmHg", hk: "HKQuantityTypeIdentifierBloodPressureDiastolic", symbol: "heart.text.square.fill", writable: true),
                q("bloodGlucose", "Glycémie (taux de sucre)", "Mesures générales", "mg/dL", hk: "HKQuantityTypeIdentifierBloodGlucose", symbol: "drop.fill", writable: true),
                q("oxygenSaturation", "Taux d’oxygène dans le sang (SpO₂)", "Mesures générales", "%", hk: "HKQuantityTypeIdentifierOxygenSaturation", symbol: "lungs.fill", writable: true),
                q("bodyTemperature", "Température corporelle", "Mesures générales", "°C", hk: "HKQuantityTypeIdentifierBodyTemperature", symbol: "thermometer.medium", writable: true),
                q("wristTemperature", "Température au poignet (nocturne)", "Mesures générales", "°C", hk: "HKQuantityTypeIdentifierAppleSleepingWristTemperature", symbol: "thermometer.medium")
            ]),
            MetricGroup(id: "vitals.respiratory", name: "Respiration", metrics: [
                q("respiratoryRate", "Fréquence respiratoire", "Respiration", "count/min", hk: "HKQuantityTypeIdentifierRespiratoryRate", symbol: "lungs.fill", writable: true),
                q("peakExpiratoryFlow", "Débit expiratoire de pointe", "Respiration", "L/min", hk: "HKQuantityTypeIdentifierPeakExpiratoryFlowRate", symbol: "wind", writable: true),
                q("forcedVitalCapacity", "Capacité vitale forcée (CVF)", "Respiration", "L", hk: "HKQuantityTypeIdentifierForcedVitalCapacity", symbol: "lungs.fill", writable: true),
                q("forcedExpiratoryVolume", "Volume expiratoire maximal par seconde (VEMS)", "Respiration", "L", hk: "HKQuantityTypeIdentifierForcedExpiratoryVolume1", symbol: "lungs.fill", writable: true),
                q("inhalerUsage", "Utilisation d’inhalateur", "Respiration", "count", hk: "HKQuantityTypeIdentifierInhalerUsage", symbol: "inhaler.fill", writable: true)
            ]),
            MetricGroup(id: "vitals.clinical", name: "Analyses & soins", metrics: [
                special("labResults", "Résultats de laboratoire", "Analyses & soins", kind: .clinical, hk: "HKClinicalTypeIdentifierLabResultRecord", symbol: "testtube.2", note: "Nécessite l’entitlement Dossiers de santé et un profil de provisionnement compatible."),
                special("vaccinations", "Vaccinations", "Analyses & soins", kind: .clinical, hk: "HKClinicalTypeIdentifierVaccinationRecord", symbol: "syringe.fill", note: "Nécessite l’entitlement Dossiers de santé."),
                special("allergies", "Allergies", "Analyses & soins", kind: .clinical, hk: "HKClinicalTypeIdentifierAllergyRecord", symbol: "allergens", note: "Nécessite l’entitlement Dossiers de santé."),
                special("conditions", "Affections médicales", "Analyses & soins", kind: .clinical, hk: "HKClinicalTypeIdentifierConditionRecord", symbol: "bandage.fill", note: "Nécessite l’entitlement Dossiers de santé."),
                special("clinicalNotes", "Comptes rendus cliniques", "Analyses & soins", kind: .clinical, hk: "HKClinicalTypeIdentifierClinicalNoteRecord", symbol: "doc.text.fill", note: "Nécessite l’entitlement Dossiers de santé."),
                q("electrodermalActivity", "Activité électrodermale", "Analyses & soins", "µS", hk: "HKQuantityTypeIdentifierElectrodermalActivity", symbol: "bolt.fill", writable: true)
            ])
        ]
    )

    // MARK: 4. Mobilité & équilibre

    static let mobility = HealthCategory(
        id: "mobility",
        title: "Mobilité & Équilibre",
        shortTitle: "Mobilité",
        icon: "figure.walk.motion",
        badge: "9 métriques",
        accent: .teal,
        groups: [
            MetricGroup(id: "mobility.gait", name: "Analyse de la marche", metrics: [
                q("walkingSpeedMobility", "Vitesse de marche", "Analyse de la marche", "km/h", hk: "HKQuantityTypeIdentifierWalkingSpeed", symbol: "figure.walk"),
                q("walkingStepLengthMobility", "Longueur des pas", "Analyse de la marche", "cm", hk: "HKQuantityTypeIdentifierWalkingStepLength", symbol: "figure.walk"),
                q("walkingAsymmetry", "Asymétrie de la marche", "Analyse de la marche", "%", hk: "HKQuantityTypeIdentifierWalkingAsymmetryPercentage", symbol: "figure.walk"),
                q("walkingDoubleSupport", "Temps de double appui", "Analyse de la marche", "%", hk: "HKQuantityTypeIdentifierWalkingDoubleSupportPercentage", symbol: "figure.walk"),
                q("walkingSteadiness", "Stabilité de la marche", "Analyse de la marche", "%", hk: "HKQuantityTypeIdentifierAppleWalkingSteadiness", symbol: "figure.stand"),
                cat("walkingSteadinessEvent", "Notifications de risque de chute", "Analyse de la marche", hk: "HKCategoryTypeIdentifierAppleWalkingSteadinessEvent", style: .event, symbol: "exclamationmark.triangle.fill", writable: false)
            ]),
            MetricGroup(id: "mobility.tests", name: "Tests", metrics: [
                q("sixMinuteWalk", "Distance au test de marche de 6 minutes", "Tests", "m", hk: "HKQuantityTypeIdentifierSixMinuteWalkTestDistance", symbol: "figure.walk"),
                q("stairAscentSpeed", "Vitesse en montant les escaliers", "Tests", "km/h", hk: "HKQuantityTypeIdentifierStairAscentSpeed", symbol: "stairs"),
                q("stairDescentSpeed", "Vitesse en descendant les escaliers", "Tests", "km/h", hk: "HKQuantityTypeIdentifierStairDescentSpeed", symbol: "stairs"),
                q("falls", "Nombre de chutes", "Tests", "count", hk: "HKQuantityTypeIdentifierNumberOfTimesFallen", symbol: "figure.fall")
            ])
        ]
    )

    // MARK: 5. Mensurations & profil biologique

    static let body = HealthCategory(
        id: "body",
        title: "Mensurations & Profil biologique",
        shortTitle: "Mensurations",
        icon: "ruler.fill",
        badge: "11 métriques",
        accent: .indigo,
        groups: [
            MetricGroup(id: "body.measures", name: "Mesures physiques", metrics: [
                q("bodyMass", "Poids", "Mesures physiques", "kg", hk: "HKQuantityTypeIdentifierBodyMass", symbol: "scalemass.fill", writable: true),
                q("height", "Taille", "Mesures physiques", "cm", hk: "HKQuantityTypeIdentifierHeight", symbol: "ruler.fill", writable: true),
                q("bmi", "Indice de masse corporelle (IMC)", "Mesures physiques", "count", hk: "HKQuantityTypeIdentifierBodyMassIndex", symbol: "figure.stand", writable: true),
                q("bodyFat", "Pourcentage de masse grasse", "Mesures physiques", "%", hk: "HKQuantityTypeIdentifierBodyFatPercentage", symbol: "figure.stand", writable: true),
                q("leanBodyMass", "Masse maigre", "Mesures physiques", "kg", hk: "HKQuantityTypeIdentifierLeanBodyMass", symbol: "figure.strengthtraining.traditional", writable: true),
                q("waistCircumference", "Tour de taille", "Mesures physiques", "cm", hk: "HKQuantityTypeIdentifierWaistCircumference", symbol: "ruler.fill", writable: true)
            ]),
            MetricGroup(id: "body.characteristics", name: "Caractéristiques fixes", metrics: [
                characteristic("dateOfBirth", "Date de naissance", "Caractéristiques fixes", hk: "HKCharacteristicTypeIdentifierDateOfBirth", symbol: "calendar"),
                characteristic("biologicalSex", "Sexe biologique", "Caractéristiques fixes", hk: "HKCharacteristicTypeIdentifierBiologicalSex", symbol: "person.fill"),
                characteristic("bloodType", "Groupe sanguin", "Caractéristiques fixes", hk: "HKCharacteristicTypeIdentifierBloodType", symbol: "drop.fill"),
                characteristic("fitzpatrick", "Phototype de peau (Fitzpatrick)", "Caractéristiques fixes", hk: "HKCharacteristicTypeIdentifierFitzpatrickSkinType", symbol: "sun.max.fill"),
                characteristic("wheelchairUse", "Utilisation d’un fauteuil roulant", "Caractéristiques fixes", hk: "HKCharacteristicTypeIdentifierWheelchairUse", symbol: "figure.wheelchair")
            ])
        ]
    )

    // MARK: 6. Sommeil & bien-être mental

    static let sleep = HealthCategory(
        id: "sleep",
        title: "Sommeil & Bien-être mental",
        shortTitle: "Sommeil",
        icon: "moon.stars.fill",
        badge: "15 métriques",
        accent: .purple,
        groups: [
            MetricGroup(id: "sleep.phases", name: "Sommeil", metrics: [
                cat("sleepTotal", "Durée totale de sommeil", "Sommeil", hk: "HKCategoryTypeIdentifierSleepAnalysis", style: .sleep, symbol: "bed.double.fill", writable: false),
                cat("sleepInBed", "Temps passé au lit", "Sommeil", hk: "HKCategoryTypeIdentifierSleepAnalysis", style: .sleep, symbol: "bed.double.fill", writable: false),
                cat("sleepDeep", "Sommeil profond", "Sommeil", hk: "HKCategoryTypeIdentifierSleepAnalysis", style: .sleep, symbol: "moon.zzz.fill", writable: false),
                cat("sleepREM", "Sommeil paradoxal (REM)", "Sommeil", hk: "HKCategoryTypeIdentifierSleepAnalysis", style: .sleep, symbol: "brain.head.profile", writable: false),
                cat("sleepLight", "Sommeil léger", "Sommeil", hk: "HKCategoryTypeIdentifierSleepAnalysis", style: .sleep, symbol: "moon.fill", writable: false),
                cat("sleepAwake", "Éveillé", "Sommeil", hk: "HKCategoryTypeIdentifierSleepAnalysis", style: .sleep, symbol: "eye.fill", writable: false),
                MetricDefinition(id: "sleepScore", name: "Score de sommeil", group: "Sommeil", kind: .manual, unit: "%", symbol: "chart.bar.fill", note: "Score calculé localement à partir de la durée et des phases."),
                cat("sleepApnea", "Notifications d’apnée du sommeil", "Sommeil", hk: "HKCategoryTypeIdentifierSleepApneaEvent", style: .event, symbol: "zzz", writable: false)
            ]),
            MetricGroup(id: "sleep.mental", name: "Mental & vision", metrics: [
                special("stateOfMind", "État d’esprit", "Mental & vision", kind: .stateOfMind, symbol: "face.smiling", note: "Lecture des états d’esprit enregistrés dans Apple Santé (iOS 17+)."),
                cat("mindfulMinutes", "Minutes de pleine conscience", "Mental & vision", hk: "HKCategoryTypeIdentifierMindfulSession", style: .duration, symbol: "figure.mind.and.body"),
                MetricDefinition(id: "gad7", name: "Anxiété (GAD-7)", group: "Mental & vision", kind: .manual, unit: "/21", symbol: "brain.head.profile", note: "Questionnaire clinique — score local de 0 à 21."),
                MetricDefinition(id: "phq9", name: "Dépression (PHQ-9)", group: "Mental & vision", kind: .manual, unit: "/27", symbol: "brain.head.profile", note: "Questionnaire clinique — score local de 0 à 27."),
                q("daylightTime", "Temps passé à la lumière du jour", "Mental & vision", "min", hk: "HKQuantityTypeIdentifierTimeInDaylight", aggregation: .sum, symbol: "sun.max.fill"),
                q("screenDistance", "Distance de l’écran", "Mental & vision", "cm", hk: "HKQuantityTypeIdentifierScreenDistance", symbol: "iphone.gen3"),
                special("visionPrescription", "Ordonnances ophtalmologiques", "Mental & vision", kind: .clinical, hk: "HKClinicalTypeIdentifierVisionPrescriptionRecord", symbol: "eyeglasses", note: "Nécessite l’entitlement Dossiers de santé.")
            ])
        ]
    )

    // MARK: 7. Audition & environnement

    static let hearing = HealthCategory(
        id: "hearing",
        title: "Audition & Environnement",
        shortTitle: "Audition",
        icon: "ear.fill",
        badge: "8 métriques",
        accent: .amber,
        groups: [
            MetricGroup(id: "hearing.sound", name: "Son", metrics: [
                q("headphoneAudioExposure", "Niveau sonore des écouteurs", "Son", "dB", hk: "HKQuantityTypeIdentifierHeadphoneAudioExposure", symbol: "headphones"),
                q("environmentalAudioExposure", "Niveau sonore ambiant", "Son", "dB", hk: "HKQuantityTypeIdentifierEnvironmentalAudioExposure", symbol: "speaker.wave.2.fill"),
                q("environmentalSoundReduction", "Réduction des sons forts", "Son", "dB", hk: "HKQuantityTypeIdentifierEnvironmentalSoundReduction", symbol: "speaker.slash.fill"),
                cat("audioExposureEvent", "Notifications de bruit", "Son", hk: "HKCategoryTypeIdentifierEnvironmentalAudioExposureEvent", style: .event, symbol: "bell.slash.fill", writable: false),
                cat("headphoneAudioExposureEvent", "Notifications écouteurs", "Son", hk: "HKCategoryTypeIdentifierHeadphoneAudioExposureEvent", style: .event, symbol: "headphones", writable: false),
                special("audiogram", "Audiogrammes (tests auditifs)", "Son", kind: .audiogram, symbol: "ear.and.waveform", note: "Lecture des audiogrammes HealthKit (iOS 13+).")
            ]),
            MetricGroup(id: "hearing.environment", name: "Environnement", metrics: [
                q("uvExposure", "Indice UV", "Environnement", "index", hk: "HKQuantityTypeIdentifierUVExposure", symbol: "sun.max.fill"),
                q("sunlightDuration", "Temps d’exposition au soleil", "Environnement", "min", hk: "HKQuantityTypeIdentifierTimeInDaylight", aggregation: .sum, symbol: "sun.max.fill")
            ])
        ]
    )

    // MARK: 8. Nutrition (40 métriques générées)

    static let nutrition: HealthCategory = {
        let groups = NutrientCategory.allCases.map { category -> MetricGroup in
            let metrics = NutrientCatalog.definitions(for: category).map { nutrient -> MetricDefinition in
                MetricDefinition(
                    id: "nutrient_\(nutrient.id)",
                    name: nutrient.name,
                    group: category.label,
                    kind: nutrient.hkIdentifier == nil ? .manual : .quantity,
                    hkIdentifier: nutrient.hkIdentifier,
                    unit: nutrient.unit,
                    aggregation: .sum,
                    symbol: nutrient.category.icon,
                    note: nutrient.note,
                    isWritable: nutrient.hkIdentifier != nil
                )
            }
            return MetricGroup(id: "nutrition.\(category.rawValue)", name: category.label, metrics: metrics)
        }
        return HealthCategory(
            id: "nutrition",
            title: "Nutrition & Hydratation",
            shortTitle: "Nutrition",
            icon: "fork.knife",
            badge: "40 métriques",
            accent: .green,
            groups: groups
        )
    }()

    // MARK: 9. Cycle & santé reproductive

    static let cycle = HealthCategory(
        id: "cycle",
        title: "Suivi de cycle & Santé reproductive",
        shortTitle: "Cycle",
        icon: "calendar.badge.clock",
        badge: "12 métriques",
        accent: .pink,
        groups: [
            MetricGroup(id: "cycle.cycle", name: "Cycle & fertilité", metrics: [
                cat("menstrualFlow", "Règles / flux menstruel", "Cycle & fertilité", hk: "HKCategoryTypeIdentifierMenstrualFlow", style: .menstrualFlow, symbol: "drop.fill"),
                cat("cervicalMucus", "Glaire cervicale", "Cycle & fertilité", hk: "HKCategoryTypeIdentifierCervicalMucusQuality", style: .cervicalMucus, symbol: "drop.circle.fill"),
                q("basalBodyTemperature", "Température basale", "Cycle & fertilité", "°C", hk: "HKQuantityTypeIdentifierBasalBodyTemperature", symbol: "thermometer.medium", writable: true),
                cat("ovulationTest", "Test d’ovulation", "Cycle & fertilité", hk: "HKCategoryTypeIdentifierOvulationTestResult", style: .testResult, symbol: "testtube.2"),
                cat("pregnancyTest", "Test de grossesse", "Cycle & fertilité", hk: "HKCategoryTypeIdentifierPregnancyTestResult", style: .testResult, symbol: "testtube.2"),
                cat("progesteroneTest", "Test de progestérone", "Cycle & fertilité", hk: "HKCategoryTypeIdentifierProgesteroneTestResult", style: .testResult, symbol: "testtube.2"),
                cat("intermenstrualBleeding", "Saignements intermenstruels", "Cycle & fertilité", hk: "HKCategoryTypeIdentifierIntermenstrualBleeding", style: .event, symbol: "drop.triangle.fill"),
                cat("sexualActivity", "Activité sexuelle", "Cycle & fertilité", hk: "HKCategoryTypeIdentifierSexualActivity", style: .event, symbol: "heart.circle.fill"),
                cat("pregnancy", "Suivi de grossesse", "Cycle & fertilité", hk: "HKCategoryTypeIdentifierPregnancy", style: .event, symbol: "figure.and.child.holdinghands"),
                cat("lactation", "Allaitement", "Cycle & fertilité", hk: "HKCategoryTypeIdentifierLactation", style: .event, symbol: "figure.and.child.holdinghands"),
                cat("contraceptive", "Contraception", "Cycle & fertilité", hk: "HKCategoryTypeIdentifierContraceptive", style: .event, symbol: "pills.fill"),
                cat("menopause", "Périménopause", "Cycle & fertilité", hk: "HKCategoryTypeIdentifierMenopause", style: .event, symbol: "thermometer.sun.fill")
            ])
        ]
    )

    // MARK: 10. Symptômes (34 suivis)

    static let symptoms = HealthCategory(
        id: "symptoms",
        title: "Symptômes",
        shortTitle: "Symptômes",
        icon: "cross.case.fill",
        badge: "34 suivis manuels",
        accent: .orange,
        groups: [
            MetricGroup(id: "symptoms.general", name: "Général & douleurs", metrics: [
                cat("symptom_fever", "Fièvre", "Général & douleurs", hk: "HKCategoryTypeIdentifierFever", style: .severity, symbol: "thermometer.high"),
                cat("symptom_fatigue", "Fatigue", "Général & douleurs", hk: "HKCategoryTypeIdentifierFatigue", style: .severity, symbol: "battery.25"),
                cat("symptom_chills", "Frissons", "Général & douleurs", hk: "HKCategoryTypeIdentifierChills", style: .severity, symbol: "snowflake"),
                cat("symptom_nightSweats", "Sueurs nocturnes", "Général & douleurs", hk: "HKCategoryTypeIdentifierNightSweats", style: .severity, symbol: "moon.fill"),
                cat("symptom_hotFlashes", "Bouffées de chaleur", "Général & douleurs", hk: "HKCategoryTypeIdentifierHotFlashes", style: .severity, symbol: "flame.fill"),
                cat("symptom_fainting", "Évanouissement", "Général & douleurs", hk: "HKCategoryTypeIdentifierFainting", style: .severity, symbol: "figure.fall"),
                cat("symptom_dizziness", "Vertiges", "Général & douleurs", hk: "HKCategoryTypeIdentifierDizziness", style: .severity, symbol: "rotate.3d"),
                cat("symptom_chestPain", "Douleurs thoraciques", "Général & douleurs", hk: "HKCategoryTypeIdentifierChestTightnessOrPain", style: .severity, symbol: "heart.slash.fill"),
                cat("symptom_lowerBackPain", "Douleurs lombaires", "Général & douleurs", hk: "HKCategoryTypeIdentifierLowerBackPain", style: .severity, symbol: "figure.walk"),
                cat("symptom_pelvicPain", "Douleurs pelviennes", "Général & douleurs", hk: "HKCategoryTypeIdentifierPelvicPain", style: .severity, symbol: "figure.stand"),
                cat("symptom_jointPain", "Douleurs articulaires", "Général & douleurs", hk: "HKCategoryTypeIdentifierJointPain", style: .severity, symbol: "figure.walk"),
                cat("symptom_bodyAche", "Courbatures", "Général & douleurs", hk: "HKCategoryTypeIdentifierGeneralizedBodyAche", style: .severity, symbol: "figure.strengthtraining.traditional"),
                cat("symptom_headache", "Maux de tête", "Général & douleurs", hk: "HKCategoryTypeIdentifierHeadache", style: .severity, symbol: "brain.head.profile")
            ]),
            MetricGroup(id: "symptoms.ent", name: "ORL & respiratoire", metrics: [
                cat("symptom_cough", "Toux", "ORL & respiratoire", hk: "HKCategoryTypeIdentifierCough", style: .severity, symbol: "mouth.fill"),
                cat("symptom_shortnessOfBreath", "Essoufflement", "ORL & respiratoire", hk: "HKCategoryTypeIdentifierShortnessOfBreath", style: .severity, symbol: "lungs.fill"),
                cat("symptom_wheezing", "Respiration sifflante", "ORL & respiratoire", hk: "HKCategoryTypeIdentifierWheezing", style: .severity, symbol: "wind"),
                cat("symptom_soreThroat", "Gorge irritée", "ORL & respiratoire", hk: "HKCategoryTypeIdentifierSoreThroat", style: .severity, symbol: "mouth.fill"),
                cat("symptom_nasalCongestion", "Congestion nasale", "ORL & respiratoire", hk: "HKCategoryTypeIdentifierNasalCongestion", style: .severity, symbol: "nose.fill"),
                cat("symptom_runnyNose", "Écoulement nasal", "ORL & respiratoire", hk: "HKCategoryTypeIdentifierRunnyNose", style: .severity, symbol: "nose.fill"),
                cat("symptom_lossOfSmell", "Perte d’odorat", "ORL & respiratoire", hk: "HKCategoryTypeIdentifierLossOfSmell", style: .severity, symbol: "nose.fill"),
                cat("symptom_lossOfTaste", "Perte de goût", "ORL & respiratoire", hk: "HKCategoryTypeIdentifierLossOfTaste", style: .severity, symbol: "fork.knife")
            ]),
            MetricGroup(id: "symptoms.digestive", name: "Digestif & autres", metrics: [
                cat("symptom_nausea", "Nausées", "Digestif & autres", hk: "HKCategoryTypeIdentifierNausea", style: .severity, symbol: "face.dashed"),
                cat("symptom_vomiting", "Vomissements", "Digestif & autres", hk: "HKCategoryTypeIdentifierVomiting", style: .severity, symbol: "face.dashed"),
                cat("symptom_diarrhea", "Diarrhée", "Digestif & autres", hk: "HKCategoryTypeIdentifierDiarrhea", style: .severity, symbol: "drop.fill"),
                cat("symptom_constipation", "Constipation", "Digestif & autres", hk: "HKCategoryTypeIdentifierConstipation", style: .severity, symbol: "circle.dashed"),
                cat("symptom_bloating", "Ballonnements", "Digestif & autres", hk: "HKCategoryTypeIdentifierBloating", style: .severity, symbol: "circle.fill"),
                cat("symptom_abdominalCramps", "Crampes abdominales", "Digestif & autres", hk: "HKCategoryTypeIdentifierAbdominalCramps", style: .severity, symbol: "figure.stand"),
                cat("symptom_heartburn", "Brûlures d’estomac", "Digestif & autres", hk: "HKCategoryTypeIdentifierHeartburn", style: .severity, symbol: "flame.fill"),
                cat("symptom_appetiteChanges", "Changements d’appétit", "Digestif & autres", hk: "HKCategoryTypeIdentifierAppetiteChanges", style: .severity, symbol: "fork.knife"),
                cat("symptom_acne", "Modifications cutanées / acné", "Digestif & autres", hk: "HKCategoryTypeIdentifierAcne", style: .severity, symbol: "face.smiling"),
                cat("symptom_hairLoss", "Perte de cheveux", "Digestif & autres", hk: "HKCategoryTypeIdentifierHairLoss", style: .severity, symbol: "person.fill"),
                cat("symptom_vaginalDryness", "Sécheresse vaginale", "Digestif & autres", hk: "HKCategoryTypeIdentifierVaginalDryness", style: .severity, symbol: "drop.circle.fill"),
                cat("symptom_memoryLapse", "Troubles de la mémoire", "Digestif & autres", hk: "HKCategoryTypeIdentifierMemoryLapse", style: .severity, symbol: "brain.head.profile"),
                cat("symptom_moodChanges", "Sautes d’humeur", "Digestif & autres", hk: "HKCategoryTypeIdentifierMoodChanges", style: .severity, symbol: "face.smiling")
            ])
        ]
    )

    // MARK: 11. Hygiène & traitements

    static let hygiene = HealthCategory(
        id: "hygiene",
        title: "Hygiène, Traitements & Divers",
        shortTitle: "Hygiène",
        icon: "hands.sparkles.fill",
        badge: "7 métriques",
        accent: .mint,
        groups: [
            MetricGroup(id: "hygiene.daily", name: "Suivi quotidien", metrics: [
                special("medicationDoses", "Médicaments (prises)", "Suivi quotidien", kind: .manual, symbol: "pills.fill", note: "Journal local. L’API Médicaments d’Apple ne permet pas l’écriture générique de doses sans concept de médicament."),
                special("supplements", "Vitamines & compléments", "Suivi quotidien", kind: .manual, symbol: "leaf.fill", note: "Journal local synchronisable manuellement avec vos habitudes."),
                cat("handwashing", "Lavage des mains (minuteur 20 s)", "Suivi quotidien", hk: "HKCategoryTypeIdentifierHandwashingEvent", style: .duration, symbol: "hands.sparkles.fill"),
                cat("toothbrushing", "Brossage des dents", "Suivi quotidien", hk: "HKCategoryTypeIdentifierToothbrushingEvent", style: .duration, symbol: "mouth.fill"),
                q("bloodAlcoholContent", "Taux d’alcoolémie", "Suivi quotidien", "%", hk: "HKQuantityTypeIdentifierBloodAlcoholContent", symbol: "car.fill", writable: true),
                q("alcoholicBeverages", "Nombre de verres d’alcool", "Suivi quotidien", "verres", hk: "HKQuantityTypeIdentifierNumberOfAlcoholicBeverages", symbol: "wineglass.fill", writable: true),
                q("insulinDelivery", "Consommation d’insuline", "Suivi quotidien", "UI", hk: "HKQuantityTypeIdentifierInsulinDelivery", symbol: "syringe.fill", writable: true)
            ])
        ]
    )

    // MARK: Ordre des 11 catégories

    static let categories: [HealthCategory] = [
        activity, heart, vitals, mobility, body, sleep,
        hearing, nutrition, cycle, symptoms, hygiene
    ]

    static let allMetrics: [MetricDefinition] = categories.flatMap(\.metrics)

    static func category(for metricID: String) -> HealthCategory? {
        categories.first { $0.metrics.contains(where: { $0.id == metricID }) }
    }

    static func metric(id: String) -> MetricDefinition? {
        allMetrics.first { $0.id == id }
    }

    static var symptomMetrics: [MetricDefinition] {
        symptoms.metrics
    }

    static func search(_ query: String) -> [HealthCategory] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return categories }
        return categories.compactMap { category in
            let groups = category.groups.compactMap { group -> MetricGroup? in
                let metrics = group.metrics.filter { metric in
                    metric.name.localizedCaseInsensitiveContains(trimmed)
                        || metric.group.localizedCaseInsensitiveContains(trimmed)
                        || category.title.localizedCaseInsensitiveContains(trimmed)
                        || (metric.hkIdentifier?.localizedCaseInsensitiveContains(trimmed) ?? false)
                }
                return metrics.isEmpty ? nil : MetricGroup(id: group.id, name: group.name, metrics: metrics)
            }
            return groups.isEmpty ? nil : category.replacingGroups(groups)
        }
    }
}
