import Foundation

struct OFFProductResponse: Decodable {
    let status: Int?
    let product: OFFProduct?
    let statusVerbose: String?

    enum CodingKeys: String, CodingKey {
        case status
        case product
        case statusVerbose = "status_verbose"
    }
}

struct OFFProduct: Decodable {
    let productName: String?
    let nutriments: OFFNutriments?

    enum CodingKeys: String, CodingKey {
        case productName = "product_name"
        case nutriments
    }
}

struct OFFNutriments: Decodable {
    // Energy in kcal
    let energyKcal100g: Double?
    let energyKcalServing: Double?
    let energyKcal: Double?

    // Quantities describing what “serving” means (when available)
    let servingSize: String?          // e.g. "250ml"
    let servingQuantity: Double?      // e.g. 250
    let servingQuantityUnit: String?  // e.g. "ml"

    enum CodingKeys: String, CodingKey {
        case energyKcal100g = "energy-kcal_100g"
        case energyKcalServing = "energy-kcal_serving"
        case energyKcal = "energy-kcal"
        case servingSize = "serving_size"
        case servingQuantity = "serving_quantity"
        case servingQuantityUnit = "serving_quantity_unit"
    }
}
