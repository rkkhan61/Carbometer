import Foundation

struct WeightEntry: Codable, Identifiable {
    var id: UUID = UUID()
    var date: Date
    var kilograms: Double
}
