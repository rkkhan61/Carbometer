import Foundation

enum OpenFoodFactsError: LocalizedError {
    case invalidURL
    case requestFailed
    case productNotFound
    case missingCalories

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid request URL."
        case .requestFailed:
            return "Network request failed."
        case .productNotFound:
            return "Product not found in Open Food Facts."
        case .missingCalories:
            return "No calorie data available for this product."
        }
    }
}

final class OpenFoodFactsService {
    static let shared = OpenFoodFactsService()

    private init() {}

    func fetchProduct(barcode: String) async throws -> OFFProduct {
        // Basic endpoint
        // Example: https://world.openfoodfacts.org/api/v2/product/737628064502
        let urlString = "https://world.openfoodfacts.org/api/v2/product/\(barcode)"
        guard let url = URL(string: urlString) else {
            throw OpenFoodFactsError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.timeoutInterval = 20

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            throw OpenFoodFactsError.requestFailed
        }

        let decoded = try JSONDecoder().decode(OFFProductResponse.self, from: data)

        // status == 1 means found, status == 0 means not found (commonly)
        if decoded.status == 0 || decoded.product == nil {
            throw OpenFoodFactsError.productNotFound
        }

        return decoded.product!
    }

    func extractCalories(from product: OFFProduct) throws -> Int {
        // Strategy:
        // Prefer kcal per serving if available, else per 100g, else fallback energy-kcal.
        if let serving = product.nutriments?.energyKcalServing {
            return max(Int(serving.rounded()), 0)
        }
        if let kcal100g = product.nutriments?.energyKcal100g {
            return max(Int(kcal100g.rounded()), 0)
        }
        if let kcal = product.nutriments?.energyKcal {
            return max(Int(kcal.rounded()), 0)
        }

        throw OpenFoodFactsError.missingCalories
    }

    func displayName(for product: OFFProduct) -> String {
        let name = (product.productName ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty ? "Scanned Item" : name
    }
}
