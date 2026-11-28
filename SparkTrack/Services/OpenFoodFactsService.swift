import Foundation

// MARK: - Open Food Facts

enum OpenFoodFactsError: LocalizedError {
    case invalidBarcode
    case notFound
    case invalidResponse
    case network(String)

    var errorDescription: String? {
        switch self {
        case .invalidBarcode:
            return "Code-barres invalide. Utilisez au moins 8 chiffres (EAN-8, EAN-13, UPC)."
        case .notFound:
            return "Produit introuvable dans Open Food Facts. Vous pouvez le saisir manuellement."
        case .invalidResponse:
            return "Réponse illisible d’Open Food Facts. Réessayez dans un instant."
        case .network(let message):
            return "Connexion impossible : \(message)"
        }
    }
}

/// Interroge la base publique Open Food Facts (aucune clé, aucun compte).
enum OpenFoodFactsService {
    private static let fields = [
        "product_name",
        "product_name_fr",
        "brands",
        "serving_size",
        "serving_quantity",
        "quantity",
        "nutriments",
        "nutriscore_grade",
        "image_front_small_url"
    ].joined(separator: ",")

    static func product(barcode: String) async throws -> BarcodeProduct {
        let digits = barcode.filter(\.isNumber)
        guard digits.count >= 8 else { throw OpenFoodFactsError.invalidBarcode }
        guard let url = URL(string: "https://world.openfoodfacts.org/api/v2/product/\(digits).json?fields=\(fields)") else {
            throw OpenFoodFactsError.invalidBarcode
        }

        var request = URLRequest(url: url)
        request.timeoutInterval = 20
        request.setValue("SparkTrack/1.0 (iOS; nutrition lookup)", forHTTPHeaderField: "User-Agent")
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch {
            throw OpenFoodFactsError.network(error.localizedDescription)
        }

        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            throw OpenFoodFactsError.invalidResponse
        }

        let payload: Payload
        do {
            payload = try JSONDecoder().decode(Payload.self, from: data)
        } catch {
            throw OpenFoodFactsError.invalidResponse
        }

        guard payload.status == 1, let product = payload.product else {
            throw OpenFoodFactsError.notFound
        }

        let name = firstNonEmpty(product.productNameFr, product.productName)
        guard let name else { throw OpenFoodFactsError.notFound }

        let servingGrams = positive(product.servingQuantity) ?? 100
        let per100 = product.nutriments.per100
        let nutrients = per100.scaled(by: servingGrams / 100)

        let grade = (product.nutriscoreGrade ?? "").uppercased()
        let servingLabel: String = {
            if let label = product.servingSize?.trimmingCharacters(in: .whitespacesAndNewlines), !label.isEmpty {
                return label
            }
            if servingGrams != 100 {
                return "\(HealthFormatter.number(servingGrams, decimals: 0)) g"
            }
            return "100 g"
        }()

        return BarcodeProduct(
            ean: digits,
            brand: product.brands?.split(separator: ",").first.map { $0.trimmingCharacters(in: .whitespaces) } ?? "Marque non renseignée",
            name: name,
            servingLabel: servingLabel,
            servingGrams: servingGrams,
            nutriScore: grade.isEmpty ? "?" : grade,
            accent: accent(for: grade),
            icon: icon(for: name),
            imageURL: product.imageFrontSmallUrl,
            nutrients: nutrients
        )
    }

    // MARK: Détails

    private static func firstNonEmpty(_ values: String?...) -> String? {
        for value in values {
            if let value, !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                return value.trimmingCharacters(in: .whitespacesAndNewlines)
            }
        }
        return nil
    }

    private static func positive(_ value: Double?) -> Double? {
        guard let value, value.isFinite, value > 0 else { return nil }
        return value
    }

    private static func accent(for grade: String) -> AccentToken {
        switch grade {
        case "A": return .mint
        case "B": return .green
        case "C": return .amber
        case "D": return .orange
        case "E": return .rose
        default: return .sky
        }
    }

    private static func icon(for name: String) -> String {
        let lowered = name.lowercased()
        if lowered.contains("yaourt") || lowered.contains("yogurt") || lowered.contains("fromage blanc") { return "🥛" }
        if lowered.contains("boisson") || lowered.contains("jus") || lowered.contains("eau") || lowered.contains("soda") { return "🥤" }
        if lowered.contains("chocolat") || lowered.contains("barre") { return "🍫" }
        if lowered.contains("pain") || lowered.contains("céréale") || lowered.contains("biscuit") { return "🍞" }
        if lowered.contains("pomme") || lowered.contains("fruit") { return "🍎" }
        if lowered.contains("légume") || lowered.contains("salade") { return "🥦" }
        return "🛒"
    }

    // MARK: Décodage

    private struct Payload: Decodable {
        var status: Int
        var product: Product?
    }

    private struct Product: Decodable {
        var productName: String?
        var productNameFr: String?
        var brands: String?
        var servingSize: String?
        var servingQuantity: Double?
        var nutriments: Nutriments
        var nutriscoreGrade: String?
        var imageFrontSmallUrl: String?

        enum CodingKeys: String, CodingKey {
            case productName = "product_name"
            case productNameFr = "product_name_fr"
            case brands
            case servingSize = "serving_size"
            case servingQuantity = "serving_quantity"
            case nutriments
            case nutriscoreGrade = "nutriscore_grade"
            case imageFrontSmallUrl = "image_front_small_url"
        }
    }

    private struct Nutriments: Decodable {
        var per100: NutrientValues

        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: DynamicKey.self)
            var raw: [String: Double] = [:]
            for key in container.allKeys {
                if let value = try? container.decode(Double.self, forKey: key) {
                    raw[key.stringValue] = value
                } else if let text = try? container.decode(String.self, forKey: key),
                          let value = Double(text.replacingOccurrences(of: ",", with: ".")) {
                    raw[key.stringValue] = value
                }
            }

            func value(_ keys: String...) -> Double? {
                for key in keys {
                    if let found = raw[key], found.isFinite { return found }
                }
                return nil
            }

            var nutrients = NutrientValues()
            if let kcal = value("energy-kcal_100g") {
                nutrients["calories"] = kcal
            } else if let kj = value("energy_100g") {
                nutrients["calories"] = kj / 4.184
            }
            if let protein = value("proteins_100g") { nutrients["protein"] = protein }
            if let carbs = value("carbohydrates_100g") { nutrients["carbs"] = carbs }
            if let fiber = value("fiber_100g") { nutrients["fiber"] = fiber }
            if let sugar = value("sugars_100g") { nutrients["sugar"] = sugar }
            if let fat = value("fat_100g") { nutrients["fatTotal"] = fat }
            if let saturated = value("saturated-fat_100g") { nutrients["fatSaturated"] = saturated }
            if let mono = value("monounsaturated-fat_100g") { nutrients["fatMonounsaturated"] = mono }
            if let poly = value("polyunsaturated-fat_100g") { nutrients["fatPolyunsaturated"] = poly }
            if let water = value("water_100g") { nutrients["water"] = water }
            if let caffeine = value("caffeine_100g") { nutrients["caffeine"] = caffeine * 1_000 }
            if let sodium = value("sodium_100g") { nutrients["sodium"] = sodium * 1_000 }
            if let salt = value("salt_100g") { nutrients["sodium"] = (nutrients["sodium"] > 0 ? nutrients["sodium"] : salt * 400) }
            if let cholesterol = value("cholesterol_100g") { nutrients["cholesterol"] = cholesterol * 1_000 }
            if let vitaminC = value("vitamin-c_100g") { nutrients["vitaminC"] = vitaminC * 1_000 }
            if let calcium = value("calcium_100g") { nutrients["calcium"] = calcium * 1_000 }
            if let iron = value("iron_100g") { nutrients["iron"] = iron * 1_000 }
            if let magnesium = value("magnesium_100g") { nutrients["magnesium"] = magnesium * 1_000 }
            if let potassium = value("potassium_100g") { nutrients["potassium"] = potassium * 1_000 }
            if let zinc = value("zinc_100g") { nutrients["zinc"] = zinc * 1_000 }

            self.per100 = nutrients
        }
    }

    private struct DynamicKey: CodingKey {
        var stringValue: String
        var intValue: Int?

        init?(stringValue: String) { self.stringValue = stringValue }
        init?(intValue: Int) {
            self.stringValue = "\(intValue)"
            self.intValue = intValue
        }
    }
}
