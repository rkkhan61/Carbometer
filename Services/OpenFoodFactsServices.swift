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
    let kcal: Double           // kcal per basis
    let defaultQuantity: Double // default quantity user can edit
    let quantityUnit: String   // "g/ml" or "serving"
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

        // Prefer per-100 because it scales cleanly with grams/ml.
        if let kcalPer100 = product.nutriments?.energyKcal100g {
            return ScannedNutrition(
                displayName: name,
                basis: .per100,
                kcal: kcalPer100,
                defaultQuantity: 100,
                quantityUnit: "g/ml"
            )
        }

        // If per-100 not available, fall back to per-serving.
        if let kcalServing = product.nutriments?.energyKcalServing {
            // If OFF knows serving quantity, default to 1 serving, but show that info in UI
            return ScannedNutrition(
                displayName: name,
                basis: .perServing,
                kcal: kcalServing,
                defaultQuantity: 1,
                quantityUnit: "serving"
            )
        }

        // Last fallback: energy-kcal (not always clearly defined)
        if let kcal = product.nutriments?.energyKcal {
            return ScannedNutrition(
                displayName: name,
                basis: .perServing,
                kcal: kcal,
                defaultQuantity: 1,
                quantityUnit: "serving"
            )
        }

        throw OpenFoodFactsError.missingCalories
    }
}
