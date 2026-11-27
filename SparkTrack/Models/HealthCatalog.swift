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
    let demoValue: Double?
    let demoText: String?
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
        demoValue: Double? = nil,
        demoText: String? = nil,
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
        self.demoValue = demoValue
        self.demoText = demoText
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
        demo: Double? = nil,
        symbol: String = "waveform.path.ecg",
        writable: Bool = false,
        note: String? = nil
    ) -> MetricDefinition {
        MetricDefinition(
            id: id, name: name, group: group, kind: .quantity,
            hkIdentifier: hk, unit: unit, aggregation: aggregation,
            demoValue: demo, symbol: symbol, note: note, isWritable: writable
        )
    }

    private static func cat(
        _ id: String,
        _ name: String,
        _ group: String,
        hk: String,
        demoText: String,
        style: CategoryStyle = .generic,
        symbol: String = "list.bullet.clipboard",
        writable: Bool = true,
        note: String? = nil
    ) -> MetricDefinition {
        MetricDefinition(
            id: id, name: name, group: group, kind: .category,
            hkIdentifier: hk, demoText: demoText, symbol: symbol,
            note: note, isWritable: writable, categoryStyle: style
        )
    }

    private static func characteristic(
        _ id: String,
        _ name: String,
        _ group: String,
        hk: String,
        demoText: String,
        symbol: String = "person.text.rectangle"
    ) -> MetricDefinition {
        MetricDefinition(
            id: id, name: name, group: group, kind: .characteristic,
            hkIdentifier: hk, demoText: demoText, symbol: symbol,
            note: "Caractéristique en lecture seule dans Apple Santé."
        )
    }

    private static func special(
        _ id: String,
        _ name: String,
        _ group: String,
        kind: MetricKind,
        hk: String? = nil,
        demoText: String,
        symbol: String,
        note: String? = nil,
        writable: Bool = false
    ) -> MetricDefinition {
        MetricDefinition(
            id: id, name: name, group: group, kind: kind,
            hkIdentifier: hk, demoText: demoText, symbol: symbol,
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
                q("steps", "Pas", "Mouvement quotidien", "pas", hk: "HKQuantityTypeIdentifierStepCount", aggregation: .sum, demo: 8420, symbol: "figure.walk"),
                q("walkingRunningDistance", "Distance marche + course", "Mouvement quotidien", "km", hk: "HKQuantityTypeIdentifierDistanceWalkingRunning", aggregation: .sum, demo: 6.2, symbol: "figure.walk"),
                q("flightsClimbed", "Étages montés", "Mouvement quotidien", "étages", hk: "HKQuantityTypeIdentifierFlightsClimbed", aggregation: .sum, demo: 7, symbol: "stairs"),
                q("exerciseMinutes", "Minutes « M’entraîner »", "Mouvement quotidien", "min", hk: "HKQuantityTypeIdentifierAppleExerciseTime", aggregation: .sum, demo: 38, symbol: "figure.run"),
                q("standMinutes", "Temps passé debout", "Mouvement quotidien", "min", hk: "HKQuantityTypeIdentifierAppleStandTime", aggregation: .sum, demo: 540, symbol: "figure.stand"),
                cat("standHours", "Heures « Me lever »", "Mouvement quotidien", hk: "HKCategoryTypeIdentifierAppleStandHour", demoText: "9 h", style: .standHour, symbol: "figure.stand", writable: false),
                q("physicalEffort", "Effort physique", "Mouvement quotidien", "kcal/h/kg", hk: "HKQuantityTypeIdentifierPhysicalEffort", aggregation: .average, demo: 3.2, symbol: "bolt.fill")
            ]),
            MetricGroup(id: "activity.energy", name: "Énergie", metrics: [
                q("activeEnergy", "Énergie en activité", "Énergie", "kcal", hk: "HKQuantityTypeIdentifierActiveEnergyBurned", aggregation: .sum, demo: 520, symbol: "flame.fill"),
                q("basalEnergy", "Énergie au repos (métabolisme de base)", "Énergie", "kcal", hk: "HKQuantityTypeIdentifierBasalEnergyBurned", aggregation: .sum, demo: 1650, symbol: "bed.double.fill"),
                q("moveMinutes", "Minutes de mouvement", "Énergie", "min", hk: "HKQuantityTypeIdentifierAppleMoveTime", aggregation: .sum, demo: 74, symbol: "figure.walk.motion")
            ]),
            MetricGroup(id: "activity.running", name: "Course & marche", metrics: [
                q("runningSpeed", "Vitesse de course", "Course & marche", "km/h", hk: "HKQuantityTypeIdentifierRunningSpeed", demo: 10.4, symbol: "figure.run"),
                q("runningPower", "Puissance en course", "Course & marche", "W", hk: "HKQuantityTypeIdentifierRunningPower", demo: 245, symbol: "bolt.fill"),
                q("runningStrideLength", "Longueur de foulée", "Course & marche", "m", hk: "HKQuantityTypeIdentifierRunningStrideLength", demo: 1.18, symbol: "figure.run"),
                q("runningGroundContactTime", "Temps de contact au sol", "Course & marche", "ms", hk: "HKQuantityTypeIdentifierRunningGroundContactTime", demo: 238, symbol: "timer"),
                q("runningVerticalOscillation", "Oscillation verticale", "Course & marche", "cm", hk: "HKQuantityTypeIdentifierRunningVerticalOscillation", demo: 8.2, symbol: "arrow.up.and.down"),
                q("walkingSpeed", "Vitesse de marche", "Course & marche", "km/h", hk: "HKQuantityTypeIdentifierWalkingSpeed", demo: 5.1, symbol: "figure.walk"),
                q("walkingStepLength", "Longueur des pas", "Course & marche", "cm", hk: "HKQuantityTypeIdentifierWalkingStepLength", demo: 72, symbol: "figure.walk")
            ]),
            MetricGroup(id: "activity.cycling", name: "Cyclisme", metrics: [
                q("cyclingDistance", "Distance à vélo", "Cyclisme", "km", hk: "HKQuantityTypeIdentifierDistanceCycling", aggregation: .sum, demo: 18.4, symbol: "bicycle"),
                q("cyclingSpeed", "Vitesse à vélo", "Cyclisme", "km/h", hk: "HKQuantityTypeIdentifierCyclingSpeed", demo: 24.6, symbol: "bicycle"),
                q("cyclingCadence", "Cadence", "Cyclisme", "rpm", hk: "HKQuantityTypeIdentifierCyclingCadence", demo: 82, symbol: "bicycle.circle"),
                q("cyclingPower", "Puissance", "Cyclisme", "W", hk: "HKQuantityTypeIdentifierCyclingPower", demo: 190, symbol: "bolt.fill"),
                q("cyclingFTP", "Seuil fonctionnel de puissance (FTP)", "Cyclisme", "W", hk: "HKQuantityTypeIdentifierCyclingFunctionalThresholdPower", demo: 250, symbol: "gauge.with.dots.needle.67percent")
            ]),
            MetricGroup(id: "activity.water", name: "Natation & sports d’eau", metrics: [
                q("swimmingDistance", "Distance de nage", "Natation & sports d’eau", "m", hk: "HKQuantityTypeIdentifierDistanceSwimming", aggregation: .sum, demo: 1200, symbol: "figure.pool.swim"),
                q("swimmingStrokes", "Nombre de mouvements", "Natation & sports d’eau", "count", hk: "HKQuantityTypeIdentifierSwimmingStrokeCount", aggregation: .sum, demo: 840, symbol: "figure.pool.swim"),
                q("paddleDistance", "Distance en sports de pagaie", "Natation & sports d’eau", "km", hk: "HKQuantityTypeIdentifierDistancePaddleSports", aggregation: .sum, demo: 2.1, symbol: "figure.rower"),
                q("paddleSpeed", "Vitesse en sports de pagaie", "Natation & sports d’eau", "km/h", hk: "HKQuantityTypeIdentifierPaddleSportsSpeed", demo: 6.8, symbol: "figure.rower"),
                q("rowingSpeed", "Vitesse d’aviron", "Natation & sports d’eau", "km/h", hk: "HKQuantityTypeIdentifierRowingSpeed", demo: 9.2, symbol: "figure.rower"),
                q("rowingDistance", "Distance d’aviron", "Natation & sports d’eau", "km", hk: "HKQuantityTypeIdentifierDistanceRowing", aggregation: .sum, demo: 5.0, symbol: "figure.rower"),
                q("underwaterDepth", "Profondeur sous-marine", "Natation & sports d’eau", "m", hk: "HKQuantityTypeIdentifierUnderwaterDepth", demo: 12.4, symbol: "figure.open.water.swim"),
                q("waterTemperature", "Température de l’eau", "Natation & sports d’eau", "°C", hk: "HKQuantityTypeIdentifierWaterTemperature", demo: 21.5, symbol: "thermometer.medium")
            ]),
            MetricGroup(id: "activity.other", name: "Autres sports", metrics: [
                q("wheelchairDistance", "Distance en fauteuil roulant", "Autres sports", "km", hk: "HKQuantityTypeIdentifierDistanceWheelchair", aggregation: .sum, demo: 1.2, symbol: "figure.wheelchair"),
                q("pushCount", "Nombre de poussées", "Autres sports", "count", hk: "HKQuantityTypeIdentifierPushCount", aggregation: .sum, demo: 320, symbol: "figure.wheelchair"),
                q("snowDistance", "Distance en sports de glisse", "Autres sports", "km", hk: "HKQuantityTypeIdentifierDistanceDownhillSnowSports", aggregation: .sum, demo: 8.4, symbol: "figure.skiing.downhill"),
                q("crossCountrySkiingSpeed", "Vitesse en ski de fond", "Autres sports", "km/h", hk: "HKQuantityTypeIdentifierCrossCountrySkiingSpeed", demo: 12.8, symbol: "figure.cross.country.skiing"),
                q("workoutEffortScore", "Score d’effort d’entraînement", "Autres sports", "score", hk: "HKQuantityTypeIdentifierWorkoutEffortScore", demo: 74, symbol: "gauge.with.dots.needle.50percent"),
                special("workouts", "Séances & disciplines", "Autres sports", kind: .workout, demoText: "3 séances • 84 disciplines", symbol: "figure.run.circle.fill", note: "Plus de 80 disciplines reconnues via HKWorkoutActivityType.")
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
                q("heartRate", "Fréquence cardiaque instantanée", "Fréquence", "bpm", hk: "HKQuantityTypeIdentifierHeartRate", demo: 62, symbol: "heart.fill"),
                q("restingHeartRate", "Fréquence cardiaque au repos", "Fréquence", "bpm", hk: "HKQuantityTypeIdentifierRestingHeartRate", demo: 50, symbol: "heart.fill"),
                q("walkingHeartRateAverage", "Fréquence moyenne en marchant", "Fréquence", "bpm", hk: "HKQuantityTypeIdentifierWalkingHeartRateAverage", demo: 88, symbol: "figure.walk"),
                q("heartRateVariability", "Variabilité de la fréquence cardiaque (VFC)", "Fréquence", "ms", hk: "HKQuantityTypeIdentifierHeartRateVariabilitySDNN", demo: 76, symbol: "waveform.path.ecg"),
                q("heartRateRecovery", "Récupération cardiaque post-effort", "Fréquence", "bpm", hk: "HKQuantityTypeIdentifierHeartRateRecoveryOneMinute", demo: 32, symbol: "arrow.down.heart.fill")
            ]),
            MetricGroup(id: "heart.alerts", name: "Alertes & diagnostic", metrics: [
                cat("highHeartRateEvent", "Notifications de fréquence élevée", "Alertes & diagnostic", hk: "HKCategoryTypeIdentifierHighHeartRateEvent", demoText: "Aucune", style: .event, symbol: "heart.fill", writable: false),
                cat("lowHeartRateEvent", "Notifications de fréquence faible", "Alertes & diagnostic", hk: "HKCategoryTypeIdentifierLowHeartRateEvent", demoText: "Aucune", style: .event, symbol: "heart.slash.fill", writable: false),
                cat("irregularHeartbeatEvent", "Notifications d’arythmie", "Alertes & diagnostic", hk: "HKCategoryTypeIdentifierIrregularHeartbeatEvent", demoText: "Aucune", style: .event, symbol: "waveform.path.ecg.rectangle", writable: false),
                cat("hypertensionEvent", "Notifications d’hypertension", "Alertes & diagnostic", hk: "HKCategoryTypeIdentifierHypertensionEvent", demoText: "Aucune", style: .event, symbol: "drop.triangle.fill", writable: false),
                special("ecg", "Électrocardiogrammes (ECG)", "Alertes & diagnostic", kind: .electrocardiogram, hk: nil, demoText: "Dernier : rythme sinusal", symbol: "waveform.path.ecg.rectangle", note: "Nécessite une Apple Watch compatible et l’app ECG."),
                q("afibBurden", "Historique de fibrillation auriculaire (FA)", "Alertes & diagnostic", "%", hk: "HKQuantityTypeIdentifierAtrialFibrillationBurden", demo: 1.2, symbol: "waveform.path.ecg"),
                q("vo2Max", "VO₂ max (capacité aérobique)", "Alertes & diagnostic", "mL/kg/min", hk: "HKQuantityTypeIdentifierVO2Max", demo: 48.2, symbol: "lungs.fill")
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
                q("bloodPressureSystolic", "Tension artérielle systolique", "Mesures générales", "mmHg", hk: "HKQuantityTypeIdentifierBloodPressureSystolic", demo: 118, symbol: "heart.text.square.fill", writable: true),
                q("bloodPressureDiastolic", "Tension artérielle diastolique", "Mesures générales", "mmHg", hk: "HKQuantityTypeIdentifierBloodPressureDiastolic", demo: 76, symbol: "heart.text.square.fill", writable: true),
                q("bloodGlucose", "Glycémie (taux de sucre)", "Mesures générales", "mg/dL", hk: "HKQuantityTypeIdentifierBloodGlucose", demo: 92, symbol: "drop.fill", writable: true),
                q("oxygenSaturation", "Taux d’oxygène dans le sang (SpO₂)", "Mesures générales", "%", hk: "HKQuantityTypeIdentifierOxygenSaturation", demo: 99, symbol: "lungs.fill", writable: true),
                q("bodyTemperature", "Température corporelle", "Mesures générales", "°C", hk: "HKQuantityTypeIdentifierBodyTemperature", demo: 36.6, symbol: "thermometer.medium", writable: true),
                q("wristTemperature", "Température au poignet (nocturne)", "Mesures générales", "°C", hk: "HKQuantityTypeIdentifierAppleSleepingWristTemperature", demo: 36.7, symbol: "thermometer.medium")
            ]),
            MetricGroup(id: "vitals.respiratory", name: "Respiration", metrics: [
                q("respiratoryRate", "Fréquence respiratoire", "Respiration", "count/min", hk: "HKQuantityTypeIdentifierRespiratoryRate", demo: 14.2, symbol: "lungs.fill", writable: true),
                q("peakExpiratoryFlow", "Débit expiratoire de pointe", "Respiration", "L/min", hk: "HKQuantityTypeIdentifierPeakExpiratoryFlowRate", demo: 480, symbol: "wind", writable: true),
                q("forcedVitalCapacity", "Capacité vitale forcée (CVF)", "Respiration", "L", hk: "HKQuantityTypeIdentifierForcedVitalCapacity", demo: 4.8, symbol: "lungs.fill", writable: true),
                q("forcedExpiratoryVolume", "Volume expiratoire maximal par seconde (VEMS)", "Respiration", "L", hk: "HKQuantityTypeIdentifierForcedExpiratoryVolume1", demo: 3.9, symbol: "lungs.fill", writable: true),
                q("inhalerUsage", "Utilisation d’inhalateur", "Respiration", "count", hk: "HKQuantityTypeIdentifierInhalerUsage", demo: 0, symbol: "inhaler.fill", writable: true)
            ]),
            MetricGroup(id: "vitals.clinical", name: "Analyses & soins", metrics: [
                special("labResults", "Résultats de laboratoire", "Analyses & soins", kind: .clinical, hk: "HKClinicalTypeIdentifierLabResultRecord", demoText: "Dossier clinique", symbol: "testtube.2", note: "Nécessite l’entitlement Dossiers de santé et un profil de provisionnement compatible."),
                special("vaccinations", "Vaccinations", "Analyses & soins", kind: .clinical, hk: "HKClinicalTypeIdentifierVaccinationRecord", demoText: "Dossier clinique", symbol: "syringe.fill", note: "Nécessite l’entitlement Dossiers de santé."),
                special("allergies", "Allergies", "Analyses & soins", kind: .clinical, hk: "HKClinicalTypeIdentifierAllergyRecord", demoText: "Dossier clinique", symbol: "allergens", note: "Nécessite l’entitlement Dossiers de santé."),
                special("conditions", "Affections médicales", "Analyses & soins", kind: .clinical, hk: "HKClinicalTypeIdentifierConditionRecord", demoText: "Dossier clinique", symbol: "bandage.fill", note: "Nécessite l’entitlement Dossiers de santé."),
                special("clinicalNotes", "Comptes rendus cliniques", "Analyses & soins", kind: .clinical, hk: "HKClinicalTypeIdentifierClinicalNoteRecord", demoText: "Dossier clinique", symbol: "doc.text.fill", note: "Nécessite l’entitlement Dossiers de santé."),
                q("electrodermalActivity", "Activité électrodermale", "Analyses & soins", "µS", hk: "HKQuantityTypeIdentifierElectrodermalActivity", demo: 2.4, symbol: "bolt.fill", writable: true)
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
                q("walkingSpeedMobility", "Vitesse de marche", "Analyse de la marche", "km/h", hk: "HKQuantityTypeIdentifierWalkingSpeed", demo: 5.1, symbol: "figure.walk"),
                q("walkingStepLengthMobility", "Longueur des pas", "Analyse de la marche", "cm", hk: "HKQuantityTypeIdentifierWalkingStepLength", demo: 72, symbol: "figure.walk"),
                q("walkingAsymmetry", "Asymétrie de la marche", "Analyse de la marche", "%", hk: "HKQuantityTypeIdentifierWalkingAsymmetryPercentage", demo: 2.4, symbol: "figure.walk"),
                q("walkingDoubleSupport", "Temps de double appui", "Analyse de la marche", "%", hk: "HKQuantityTypeIdentifierWalkingDoubleSupportPercentage", demo: 24.0, symbol: "figure.walk"),
                q("walkingSteadiness", "Stabilité de la marche", "Analyse de la marche", "%", hk: "HKQuantityTypeIdentifierAppleWalkingSteadiness", demo: 94, symbol: "figure.stand"),
                cat("walkingSteadinessEvent", "Notifications de risque de chute", "Analyse de la marche", hk: "HKCategoryTypeIdentifierAppleWalkingSteadinessEvent", demoText: "Aucune", style: .event, symbol: "exclamationmark.triangle.fill", writable: false)
            ]),
            MetricGroup(id: "mobility.tests", name: "Tests", metrics: [
                q("sixMinuteWalk", "Distance au test de marche de 6 minutes", "Tests", "m", hk: "HKQuantityTypeIdentifierSixMinuteWalkTestDistance", demo: 540, symbol: "figure.walk"),
                q("stairAscentSpeed", "Vitesse en montant les escaliers", "Tests", "km/h", hk: "HKQuantityTypeIdentifierStairAscentSpeed", demo: 2.1, symbol: "stairs"),
                q("stairDescentSpeed", "Vitesse en descendant les escaliers", "Tests", "km/h", hk: "HKQuantityTypeIdentifierStairDescentSpeed", demo: 2.6, symbol: "stairs"),
                q("falls", "Nombre de chutes", "Tests", "count", hk: "HKQuantityTypeIdentifierNumberOfTimesFallen", demo: 0, symbol: "figure.fall")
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
                q("bodyMass", "Poids", "Mesures physiques", "kg", hk: "HKQuantityTypeIdentifierBodyMass", demo: 72.4, symbol: "scalemass.fill", writable: true),
                q("height", "Taille", "Mesures physiques", "cm", hk: "HKQuantityTypeIdentifierHeight", demo: 178, symbol: "ruler.fill", writable: true),
                q("bmi", "Indice de masse corporelle (IMC)", "Mesures physiques", "count", hk: "HKQuantityTypeIdentifierBodyMassIndex", demo: 22.8, symbol: "figure.stand", writable: true),
                q("bodyFat", "Pourcentage de masse grasse", "Mesures physiques", "%", hk: "HKQuantityTypeIdentifierBodyFatPercentage", demo: 18.5, symbol: "figure.stand", writable: true),
                q("leanBodyMass", "Masse maigre", "Mesures physiques", "kg", hk: "HKQuantityTypeIdentifierLeanBodyMass", demo: 59.0, symbol: "figure.strengthtraining.traditional", writable: true),
                q("waistCircumference", "Tour de taille", "Mesures physiques", "cm", hk: "HKQuantityTypeIdentifierWaistCircumference", demo: 82, symbol: "ruler.fill", writable: true)
            ]),
            MetricGroup(id: "body.characteristics", name: "Caractéristiques fixes", metrics: [
                characteristic("dateOfBirth", "Date de naissance", "Caractéristiques fixes", hk: "HKCharacteristicTypeIdentifierDateOfBirth", demoText: "[JJ/MM/AAAA]", symbol: "calendar"),
                characteristic("biologicalSex", "Sexe biologique", "Caractéristiques fixes", hk: "HKCharacteristicTypeIdentifierBiologicalSex", demoText: "[Sexe biologique]", symbol: "person.fill"),
                characteristic("bloodType", "Groupe sanguin", "Caractéristiques fixes", hk: "HKCharacteristicTypeIdentifierBloodType", demoText: "[Groupe sanguin]", symbol: "drop.fill"),
                characteristic("fitzpatrick", "Phototype de peau (Fitzpatrick)", "Caractéristiques fixes", hk: "HKCharacteristicTypeIdentifierFitzpatrickSkinType", demoText: "[Type X]", symbol: "sun.max.fill"),
                characteristic("wheelchairUse", "Utilisation d’un fauteuil roulant", "Caractéristiques fixes", hk: "HKCharacteristicTypeIdentifierWheelchairUse", demoText: "Non", symbol: "figure.wheelchair")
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
                cat("sleepTotal", "Durée totale de sommeil", "Sommeil", hk: "HKCategoryTypeIdentifierSleepAnalysis", demoText: "7 h 54", style: .sleep, symbol: "bed.double.fill", writable: false),
                cat("sleepInBed", "Temps passé au lit", "Sommeil", hk: "HKCategoryTypeIdentifierSleepAnalysis", demoText: "8 h 18", style: .sleep, symbol: "bed.double.fill", writable: false),
                cat("sleepDeep", "Sommeil profond", "Sommeil", hk: "HKCategoryTypeIdentifierSleepAnalysis", demoText: "1 h 48", style: .sleep, symbol: "moon.zzz.fill", writable: false),
                cat("sleepREM", "Sommeil paradoxal (REM)", "Sommeil", hk: "HKCategoryTypeIdentifierSleepAnalysis", demoText: "1 h 36", style: .sleep, symbol: "brain.head.profile", writable: false),
                cat("sleepLight", "Sommeil léger", "Sommeil", hk: "HKCategoryTypeIdentifierSleepAnalysis", demoText: "4 h 06", style: .sleep, symbol: "moon.fill", writable: false),
                cat("sleepAwake", "Éveillé", "Sommeil", hk: "HKCategoryTypeIdentifierSleepAnalysis", demoText: "24 min", style: .sleep, symbol: "eye.fill", writable: false),
                MetricDefinition(id: "sleepScore", name: "Score de sommeil", group: "Sommeil", kind: .manual, unit: "%", demoValue: 91, symbol: "chart.bar.fill", note: "Score calculé localement à partir de la durée et des phases."),
                cat("sleepApnea", "Notifications d’apnée du sommeil", "Sommeil", hk: "HKCategoryTypeIdentifierSleepApneaEvent", demoText: "Aucune", style: .event, symbol: "zzz", writable: false)
            ]),
            MetricGroup(id: "sleep.mental", name: "Mental & vision", metrics: [
                special("stateOfMind", "État d’esprit", "Mental & vision", kind: .stateOfMind, demoText: "Serein", symbol: "face.smiling", note: "Lecture des états d’esprit enregistrés dans Apple Santé (iOS 17+)."),
                cat("mindfulMinutes", "Minutes de pleine conscience", "Mental & vision", hk: "HKCategoryTypeIdentifierMindfulSession", demoText: "12 min", style: .duration, symbol: "figure.mind.and.body"),
                MetricDefinition(id: "gad7", name: "Anxiété (GAD-7)", group: "Mental & vision", kind: .manual, unit: "/21", demoValue: 4, symbol: "brain.head.profile", note: "Questionnaire clinique — score local de 0 à 21."),
                MetricDefinition(id: "phq9", name: "Dépression (PHQ-9)", group: "Mental & vision", kind: .manual, unit: "/27", demoValue: 6, symbol: "brain.head.profile", note: "Questionnaire clinique — score local de 0 à 27."),
                q("daylightTime", "Temps passé à la lumière du jour", "Mental & vision", "min", hk: "HKQuantityTypeIdentifierTimeInDaylight", aggregation: .sum, demo: 46, symbol: "sun.max.fill"),
                q("screenDistance", "Distance de l’écran", "Mental & vision", "cm", hk: "HKQuantityTypeIdentifierScreenDistance", demo: 42, symbol: "iphone.gen3"),
                special("visionPrescription", "Ordonnances ophtalmologiques", "Mental & vision", kind: .clinical, hk: "HKClinicalTypeIdentifierVisionPrescriptionRecord", demoText: "Dossier clinique", symbol: "eyeglasses", note: "Nécessite l’entitlement Dossiers de santé.")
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
                q("headphoneAudioExposure", "Niveau sonore des écouteurs", "Son", "dB", hk: "HKQuantityTypeIdentifierHeadphoneAudioExposure", demo: 68, symbol: "headphones"),
                q("environmentalAudioExposure", "Niveau sonore ambiant", "Son", "dB", hk: "HKQuantityTypeIdentifierEnvironmentalAudioExposure", demo: 54, symbol: "speaker.wave.2.fill"),
                q("environmentalSoundReduction", "Réduction des sons forts", "Son", "dB", hk: "HKQuantityTypeIdentifierEnvironmentalSoundReduction", demo: 12, symbol: "speaker.slash.fill"),
                cat("audioExposureEvent", "Notifications de bruit", "Son", hk: "HKCategoryTypeIdentifierEnvironmentalAudioExposureEvent", demoText: "Aucune", style: .event, symbol: "bell.slash.fill", writable: false),
                cat("headphoneAudioExposureEvent", "Notifications écouteurs", "Son", hk: "HKCategoryTypeIdentifierHeadphoneAudioExposureEvent", demoText: "Aucune", style: .event, symbol: "headphones", writable: false),
                special("audiogram", "Audiogrammes (tests auditifs)", "Son", kind: .audiogram, demoText: "Audition normale", symbol: "ear.and.waveform", note: "Lecture des audiogrammes HealthKit (iOS 13+).")
            ]),
            MetricGroup(id: "hearing.environment", name: "Environnement", metrics: [
                q("uvExposure", "Indice UV", "Environnement", "index", hk: "HKQuantityTypeIdentifierUVExposure", demo: 3, symbol: "sun.max.fill"),
                q("sunlightDuration", "Temps d’exposition au soleil", "Environnement", "min", hk: "HKQuantityTypeIdentifierTimeInDaylight", aggregation: .sum, demo: 46, symbol: "sun.max.fill")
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
                    demoValue: nutrient.demoValue,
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
                cat("menstrualFlow", "Règles / flux menstruel", "Cycle & fertilité", hk: "HKCategoryTypeIdentifierMenstrualFlow", demoText: "Flux moyen", style: .menstrualFlow, symbol: "drop.fill"),
                cat("cervicalMucus", "Glaire cervicale", "Cycle & fertilité", hk: "HKCategoryTypeIdentifierCervicalMucusQuality", demoText: "Crémeuse", style: .cervicalMucus, symbol: "drop.circle.fill"),
                q("basalBodyTemperature", "Température basale", "Cycle & fertilité", "°C", hk: "HKQuantityTypeIdentifierBasalBodyTemperature", demo: 36.5, symbol: "thermometer.medium", writable: true),
                cat("ovulationTest", "Test d’ovulation", "Cycle & fertilité", hk: "HKCategoryTypeIdentifierOvulationTestResult", demoText: "Négatif", style: .testResult, symbol: "testtube.2"),
                cat("pregnancyTest", "Test de grossesse", "Cycle & fertilité", hk: "HKCategoryTypeIdentifierPregnancyTestResult", demoText: "Négatif", style: .testResult, symbol: "testtube.2"),
                cat("progesteroneTest", "Test de progestérone", "Cycle & fertilité", hk: "HKCategoryTypeIdentifierProgesteroneTestResult", demoText: "Négatif", style: .testResult, symbol: "testtube.2"),
                cat("intermenstrualBleeding", "Saignements intermenstruels", "Cycle & fertilité", hk: "HKCategoryTypeIdentifierIntermenstrualBleeding", demoText: "Aucun", style: .event, symbol: "drop.triangle.fill"),
                cat("sexualActivity", "Activité sexuelle", "Cycle & fertilité", hk: "HKCategoryTypeIdentifierSexualActivity", demoText: "Non renseignée", style: .event, symbol: "heart.circle.fill"),
                cat("pregnancy", "Suivi de grossesse", "Cycle & fertilité", hk: "HKCategoryTypeIdentifierPregnancy", demoText: "Non renseigné", style: .event, symbol: "figure.and.child.holdinghands"),
                cat("lactation", "Allaitement", "Cycle & fertilité", hk: "HKCategoryTypeIdentifierLactation", demoText: "Non renseigné", style: .event, symbol: "figure.and.child.holdinghands"),
                cat("contraceptive", "Contraception", "Cycle & fertilité", hk: "HKCategoryTypeIdentifierContraceptive", demoText: "Non renseignée", style: .event, symbol: "pills.fill"),
                cat("menopause", "Périménopause", "Cycle & fertilité", hk: "HKCategoryTypeIdentifierMenopause", demoText: "Non renseignée", style: .event, symbol: "thermometer.sun.fill")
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
                cat("symptom_fever", "Fièvre", "Général & douleurs", hk: "HKCategoryTypeIdentifierFever", demoText: "Aucun", style: .severity, symbol: "thermometer.high"),
                cat("symptom_fatigue", "Fatigue", "Général & douleurs", hk: "HKCategoryTypeIdentifierFatigue", demoText: "Aucun", style: .severity, symbol: "battery.25"),
                cat("symptom_chills", "Frissons", "Général & douleurs", hk: "HKCategoryTypeIdentifierChills", demoText: "Aucun", style: .severity, symbol: "snowflake"),
                cat("symptom_nightSweats", "Sueurs nocturnes", "Général & douleurs", hk: "HKCategoryTypeIdentifierNightSweats", demoText: "Aucun", style: .severity, symbol: "moon.fill"),
                cat("symptom_hotFlashes", "Bouffées de chaleur", "Général & douleurs", hk: "HKCategoryTypeIdentifierHotFlashes", demoText: "Aucun", style: .severity, symbol: "flame.fill"),
                cat("symptom_fainting", "Évanouissement", "Général & douleurs", hk: "HKCategoryTypeIdentifierFainting", demoText: "Aucun", style: .severity, symbol: "figure.fall"),
                cat("symptom_dizziness", "Vertiges", "Général & douleurs", hk: "HKCategoryTypeIdentifierDizziness", demoText: "Aucun", style: .severity, symbol: "rotate.3d"),
                cat("symptom_chestPain", "Douleurs thoraciques", "Général & douleurs", hk: "HKCategoryTypeIdentifierChestTightnessOrPain", demoText: "Aucun", style: .severity, symbol: "heart.slash.fill"),
                cat("symptom_lowerBackPain", "Douleurs lombaires", "Général & douleurs", hk: "HKCategoryTypeIdentifierLowerBackPain", demoText: "Aucun", style: .severity, symbol: "figure.walk"),
                cat("symptom_pelvicPain", "Douleurs pelviennes", "Général & douleurs", hk: "HKCategoryTypeIdentifierPelvicPain", demoText: "Aucun", style: .severity, symbol: "figure.stand"),
                cat("symptom_jointPain", "Douleurs articulaires", "Général & douleurs", hk: "HKCategoryTypeIdentifierJointPain", demoText: "Aucun", style: .severity, symbol: "figure.walk"),
                cat("symptom_bodyAche", "Courbatures", "Général & douleurs", hk: "HKCategoryTypeIdentifierGeneralizedBodyAche", demoText: "Aucun", style: .severity, symbol: "figure.strengthtraining.traditional"),
                cat("symptom_headache", "Maux de tête", "Général & douleurs", hk: "HKCategoryTypeIdentifierHeadache", demoText: "Aucun", style: .severity, symbol: "brain.head.profile")
            ]),
            MetricGroup(id: "symptoms.ent", name: "ORL & respiratoire", metrics: [
                cat("symptom_cough", "Toux", "ORL & respiratoire", hk: "HKCategoryTypeIdentifierCough", demoText: "Aucun", style: .severity, symbol: "mouth.fill"),
                cat("symptom_shortnessOfBreath", "Essoufflement", "ORL & respiratoire", hk: "HKCategoryTypeIdentifierShortnessOfBreath", demoText: "Aucun", style: .severity, symbol: "lungs.fill"),
                cat("symptom_wheezing", "Respiration sifflante", "ORL & respiratoire", hk: "HKCategoryTypeIdentifierWheezing", demoText: "Aucun", style: .severity, symbol: "wind"),
                cat("symptom_soreThroat", "Gorge irritée", "ORL & respiratoire", hk: "HKCategoryTypeIdentifierSoreThroat", demoText: "Aucun", style: .severity, symbol: "mouth.fill"),
                cat("symptom_nasalCongestion", "Congestion nasale", "ORL & respiratoire", hk: "HKCategoryTypeIdentifierNasalCongestion", demoText: "Aucun", style: .severity, symbol: "nose.fill"),
                cat("symptom_runnyNose", "Écoulement nasal", "ORL & respiratoire", hk: "HKCategoryTypeIdentifierRunnyNose", demoText: "Aucun", style: .severity, symbol: "nose.fill"),
                cat("symptom_lossOfSmell", "Perte d’odorat", "ORL & respiratoire", hk: "HKCategoryTypeIdentifierLossOfSmell", demoText: "Aucun", style: .severity, symbol: "nose.fill"),
                cat("symptom_lossOfTaste", "Perte de goût", "ORL & respiratoire", hk: "HKCategoryTypeIdentifierLossOfTaste", demoText: "Aucun", style: .severity, symbol: "fork.knife")
            ]),
            MetricGroup(id: "symptoms.digestive", name: "Digestif & autres", metrics: [
                cat("symptom_nausea", "Nausées", "Digestif & autres", hk: "HKCategoryTypeIdentifierNausea", demoText: "Aucun", style: .severity, symbol: "face.dashed"),
                cat("symptom_vomiting", "Vomissements", "Digestif & autres", hk: "HKCategoryTypeIdentifierVomiting", demoText: "Aucun", style: .severity, symbol: "face.dashed"),
                cat("symptom_diarrhea", "Diarrhée", "Digestif & autres", hk: "HKCategoryTypeIdentifierDiarrhea", demoText: "Aucun", style: .severity, symbol: "drop.fill"),
                cat("symptom_constipation", "Constipation", "Digestif & autres", hk: "HKCategoryTypeIdentifierConstipation", demoText: "Aucun", style: .severity, symbol: "circle.dashed"),
                cat("symptom_bloating", "Ballonnements", "Digestif & autres", hk: "HKCategoryTypeIdentifierBloating", demoText: "Aucun", style: .severity, symbol: "circle.fill"),
                cat("symptom_abdominalCramps", "Crampes abdominales", "Digestif & autres", hk: "HKCategoryTypeIdentifierAbdominalCramps", demoText: "Aucun", style: .severity, symbol: "figure.stand"),
                cat("symptom_heartburn", "Brûlures d’estomac", "Digestif & autres", hk: "HKCategoryTypeIdentifierHeartburn", demoText: "Aucun", style: .severity, symbol: "flame.fill"),
                cat("symptom_appetiteChanges", "Changements d’appétit", "Digestif & autres", hk: "HKCategoryTypeIdentifierAppetiteChanges", demoText: "Aucun", style: .severity, symbol: "fork.knife"),
                cat("symptom_acne", "Modifications cutanées / acné", "Digestif & autres", hk: "HKCategoryTypeIdentifierAcne", demoText: "Aucun", style: .severity, symbol: "face.smiling"),
                cat("symptom_hairLoss", "Perte de cheveux", "Digestif & autres", hk: "HKCategoryTypeIdentifierHairLoss", demoText: "Aucun", style: .severity, symbol: "person.fill"),
                cat("symptom_vaginalDryness", "Sécheresse vaginale", "Digestif & autres", hk: "HKCategoryTypeIdentifierVaginalDryness", demoText: "Aucun", style: .severity, symbol: "drop.circle.fill"),
                cat("symptom_memoryLapse", "Troubles de la mémoire", "Digestif & autres", hk: "HKCategoryTypeIdentifierMemoryLapse", demoText: "Aucun", style: .severity, symbol: "brain.head.profile"),
                cat("symptom_moodChanges", "Sautes d’humeur", "Digestif & autres", hk: "HKCategoryTypeIdentifierMoodChanges", demoText: "Aucun", style: .severity, symbol: "face.smiling")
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
                special("medicationDoses", "Médicaments (prises)", "Suivi quotidien", kind: .manual, demoText: "2 prises aujourd’hui", symbol: "pills.fill", note: "Journal local. L’API Médicaments d’Apple ne permet pas l’écriture générique de doses sans concept de médicament."),
                special("supplements", "Vitamines & compléments", "Suivi quotidien", kind: .manual, demoText: "1 prise aujourd’hui", symbol: "leaf.fill", note: "Journal local synchronisable manuellement avec vos habitudes."),
                cat("handwashing", "Lavage des mains (minuteur 20 s)", "Suivi quotidien", hk: "HKCategoryTypeIdentifierHandwashingEvent", demoText: "3 validations", style: .duration, symbol: "hands.sparkles.fill"),
                cat("toothbrushing", "Brossage des dents", "Suivi quotidien", hk: "HKCategoryTypeIdentifierToothbrushingEvent", demoText: "2 validations", style: .duration, symbol: "mouth.fill"),
                q("bloodAlcoholContent", "Taux d’alcoolémie", "Suivi quotidien", "%", hk: "HKQuantityTypeIdentifierBloodAlcoholContent", demo: 0.0, symbol: "car.fill", writable: true),
                q("alcoholicBeverages", "Nombre de verres d’alcool", "Suivi quotidien", "verres", hk: "HKQuantityTypeIdentifierNumberOfAlcoholicBeverages", demo: 0, symbol: "wineglass.fill", writable: true),
                q("insulinDelivery", "Consommation d’insuline", "Suivi quotidien", "UI", hk: "HKQuantityTypeIdentifierInsulinDelivery", demo: 0, symbol: "syringe.fill", writable: true)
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
