import Foundation

struct OFFProductResponse: Decodable {
    let status: Int?
    let product: OFFProduct?

    // OFF sometimes includes a "status_verbose" string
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
    // Open Food Facts commonly provides energy in kcal per 100g.
    // We'll prefer these if available.
    let energyKcal100g: Double?
    let energyKcalServing: Double?
    let energyKcal: Double?

    enum CodingKeys: String, CodingKey {
        case energyKcal100g = "energy-kcal_100g"
        case energyKcalServing = "energy-kcal_serving"
        case energyKcal = "energy-kcal"
    }
}
