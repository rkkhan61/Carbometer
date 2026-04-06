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
    // Energy
    let energyKcal100g:    Double?
    let energyKcalServing: Double?
    let energyKcal:        Double?

    // Macros per 100 g
    let protein100g:       Double?
    let carbs100g:         Double?
    let fat100g:           Double?
    let fiber100g:         Double?
    let sugars100g:        Double?
    let saturatedFat100g:  Double?
    let sodium100g:        Double?  // grams; display layer converts to mg

    // Macros per serving
    let proteinServing:    Double?
    let carbsServing:      Double?
    let fatServing:        Double?

    // Serving descriptor
    let servingSize:         String?
    let servingQuantity:     Double?
    let servingQuantityUnit: String?

    enum CodingKeys: String, CodingKey {
        case energyKcal100g    = "energy-kcal_100g"
        case energyKcalServing = "energy-kcal_serving"
        case energyKcal        = "energy-kcal"

        case protein100g       = "proteins_100g"
        case carbs100g         = "carbohydrates_100g"
        case fat100g           = "fat_100g"
        case fiber100g         = "fiber_100g"
        case sugars100g        = "sugars_100g"
        case saturatedFat100g  = "saturated-fat_100g"
        case sodium100g        = "sodium_100g"

        case proteinServing    = "proteins_serving"
        case carbsServing      = "carbohydrates_serving"
        case fatServing        = "fat_serving"

        case servingSize         = "serving_size"
        case servingQuantity     = "serving_quantity"
        case servingQuantityUnit = "serving_quantity_unit"
    }
}
