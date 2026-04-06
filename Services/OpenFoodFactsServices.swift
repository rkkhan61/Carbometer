import Foundation

enum OpenFoodFactsError: LocalizedError {
    case invalidURL
    case requestFailed(statusCode: Int)
    case productNotFound
    case missingCalories

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid request URL."
        case .requestFailed(let statusCode):
            return "Network request failed (HTTP \(statusCode))."
        case .productNotFound:
            return "Product not found in Open Food Facts."
        case .missingCalories:
            return "No calorie data available for this product."
        }
    }
}

enum CalorieBasis: String {
    case per100 = "per 100g/ml"
    case perServing = "per serving"
}

struct ScannedNutrition {
    let displayName: String
    let basis: CalorieBasis
    let kcal: Double            // kcal per basis unit
    let defaultQuantity: Double
    let quantityUnit: String    // "g/ml" or "serving"
    // Macros per basis unit
    let protein: Double
    let carbs: Double
    let fat: Double
    // Optional extras (available for per-100 basis only)
    let fiber: Double?
    let sugar: Double?
    let saturatedFat: Double?
    let sodium: Double?         // grams; multiply ×1000 for mg display
}

final class OpenFoodFactsService {
    static let shared = OpenFoodFactsService()
    private init() {}

    func fetchProduct(barcode: String) async throws -> OFFProduct {
        let urlString = "https://world.openfoodfacts.org/api/v2/product/\(barcode)"
        guard let url = URL(string: urlString) else { throw OpenFoodFactsError.invalidURL }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.timeoutInterval = 20

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let http = response as? HTTPURLResponse else {
            throw OpenFoodFactsError.requestFailed(statusCode: -1)
        }
        guard (200...299).contains(http.statusCode) else {
            throw OpenFoodFactsError.requestFailed(statusCode: http.statusCode)
        }

        let decoded = try JSONDecoder().decode(OFFProductResponse.self, from: data)

        if decoded.status == 0 || decoded.product == nil {
            throw OpenFoodFactsError.productNotFound
        }

        return decoded.product!
    }

    func displayName(for product: OFFProduct) -> String {
        let name = (product.productName ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty ? "Scanned Item" : name
    }

    func nutritionSummary(for product: OFFProduct) throws -> ScannedNutrition {
        let name = displayName(for: product)
        let n = product.nutriments

        // Prefer per-100 — scales cleanly with grams/ml and includes full extras.
        if let kcalPer100 = n?.energyKcal100g {
            return ScannedNutrition(
                displayName: name,
                basis: .per100,
                kcal: kcalPer100,
                defaultQuantity: 100,
                quantityUnit: "g/ml",
                protein: n?.protein100g ?? 0,
                carbs:   n?.carbs100g   ?? 0,
                fat:     n?.fat100g     ?? 0,
                fiber:        n?.fiber100g,
                sugar:        n?.sugars100g,
                saturatedFat: n?.saturatedFat100g,
                sodium:       n?.sodium100g
            )
        }

        // Fall back to per-serving.
        if let kcalServing = n?.energyKcalServing {
            return ScannedNutrition(
                displayName: name,
                basis: .perServing,
                kcal: kcalServing,
                defaultQuantity: 1,
                quantityUnit: "serving",
                protein: n?.proteinServing ?? 0,
                carbs:   n?.carbsServing   ?? 0,
                fat:     n?.fatServing     ?? 0,
                fiber: nil, sugar: nil, saturatedFat: nil, sodium: nil
            )
        }

        // Last fallback.
        if let kcal = n?.energyKcal {
            return ScannedNutrition(
                displayName: name,
                basis: .perServing,
                kcal: kcal,
                defaultQuantity: 1,
                quantityUnit: "serving",
                protein: n?.proteinServing ?? 0,
                carbs:   n?.carbsServing   ?? 0,
                fat:     n?.fatServing     ?? 0,
                fiber: nil, sugar: nil, saturatedFat: nil, sodium: nil
            )
        }

        throw OpenFoodFactsError.missingCalories
    }
}
