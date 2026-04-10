import Foundation
import UIKit
import CoreML

enum MLModelType: String, CaseIterable, Identifiable {
    case mobilenet = "MobileNetV2"
    case resnet = "ResNet50"

    var id: String { rawValue }
    var displayName: String { rawValue }
}

struct MLResult {
    let label: String
    let confidence: Double
    let inferenceTime: Double
}

struct MLComparisonResult {
    let results: [MLModelType: MLResult]

    var mobilenetResult: MLResult? { results[.mobilenet] }
    var resnetResult: MLResult? { results[.resnet] }

    var fastestModel: MLModelType? {
        results.min { $0.value.inferenceTime < $1.value.inferenceTime }?.key
    }

    var mostConfidentModel: MLModelType? {
        results.max { $0.value.confidence < $1.value.confidence }?.key
    }

    var modelsAgree: Bool {
        guard
            let mobilenetLabel = mobilenetResult?.label,
            let resnetLabel = resnetResult?.label
        else {
            return false
        }

        return mobilenetLabel.caseInsensitiveCompare(resnetLabel) == .orderedSame
    }
}

final class MLService {

    static let shared = MLService()

    private init() {}

    // MARK: - Model cache
    //
    // CoreML model loading is expensive (memory allocation + weight loading).
    // Cache the compiled MLModel after first use so subsequent classify calls
    // — and both legs of compareModels — skip the reload entirely.
    private var modelCache: [MLModelType: MLModel] = [:]

    func classify(
        image: UIImage,
        modelType: MLModelType
    ) throws -> MLResult {

        let model = try loadModel(for: modelType)

        guard let imageInput = imageInputDescription(for: model) else {
            throw NSError(
                domain: "MLService",
                code: -10,
                userInfo: [NSLocalizedDescriptionKey: "Could not find image input."]
            )
        }

        let targetSize = CGSize(
            width: imageInput.pixelsWide,
            height: imageInput.pixelsHigh
        )

        guard let pixelBuffer = image.toPixelBuffer(size: targetSize) else {
            throw NSError(
                domain: "MLService",
                code: -11,
                userInfo: [NSLocalizedDescriptionKey: "Image conversion failed."]
            )
        }

        let inputFeatures = try MLDictionaryFeatureProvider(dictionary: [
            imageInput.name: MLFeatureValue(pixelBuffer: pixelBuffer)
        ])

        let start = Date()
        let prediction = try model.prediction(from: inputFeatures)
        let time = Date().timeIntervalSince(start)

        let parsed = try parsePrediction(prediction, from: model)

        return MLResult(
            label: formatLabel(parsed.label),
            confidence: parsed.confidence,
            inferenceTime: time
        )
    }

    func compareModels(image: UIImage) throws -> MLComparisonResult {
        var comparisonResults: [MLModelType: MLResult] = [:]

        for modelType in MLModelType.allCases {
            let result = try classify(image: image, modelType: modelType)
            comparisonResults[modelType] = result
        }

        return MLComparisonResult(results: comparisonResults)
    }

    private func loadModel(for modelType: MLModelType) throws -> MLModel {
        if let cached = modelCache[modelType] { return cached }

        let config = MLModelConfiguration()
        let model: MLModel
        switch modelType {
        case .mobilenet:
            model = try MobileNetV2Food101(configuration: config).model
        case .resnet:
            model = try ResNet50Food101(configuration: config).model
        }
        modelCache[modelType] = model
        return model
    }

    private func imageInputDescription(for model: MLModel) -> (name: String, pixelsWide: Int, pixelsHigh: Int)? {
        for (name, desc) in model.modelDescription.inputDescriptionsByName {
            if desc.type == .image,
               let constraint = desc.imageConstraint {
                return (name, constraint.pixelsWide, constraint.pixelsHigh)
            }
        }
        return nil
    }

    private func parsePrediction(
        _ prediction: MLFeatureProvider,
        from model: MLModel
    ) throws -> (label: String, confidence: Double) {

        let description = model.modelDescription

        guard let predictedName = description.predictedFeatureName else {
            throw NSError(
                domain: "MLService",
                code: -12,
                userInfo: [NSLocalizedDescriptionKey: "No predictedFeatureName in model."]
            )
        }

        guard let predictedFeature = prediction.featureValue(for: predictedName) else {
            throw NSError(
                domain: "MLService",
                code: -13,
                userInfo: [NSLocalizedDescriptionKey: "Prediction output not found."]
            )
        }

        let label: String

        if predictedFeature.type == .string {
            let stringValue = predictedFeature.stringValue
            if stringValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                throw NSError(
                    domain: "MLService",
                    code: -14,
                    userInfo: [NSLocalizedDescriptionKey: "Predicted label string was empty."]
                )
            }
            label = stringValue
        } else if predictedFeature.type == .int64 {
            label = String(predictedFeature.int64Value)
        } else {
            throw NSError(
                domain: "MLService",
                code: -15,
                userInfo: [NSLocalizedDescriptionKey: "Label format not supported."]
            )
        }

        var confidence: Double = 0.0

        if let probsName = description.predictedProbabilitiesName,
           let probsFeature = prediction.featureValue(for: probsName),
           probsFeature.type == .dictionary {

            let rawScores = convertDictionaryToDoubleMap(probsFeature.dictionaryValue)

            if let direct = rawScores[label], direct >= 0.0, direct <= 1.0 {
                confidence = direct
            } else {
                confidence = softmaxProbability(for: label, in: rawScores)
            }
        }

        confidence = min(max(confidence, 0.0), 1.0)

        return (label, confidence)
    }

    private func convertDictionaryToDoubleMap(_ dict: [AnyHashable: Any]) -> [String: Double] {
        var result: [String: Double] = [:]

        for (key, value) in dict {
            let keyString = "\(key)"

            if let number = value as? NSNumber {
                result[keyString] = number.doubleValue
            } else if let doubleValue = value as? Double {
                result[keyString] = doubleValue
            } else if let floatValue = value as? Float {
                result[keyString] = Double(floatValue)
            } else if let intValue = value as? Int {
                result[keyString] = Double(intValue)
            }
        }

        return result
    }

    private func softmaxProbability(for label: String, in scores: [String: Double]) -> Double {
        guard !scores.isEmpty, let targetScore = scores[label] else {
            return 0.0
        }

        let maxScore = scores.values.max() ?? 0.0

        var denominator = 0.0
        for value in scores.values {
            denominator += Foundation.exp(value - maxScore)
        }

        guard denominator > 0 else { return 0.0 }

        let numerator = Foundation.exp(targetScore - maxScore)
        return numerator / denominator
    }

    private func formatLabel(_ raw: String) -> String {
        raw
            .replacingOccurrences(of: "_", with: " ")
            .split(separator: ",")
            .first
            .map(String.init)?
            .capitalized ?? raw.capitalized
    }
}

private extension UIImage {
    func toPixelBuffer(size: CGSize) -> CVPixelBuffer? {

        let attrs: [CFString: Any] = [
            kCVPixelBufferCGImageCompatibilityKey: true,
            kCVPixelBufferCGBitmapContextCompatibilityKey: true
        ]

        var pxbuffer: CVPixelBuffer?

        let status = CVPixelBufferCreate(
            kCFAllocatorDefault,
            Int(size.width),
            Int(size.height),
            kCVPixelFormatType_32ARGB,
            attrs as CFDictionary,
            &pxbuffer
        )

        guard status == kCVReturnSuccess, let buffer = pxbuffer else {
            return nil
        }

        CVPixelBufferLockBaseAddress(buffer, [])
        defer { CVPixelBufferUnlockBaseAddress(buffer, []) }

        guard let ctx = CGContext(
            data: CVPixelBufferGetBaseAddress(buffer),
            width: Int(size.width),
            height: Int(size.height),
            bitsPerComponent: 8,
            bytesPerRow: CVPixelBufferGetBytesPerRow(buffer),
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.noneSkipFirst.rawValue
        ) else {
            return nil
        }

        ctx.clear(CGRect(origin: .zero, size: size))
        ctx.translateBy(x: 0, y: size.height)
        ctx.scaleBy(x: 1, y: -1)

        let rect = CGRect(origin: .zero, size: size)

        if let cg = self.cgImage {
            ctx.draw(cg, in: rect)
        } else {
            UIGraphicsPushContext(ctx)
            draw(in: rect)
            UIGraphicsPopContext()
        }

        return buffer
    }
}
