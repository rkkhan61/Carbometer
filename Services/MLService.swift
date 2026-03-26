import Foundation
import UIKit
import CoreML
import Vision

enum MLModelType: String, CaseIterable {
    case mobilenet = "MobileNetV2"
    case resnet = "ResNet50"
}

struct MLResult {
    let label: String
    let confidence: Double
    let inferenceTime: Double
}

final class MLService {

    static let shared = MLService()

    private init() {}

    func classify(
        image: UIImage,
        modelType: MLModelType
    ) async throws -> MLResult {

        guard let ciImage = CIImage(image: image) else {
            throw NSError(domain: "MLService", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid image"])
        }

        let startTime = Date()

        let model: VNCoreMLModel

        switch modelType {
        case .mobilenet:
            model = try VNCoreMLModel(for: MobileNetV2Food101(configuration: MLModelConfiguration()).model)

        case .resnet:
            model = try VNCoreMLModel(for: ResNet50Food101(configuration: MLModelConfiguration()).model)
        }

        let request = VNCoreMLRequest(model: model)

        let handler = VNImageRequestHandler(ciImage: ciImage)

        try handler.perform([request])

        guard let results = request.results as? [VNClassificationObservation],
              let topResult = results.first else {
            throw NSError(domain: "MLService", code: -2, userInfo: [NSLocalizedDescriptionKey: "No results"])
        }

        let endTime = Date()

        return MLResult(
            label: topResult.identifier,
            confidence: Double(topResult.confidence),
            inferenceTime: endTime.timeIntervalSince(startTime)
        )
    }
}
