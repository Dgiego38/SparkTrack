import Foundation

// MARK: - Catégories de nutriments

enum NutrientCategory: String, Codable, CaseIterable, Identifiable {
    case base
    case macro
    case vitamin
    case mineral

    var id: String { rawValue }

    var label: String {
        switch self {
        case .base: return "Base & hydratation"
        case .macro: return "Macronutriments"
        case .vitamin: return "Vitamines"
        case .mineral: return "Minéraux"
        }
    }

    var shortLabel: String {
        switch self {
        case .base: return "Base"
        case .macro: return "Macros"
        case .vitamin: return "Vitamines"
        case .mineral: return "Minéraux"
        }
    }

    var icon: String {
        switch self {
        case .base: return "drop.fill"
        case .macro: return "flame.fill"
        case .vitamin: return "sun.max.fill"
        case .mineral: return "bolt.fill"
        }
    }

    var accent: AccentToken {
        switch self {
        case .base: return .cyan
        case .macro: return .mint
        case .vitamin: return .amber
        case .mineral: return .sky
        }
    }
}

// MARK: - Valeurs nutritionnelles

struct NutrientValues: Codable, Equatable {
    var values: [String: Double]

    init(_ values: [String: Double] = [:]) {
        self.values = values
    }

    subscript(id: String) -> Double {
        get { values[id] ?? 0 }
        set { values[id] = newValue }
    }

    var calories: Double { self["calories"] }
    var water: Double { self["water"] }
    var caffeine: Double { self["caffeine"] }
    var protein: Double { self["protein"] }
    var carbs: Double { self["carbs"] }
    var fat: Double { self["fatTotal"] }

    mutating func add(_ other: NutrientValues) {
        for (key, value) in other.values where value != 0 {
            values[key, default: 0] += value
        }
    }

    func scaled(by factor: Double) -> NutrientValues {
        var copy = self
        for key in copy.values.keys {
            copy.values[key] = (copy.values[key] ?? 0) * factor
        }
        return copy
    }

    func merging(_ other: NutrientValues) -> NutrientValues {
        var copy = self
        copy.add(other)
        return copy
    }
}

// MARK: - Définition d'un nutriment

struct NutrientDefinition: Identifiable, Hashable {
    let id: String
    let name: String
    let unit: String
    let category: NutrientCategory
    let hkIdentifier: String?
    let decimals: Int
    let demoValue: Double
    let goal: Double?
    let note: String?

    init(
        id: String,
        name: String,
        unit: String,
        category: NutrientCategory,
        hkIdentifier: String?,
        decimals: Int = 0,
        demoValue: Double = 0,
        goal: Double? = nil,
        note: String? = nil
    ) {
        self.id = id
        self.name = name
        self.unit = unit
        self.category = category
        self.hkIdentifier = hkIdentifier
        self.decimals = decimals
        self.demoValue = demoValue
        self.goal = goal
        self.note = note
    }

    func formatted(_ value: Double) -> String {
        HealthFormatter.number(value, decimals: decimals)
    }

    func formattedWithUnit(_ value: Double) -> String {
        let formatted = self.formatted(value)
        return unit.isEmpty ? formatted : "\(formatted) \(unit)"
    }
}

// MARK: - Catalogue des 40 métriques nutritionnelles

enum NutrientCatalog {
    static let base: [NutrientDefinition] = [
        NutrientDefinition(id: "calories", name: "Calories consommées", unit: "kcal", category: .base, hkIdentifier: "HKQuantityTypeIdentifierDietaryEnergyConsumed", decimals: 0, demoValue: 1480, goal: 2400),
        NutrientDefinition(id: "water", name: "Eau", unit: "ml", category: .base, hkIdentifier: "HKQuantityTypeIdentifierDietaryWater", decimals: 0, demoValue: 1500, goal: 2500),
        NutrientDefinition(id: "caffeine", name: "Caféine", unit: "mg", category: .base, hkIdentifier: "HKQuantityTypeIdentifierDietaryCaffeine", decimals: 0, demoValue: 80, goal: 400)
    ]

    static let macros: [NutrientDefinition] = [
        NutrientDefinition(id: "protein", name: "Protéines", unit: "g", category: .macro, hkIdentifier: "HKQuantityTypeIdentifierDietaryProtein", decimals: 1, demoValue: 108, goal: 160),
        NutrientDefinition(id: "carbs", name: "Glucides", unit: "g", category: .macro, hkIdentifier: "HKQuantityTypeIdentifierDietaryCarbohydrates", decimals: 1, demoValue: 162, goal: 260),
        NutrientDefinition(id: "fiber", name: "Fibres", unit: "g", category: .macro, hkIdentifier: "HKQuantityTypeIdentifierDietaryFiber", decimals: 1, demoValue: 24, goal: 30),
        NutrientDefinition(id: "sugar", name: "Sucres", unit: "g", category: .macro, hkIdentifier: "HKQuantityTypeIdentifierDietarySugar", decimals: 1, demoValue: 34, goal: 50),
        NutrientDefinition(id: "fatTotal", name: "Lipides totaux", unit: "g", category: .macro, hkIdentifier: "HKQuantityTypeIdentifierDietaryFatTotal", decimals: 1, demoValue: 46, goal: 80),
        NutrientDefinition(id: "fatSaturated", name: "Graisses saturées", unit: "g", category: .macro, hkIdentifier: "HKQuantityTypeIdentifierDietaryFatSaturated", decimals: 1, demoValue: 11, goal: 22),
        NutrientDefinition(id: "fatMonounsaturated", name: "Graisses mono-insaturées", unit: "g", category: .macro, hkIdentifier: "HKQuantityTypeIdentifierDietaryFatMonounsaturated", decimals: 1, demoValue: 21),
        NutrientDefinition(id: "fatPolyunsaturated", name: "Graisses poly-insaturées", unit: "g", category: .macro, hkIdentifier: "HKQuantityTypeIdentifierDietaryFatPolyunsaturated", decimals: 1, demoValue: 10),
        NutrientDefinition(id: "cholesterol", name: "Cholestérol", unit: "mg", category: .macro, hkIdentifier: "HKQuantityTypeIdentifierDietaryCholesterol", decimals: 0, demoValue: 165, goal: 300),
        NutrientDefinition(id: "alcohol", name: "Alcool", unit: "g", category: .macro, hkIdentifier: nil, decimals: 1, demoValue: 0, goal: 20, note: "Saisie locale : HealthKit expose les verres d’alcool, pas les grammes.")
    ]

    static let vitamins: [NutrientDefinition] = [
        NutrientDefinition(id: "vitaminA", name: "Vitamine A", unit: "µg", category: .vitamin, hkIdentifier: "HKQuantityTypeIdentifierDietaryVitaminA", decimals: 0, demoValue: 780),
        NutrientDefinition(id: "vitaminB1", name: "Vitamine B1 (thiamine)", unit: "mg", category: .vitamin, hkIdentifier: "HKQuantityTypeIdentifierDietaryThiamin", decimals: 2, demoValue: 1.3),
        NutrientDefinition(id: "vitaminB2", name: "Vitamine B2 (riboflavine)", unit: "mg", category: .vitamin, hkIdentifier: "HKQuantityTypeIdentifierDietaryRiboflavin", decimals: 2, demoValue: 1.5),
        NutrientDefinition(id: "vitaminB3", name: "Vitamine B3 (niacine)", unit: "mg", category: .vitamin, hkIdentifier: "HKQuantityTypeIdentifierDietaryNiacin", decimals: 1, demoValue: 17),
        NutrientDefinition(id: "vitaminB5", name: "Vitamine B5 (pantothénique)", unit: "mg", category: .vitamin, hkIdentifier: "HKQuantityTypeIdentifierDietaryPantothenicAcid", decimals: 1, demoValue: 5.8),
        NutrientDefinition(id: "vitaminB6", name: "Vitamine B6", unit: "mg", category: .vitamin, hkIdentifier: "HKQuantityTypeIdentifierDietaryVitaminB6", decimals: 2, demoValue: 1.8),
        NutrientDefinition(id: "vitaminB7", name: "Vitamine B7 (biotine)", unit: "µg", category: .vitamin, hkIdentifier: "HKQuantityTypeIdentifierDietaryBiotin", decimals: 0, demoValue: 32),
        NutrientDefinition(id: "vitaminB9", name: "Vitamine B9 (folate)", unit: "µg", category: .vitamin, hkIdentifier: "HKQuantityTypeIdentifierDietaryFolate", decimals: 0, demoValue: 390),
        NutrientDefinition(id: "vitaminB12", name: "Vitamine B12", unit: "µg", category: .vitamin, hkIdentifier: "HKQuantityTypeIdentifierDietaryVitaminB12", decimals: 2, demoValue: 4.5),
        NutrientDefinition(id: "vitaminC", name: "Vitamine C", unit: "mg", category: .vitamin, hkIdentifier: "HKQuantityTypeIdentifierDietaryVitaminC", decimals: 0, demoValue: 95),
        NutrientDefinition(id: "vitaminD", name: "Vitamine D", unit: "µg", category: .vitamin, hkIdentifier: "HKQuantityTypeIdentifierDietaryVitaminD", decimals: 1, demoValue: 20),
        NutrientDefinition(id: "vitaminE", name: "Vitamine E", unit: "mg", category: .vitamin, hkIdentifier: "HKQuantityTypeIdentifierDietaryVitaminE", decimals: 1, demoValue: 12),
        NutrientDefinition(id: "vitaminK", name: "Vitamine K", unit: "µg", category: .vitamin, hkIdentifier: "HKQuantityTypeIdentifierDietaryVitaminK", decimals: 0, demoValue: 85)
    ]

    static let minerals: [NutrientDefinition] = [
        NutrientDefinition(id: "calcium", name: "Calcium", unit: "mg", category: .mineral, hkIdentifier: "HKQuantityTypeIdentifierDietaryCalcium", decimals: 0, demoValue: 910),
        NutrientDefinition(id: "chloride", name: "Chlorure", unit: "mg", category: .mineral, hkIdentifier: "HKQuantityTypeIdentifierDietaryChloride", decimals: 0, demoValue: 2150),
        NutrientDefinition(id: "chromium", name: "Chrome", unit: "µg", category: .mineral, hkIdentifier: "HKQuantityTypeIdentifierDietaryChromium", decimals: 0, demoValue: 32),
        NutrientDefinition(id: "copper", name: "Cuivre", unit: "mg", category: .mineral, hkIdentifier: "HKQuantityTypeIdentifierDietaryCopper", decimals: 2, demoValue: 1.1),
        NutrientDefinition(id: "iron", name: "Fer", unit: "mg", category: .mineral, hkIdentifier: "HKQuantityTypeIdentifierDietaryIron", decimals: 1, demoValue: 13),
        NutrientDefinition(id: "iodine", name: "Iode", unit: "µg", category: .mineral, hkIdentifier: "HKQuantityTypeIdentifierDietaryIodine", decimals: 0, demoValue: 140),
        NutrientDefinition(id: "magnesium", name: "Magnésium", unit: "mg", category: .mineral, hkIdentifier: "HKQuantityTypeIdentifierDietaryMagnesium", decimals: 0, demoValue: 365),
        NutrientDefinition(id: "manganese", name: "Manganèse", unit: "mg", category: .mineral, hkIdentifier: "HKQuantityTypeIdentifierDietaryManganese", decimals: 2, demoValue: 2.1),
        NutrientDefinition(id: "molybdenum", name: "Molybdène", unit: "µg", category: .mineral, hkIdentifier: "HKQuantityTypeIdentifierDietaryMolybdenum", decimals: 0, demoValue: 42),
        NutrientDefinition(id: "phosphorus", name: "Phosphore", unit: "mg", category: .mineral, hkIdentifier: "HKQuantityTypeIdentifierDietaryPhosphorus", decimals: 0, demoValue: 1050),
        NutrientDefinition(id: "potassium", name: "Potassium", unit: "mg", category: .mineral, hkIdentifier: "HKQuantityTypeIdentifierDietaryPotassium", decimals: 0, demoValue: 3200),
        NutrientDefinition(id: "selenium", name: "Sélénium", unit: "µg", category: .mineral, hkIdentifier: "HKQuantityTypeIdentifierDietarySelenium", decimals: 0, demoValue: 60),
        NutrientDefinition(id: "sodium", name: "Sodium", unit: "mg", category: .mineral, hkIdentifier: "HKQuantityTypeIdentifierDietarySodium", decimals: 0, demoValue: 1680),
        NutrientDefinition(id: "zinc", name: "Zinc", unit: "mg", category: .mineral, hkIdentifier: "HKQuantityTypeIdentifierDietaryZinc", decimals: 1, demoValue: 10.5)
    ]

    static let all: [NutrientDefinition] = base + macros + vitamins + minerals

    static func definitions(for category: NutrientCategory) -> [NutrientDefinition] {
        switch category {
        case .base: return base
        case .macro: return macros
        case .vitamin: return vitamins
        case .mineral: return minerals
        }
    }

    static func definition(for id: String) -> NutrientDefinition? {
        all.first { $0.id == id }
    }

    static var demoValues: NutrientValues {
        var values: [String: Double] = [:]
        for definition in all {
            values[definition.id] = definition.demoValue
        }
        return NutrientValues(values)
    }
}

// MARK: - Entrée du journal

struct NutritionEntry: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var moment: String
    var name: String
    var date: Date = Date()
    var source: String
    var icon: String
    var nutrients: NutrientValues

    var calories: Double { nutrients.calories }
    var protein: Double { nutrients.protein }
    var carbs: Double { nutrients.carbs }
    var fat: Double { nutrients.fat }

    var timeLabel: String {
        HealthFormatter.time(date)
    }

    static var demoMeals: [NutritionEntry] {
        let calendar = Calendar.current
        let today = Date()
        func at(_ hour: Int, _ minute: Int) -> Date {
            calendar.date(bySettingHour: hour, minute: minute, second: 0, of: today) ?? today
        }
        return [
            NutritionEntry(
                moment: MealMoment.breakfast.rawValue,
                name: "Porridge avoine, myrtilles & whey (320 g)",
                date: at(8, 10),
                source: "Recherche",
                icon: "🥣",
                nutrients: NutrientValues([
                    "calories": 520, "protein": 38, "carbs": 66, "fiber": 8, "sugar": 12,
                    "fatTotal": 10, "fatSaturated": 2, "fatMonounsaturated": 3, "fatPolyunsaturated": 4,
                    "cholesterol": 12, "water": 120, "caffeine": 0, "calcium": 180, "magnesium": 90,
                    "potassium": 420, "vitaminC": 8, "vitaminD": 1.2
                ])
            ),
            NutritionEntry(
                moment: MealMoment.snack.rawValue,
                name: "Expresso double (60 ml • 80 mg caféine)",
                date: at(8, 25),
                source: "Scan QR",
                icon: "☕",
                nutrients: NutrientValues([
                    "calories": 5, "protein": 0, "carbs": 1, "fiber": 0, "sugar": 0,
                    "fatTotal": 0, "fatSaturated": 0, "water": 60, "caffeine": 80,
                    "potassium": 49, "magnesium": 3
                ])
            ),
            NutritionEntry(
                moment: MealMoment.lunch.rawValue,
                name: "Filet de dinde, patate douce & légumes (410 g)",
                date: at(12, 40),
                source: "Recherche",
                icon: "🍽️",
                nutrients: NutrientValues([
                    "calories": 695, "protein": 52, "carbs": 72, "fiber": 9, "sugar": 14,
                    "fatTotal": 22, "fatSaturated": 5, "fatMonounsaturated": 8, "fatPolyunsaturated": 6,
                    "cholesterol": 96, "water": 220, "calcium": 120, "iron": 4.2,
                    "magnesium": 95, "potassium": 980, "vitaminA": 480, "vitaminC": 42
                ])
            ),
            NutritionEntry(
                moment: MealMoment.snack.rawValue,
                name: "Yaourt grec nature & noix (180 g)",
                date: at(16, 15),
                source: "Code-barres",
                icon: "🥛",
                nutrients: NutrientValues([
                    "calories": 260, "protein": 18, "carbs": 23, "fiber": 2, "sugar": 8,
                    "fatTotal": 14, "fatSaturated": 4, "fatMonounsaturated": 5, "fatPolyunsaturated": 4,
                    "cholesterol": 57, "water": 120, "calcium": 210, "magnesium": 45,
                    "potassium": 310, "vitaminB12": 1.1, "vitaminD": 0.4
                ])
            )
        ]
    }
}

// MARK: - État nutritionnel du jour

struct NutritionState: Codable, Equatable {
    var totals: NutrientValues = NutrientValues()
    var goalCalories: Double = 2400
    var goalWaterML: Double = 2500
    var meals: [NutritionEntry] = []

    mutating func add(_ entry: NutritionEntry) {
        totals.add(entry.nutrients)
        meals.insert(entry, at: 0)
    }

    var calorieProgress: Double {
        guard goalCalories > 0 else { return 0 }
        return min(max(totals.calories / goalCalories, 0), 1.2)
    }

    var waterProgress: Double {
        guard goalWaterML > 0 else { return 0 }
        return min(max(totals.water / goalWaterML, 0), 1.2)
    }

    static var demo: NutritionState {
        var state = NutritionState()
        state.totals = NutrientCatalog.demoValues
        state.meals = NutritionEntry.demoMeals
        return state
    }
}

// MARK: - Base d'aliments réels (valeurs pour 100 g ou 100 ml)

struct FoodItem: Identifiable, Equatable {
    let id: String
    let emoji: String
    let name: String
    let unit: String
    let defaultQuantity: Double
    let per100: NutrientValues

    func nutrients(for quantity: Double) -> NutrientValues {
        per100.scaled(by: max(quantity, 0) / 100)
    }

    func entry(quantity: Double, moment: MealMoment) -> NutritionEntry {
        NutritionEntry(
            moment: moment.rawValue,
            name: "\(name) (\(HealthFormatter.number(quantity, decimals: 0)) \(unit))",
            source: "Recherche intelligente",
            icon: emoji,
            nutrients: nutrients(for: quantity)
        )
    }
}

enum FoodDatabase {
    static let items: [FoodItem] = [
        FoodItem(id: "poulet", emoji: "🍗", name: "Blanc de poulet grillé", unit: "g", defaultQuantity: 150, per100: NutrientValues([
            "calories": 165, "water": 65, "protein": 31, "carbs": 0, "fiber": 0, "sugar": 0,
            "fatTotal": 3.6, "fatSaturated": 1.0, "fatMonounsaturated": 1.2, "fatPolyunsaturated": 0.8,
            "cholesterol": 85, "vitaminB3": 13.7, "vitaminB6": 0.6, "vitaminB12": 0.34,
            "calcium": 15, "iron": 1.0, "magnesium": 29, "phosphorus": 228, "potassium": 256,
            "selenium": 27.6, "sodium": 74, "zinc": 1.0
        ])),
        FoodItem(id: "riz", emoji: "🍚", name: "Riz basmati cuit", unit: "g", defaultQuantity: 180, per100: NutrientValues([
            "calories": 130, "water": 68, "protein": 2.7, "carbs": 28.2, "fiber": 0.4, "sugar": 0.1,
            "fatTotal": 0.3, "fatSaturated": 0.08, "fatMonounsaturated": 0.09, "fatPolyunsaturated": 0.08,
            "vitaminB1": 0.07, "vitaminB3": 1.5, "vitaminB9": 8, "calcium": 10, "iron": 0.4,
            "magnesium": 12, "phosphorus": 43, "potassium": 35, "selenium": 7.5, "zinc": 0.49
        ])),
        FoodItem(id: "oeuf", emoji: "🥚", name: "Œuf entier cuit (1 œuf ≈ 60 g)", unit: "g", defaultQuantity: 120, per100: NutrientValues([
            "calories": 155, "water": 75, "protein": 12.6, "carbs": 1.1, "fiber": 0, "sugar": 1.1,
            "fatTotal": 10.6, "fatSaturated": 3.3, "fatMonounsaturated": 4.1, "fatPolyunsaturated": 1.4,
            "cholesterol": 373, "vitaminA": 149, "vitaminB2": 0.51, "vitaminB5": 1.4,
            "vitaminB9": 44, "vitaminB12": 1.11, "vitaminD": 2.2, "vitaminE": 1.03,
            "calcium": 50, "iron": 1.2, "magnesium": 10, "phosphorus": 172, "potassium": 126,
            "selenium": 30.8, "sodium": 124, "zinc": 1.05
        ])),
        FoodItem(id: "avocat", emoji: "🥑", name: "Avocat frais", unit: "g", defaultQuantity: 100, per100: NutrientValues([
            "calories": 160, "water": 73, "protein": 2.0, "carbs": 8.5, "fiber": 6.7, "sugar": 0.7,
            "fatTotal": 14.7, "fatSaturated": 2.1, "fatMonounsaturated": 9.8, "fatPolyunsaturated": 1.8,
            "vitaminB5": 1.39, "vitaminB6": 0.26, "vitaminB9": 81, "vitaminC": 10, "vitaminE": 2.07,
            "vitaminK": 21, "calcium": 12, "copper": 0.19, "iron": 0.55, "magnesium": 29,
            "phosphorus": 52, "potassium": 485, "zinc": 0.64
        ])),
        FoodItem(id: "banane", emoji: "🍌", name: "Banane mûre", unit: "g", defaultQuantity: 120, per100: NutrientValues([
            "calories": 89, "water": 75, "protein": 1.1, "carbs": 22.8, "fiber": 2.6, "sugar": 12.2,
            "fatTotal": 0.3, "fatSaturated": 0.11, "fatMonounsaturated": 0.03, "fatPolyunsaturated": 0.07,
            "vitaminB6": 0.37, "vitaminB9": 20, "vitaminC": 8.7, "calcium": 5, "iron": 0.26,
            "magnesium": 27, "phosphorus": 22, "potassium": 358, "selenium": 1.0, "zinc": 0.15
        ])),
        FoodItem(id: "saumon", emoji: "🐟", name: "Pavé de saumon cuit", unit: "g", defaultQuantity: 140, per100: NutrientValues([
            "calories": 206, "water": 64, "protein": 22.1, "carbs": 0, "fiber": 0, "sugar": 0,
            "fatTotal": 12.4, "fatSaturated": 2.5, "fatMonounsaturated": 4.4, "fatPolyunsaturated": 4.4,
            "cholesterol": 63, "vitaminA": 58, "vitaminB3": 8.0, "vitaminB6": 0.65, "vitaminB12": 2.8,
            "vitaminD": 13.1, "calcium": 15, "iron": 0.34, "magnesium": 27, "phosphorus": 252,
            "potassium": 384, "selenium": 41.4, "sodium": 61, "zinc": 0.43
        ])),
        FoodItem(id: "avoine", emoji: "🌾", name: "Flocons d'avoine", unit: "g", defaultQuantity: 80, per100: NutrientValues([
            "calories": 379, "water": 8, "protein": 13.2, "carbs": 67.7, "fiber": 10.1, "sugar": 1.0,
            "fatTotal": 6.5, "fatSaturated": 1.1, "fatMonounsaturated": 2.0, "fatPolyunsaturated": 2.3,
            "vitaminB1": 0.46, "vitaminB5": 1.1, "vitaminB9": 32, "calcium": 52, "copper": 0.39,
            "iron": 4.25, "magnesium": 138, "manganese": 3.63, "phosphorus": 410,
            "potassium": 362, "selenium": 28.9, "zinc": 3.64
        ])),
        FoodItem(id: "pain", emoji: "🍞", name: "Pain complet au levain", unit: "g", defaultQuantity: 80, per100: NutrientValues([
            "calories": 247, "water": 38, "protein": 12.9, "carbs": 41.3, "fiber": 6.8, "sugar": 4.3,
            "fatTotal": 3.4, "fatSaturated": 0.7, "fatMonounsaturated": 0.6, "fatPolyunsaturated": 1.6,
            "vitaminB1": 0.39, "vitaminB3": 4.4, "vitaminB9": 42, "calcium": 107, "iron": 2.47,
            "magnesium": 75, "manganese": 2.13, "phosphorus": 212, "potassium": 254,
            "selenium": 25.4, "sodium": 455, "zinc": 1.76
        ])),
        FoodItem(id: "huile_olive", emoji: "🫒", name: "Huile d'olive vierge extra", unit: "ml", defaultQuantity: 15, per100: NutrientValues([
            "calories": 884, "protein": 0, "carbs": 0, "fiber": 0, "sugar": 0,
            "fatTotal": 100, "fatSaturated": 13.8, "fatMonounsaturated": 73, "fatPolyunsaturated": 10.5,
            "vitaminE": 14.35, "vitaminK": 60.2, "iron": 0.56, "sodium": 2
        ])),
        FoodItem(id: "cafe", emoji: "☕", name: "Café expresso noir", unit: "ml", defaultQuantity: 60, per100: NutrientValues([
            "calories": 2, "water": 98, "caffeine": 133, "protein": 0.1, "carbs": 0, "fiber": 0,
            "sugar": 0, "fatTotal": 0, "fatSaturated": 0, "vitaminB2": 0.08, "vitaminB3": 0.7,
            "vitaminB5": 0.25, "vitaminB9": 2, "calcium": 2, "magnesium": 3, "phosphorus": 3,
            "potassium": 49, "sodium": 2
        ])),
        FoodItem(id: "eau", emoji: "💧", name: "Eau minérale naturelle", unit: "ml", defaultQuantity: 500, per100: NutrientValues([
            "water": 100, "calcium": 8, "magnesium": 2.6, "potassium": 0.6, "sodium": 0.7
        ])),
        FoodItem(id: "lait", emoji: "🥛", name: "Lait demi-écrémé", unit: "ml", defaultQuantity: 250, per100: NutrientValues([
            "calories": 46, "water": 89, "protein": 3.3, "carbs": 4.8, "fiber": 0, "sugar": 4.8,
            "fatTotal": 1.6, "fatSaturated": 1.0, "fatMonounsaturated": 0.4, "fatPolyunsaturated": 0.06,
            "cholesterol": 7, "vitaminA": 21, "vitaminB2": 0.18, "vitaminB12": 0.45, "vitaminD": 0.05,
            "calcium": 120, "iodine": 16, "magnesium": 11, "phosphorus": 95, "potassium": 155,
            "selenium": 2.2, "sodium": 44, "zinc": 0.4
        ])),
        FoodItem(id: "pates", emoji: "🍝", name: "Pâtes complètes cuites", unit: "g", defaultQuantity: 200, per100: NutrientValues([
            "calories": 124, "water": 67, "protein": 5.3, "carbs": 26.5, "fiber": 3.9, "sugar": 0.8,
            "fatTotal": 0.5, "fatSaturated": 0.1, "fatMonounsaturated": 0.08, "fatPolyunsaturated": 0.2,
            "vitaminB1": 0.11, "vitaminB3": 1.2, "vitaminB9": 12, "calcium": 15, "copper": 0.17,
            "iron": 1.06, "magnesium": 42, "manganese": 1.38, "phosphorus": 112,
            "potassium": 88, "selenium": 25.9, "zinc": 0.81
        ])),
        FoodItem(id: "pomme", emoji: "🍎", name: "Pomme fraîche avec peau", unit: "g", defaultQuantity: 160, per100: NutrientValues([
            "calories": 52, "water": 86, "protein": 0.3, "carbs": 13.8, "fiber": 2.4, "sugar": 10.4,
            "fatTotal": 0.2, "fatSaturated": 0.03, "fatMonounsaturated": 0.01, "fatPolyunsaturated": 0.05,
            "vitaminC": 4.6, "vitaminE": 0.18, "vitaminK": 2.2, "calcium": 6, "iron": 0.12,
            "magnesium": 5, "phosphorus": 11, "potassium": 107, "zinc": 0.04
        ])),
        FoodItem(id: "brocoli", emoji: "🥦", name: "Brocoli cuit vapeur", unit: "g", defaultQuantity: 150, per100: NutrientValues([
            "calories": 35, "water": 89, "protein": 2.4, "carbs": 7.2, "fiber": 3.3, "sugar": 1.4,
            "fatTotal": 0.4, "fatSaturated": 0.08, "fatMonounsaturated": 0.03, "fatPolyunsaturated": 0.17,
            "vitaminA": 77, "vitaminB6": 0.2, "vitaminB9": 108, "vitaminC": 64.9,
            "vitaminE": 1.45, "vitaminK": 141.1, "calcium": 40, "iron": 0.67,
            "magnesium": 21, "phosphorus": 67, "potassium": 293, "selenium": 1.6, "sodium": 41, "zinc": 0.45
        ])),
        FoodItem(id: "steak", emoji: "🥩", name: "Steak haché 5 % MG grillé", unit: "g", defaultQuantity: 130, per100: NutrientValues([
            "calories": 158, "water": 68, "protein": 26.5, "carbs": 0, "fiber": 0, "sugar": 0,
            "fatTotal": 5.2, "fatSaturated": 2.2, "fatMonounsaturated": 2.1, "fatPolyunsaturated": 0.3,
            "cholesterol": 75, "vitaminB3": 6.2, "vitaminB6": 0.44, "vitaminB12": 2.65,
            "calcium": 12, "iron": 2.85, "magnesium": 24, "phosphorus": 215,
            "potassium": 345, "selenium": 21.5, "sodium": 68, "zinc": 5.8
        ]))
    ]

    static func search(_ query: String) -> [FoodItem] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return items }
        return items.filter {
            $0.name.localizedCaseInsensitiveContains(trimmed)
                || $0.id.localizedCaseInsensitiveContains(trimmed)
        }
    }
}

// MARK: - Produits scannés (EAN-13 / QR)

struct BarcodeProduct: Identifiable, Equatable {
    var id: String { ean }
    let ean: String
    let brand: String
    let name: String
    let servingLabel: String
    let nutriScore: String
    let accent: AccentToken
    let icon: String
    let nutrients: NutrientValues

    func entry(moment: MealMoment) -> NutritionEntry {
        NutritionEntry(
            moment: moment.rawValue,
            name: "\(name) — \(servingLabel)",
            source: "Code-barres / QR",
            icon: icon,
            nutrients: nutrients
        )
    }
}

enum BarcodeDatabase {
    static let products: [BarcodeProduct] = [
        BarcodeProduct(
            ean: "3017620422003", brand: "Fermes Bio",
            name: "Yaourt Grec Nature 0 %", servingLabel: "1 pot (150 g)",
            nutriScore: "A", accent: .mint, icon: "🥛",
            nutrients: NutrientValues([
                "calories": 92, "water": 120, "protein": 15.5, "carbs": 6.0, "fiber": 0, "sugar": 6.0,
                "fatTotal": 0.4, "fatSaturated": 0.2, "fatMonounsaturated": 0.1, "fatPolyunsaturated": 0.05,
                "cholesterol": 5, "vitaminA": 12, "vitaminB2": 0.35, "vitaminB12": 1.1,
                "calcium": 185, "magnesium": 18, "phosphorus": 210, "potassium": 220, "selenium": 14,
                "sodium": 55, "zinc": 0.9
            ])
        ),
        BarcodeProduct(
            ean: "7622210449283", brand: "Pulse Nutrition",
            name: "Barre Protéinée Chocolat & Cacahuète", servingLabel: "1 barre (60 g)",
            nutriScore: "B", accent: .green, icon: "🍫",
            nutrients: NutrientValues([
                "calories": 228, "water": 5, "caffeine": 6, "protein": 20.4, "carbs": 18.5,
                "fiber": 6.2, "sugar": 2.1, "fatTotal": 8.4, "fatSaturated": 3.1,
                "fatMonounsaturated": 3.4, "fatPolyunsaturated": 1.5, "cholesterol": 8,
                "vitaminA": 40, "vitaminB3": 3.2, "vitaminB12": 0.6, "vitaminC": 12,
                "calcium": 140, "iron": 2.4, "magnesium": 68, "potassium": 260,
                "selenium": 9, "sodium": 165, "zinc": 1.8
            ])
        ),
        BarcodeProduct(
            ean: "3502110009449", brand: "Vergers Pressés",
            name: "Pur Jus d'Orange Pressé", servingLabel: "1 verre (250 ml)",
            nutriScore: "C", accent: .amber, icon: "🍊",
            nutrients: NutrientValues([
                "calories": 112, "water": 220, "protein": 1.8, "carbs": 24.5, "fiber": 0.8,
                "sugar": 21.0, "fatTotal": 0.3, "fatSaturated": 0.05, "fatMonounsaturated": 0.06,
                "fatPolyunsaturated": 0.08, "vitaminA": 25, "vitaminB1": 0.22, "vitaminB9": 75,
                "vitaminC": 115, "calcium": 28, "magnesium": 27, "phosphorus": 42,
                "potassium": 460, "selenium": 1, "sodium": 4, "zinc": 0.15
            ])
        ),
        BarcodeProduct(
            ean: "3256224189012", brand: "Nature & Graines",
            name: "Amandes Entières Grillées sans sel", servingLabel: "1 portion (30 g)",
            nutriScore: "A", accent: .mint, icon: "🌰",
            nutrients: NutrientValues([
                "calories": 178, "water": 1, "protein": 6.4, "carbs": 2.8, "fiber": 3.7,
                "sugar": 1.2, "fatTotal": 15.2, "fatSaturated": 1.2, "fatMonounsaturated": 9.6,
                "fatPolyunsaturated": 3.7, "vitaminB2": 0.34, "vitaminE": 7.7,
                "calcium": 80, "copper": 0.31, "iron": 1.1, "magnesium": 81,
                "manganese": 0.68, "phosphorus": 145, "potassium": 220, "selenium": 1.2, "zinc": 0.95
            ])
        ),
        BarcodeProduct(
            ean: "3046920029759", brand: "Cacao Grand Cru",
            name: "Chocolat Noir 85 % Cacao", servingLabel: "2 carrés (20 g)",
            nutriScore: "C", accent: .amber, icon: "🍫",
            nutrients: NutrientValues([
                "calories": 118, "caffeine": 18, "protein": 2.1, "carbs": 4.4, "fiber": 2.6,
                "sugar": 2.8, "fatTotal": 9.8, "fatSaturated": 5.9, "fatMonounsaturated": 3.1,
                "fatPolyunsaturated": 0.3, "calcium": 16, "copper": 0.38, "iron": 2.4,
                "magnesium": 48, "manganese": 0.42, "phosphorus": 64, "potassium": 148,
                "selenium": 1.8, "sodium": 6, "zinc": 0.72
            ])
        ),
        BarcodeProduct(
            ean: "9002490205973", brand: "Spark Energy",
            name: "Boisson Énergisante Sans Sucre", servingLabel: "1 canette (250 ml)",
            nutriScore: "D", accent: .orange, icon: "🥤",
            nutrients: NutrientValues([
                "calories": 8, "water": 245, "caffeine": 80, "protein": 0.2, "carbs": 1.2,
                "fiber": 0, "sugar": 0, "fatTotal": 0, "fatSaturated": 0, "fatMonounsaturated": 0,
                "fatPolyunsaturated": 0, "vitaminB2": 1.4, "vitaminB3": 18.0, "vitaminB5": 5.0,
                "vitaminB6": 2.0, "vitaminB12": 2.5, "calcium": 12, "magnesium": 10,
                "phosphorus": 5, "potassium": 15, "sodium": 105
            ])
        )
    ]

    static func product(for code: String) -> BarcodeProduct? {
        products.first { $0.ean == code }
    }
}
