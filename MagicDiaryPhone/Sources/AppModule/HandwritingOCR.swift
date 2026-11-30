import Vision
import PencilKit
import UIKit

/// Turns a PencilKit drawing into text, so her handwriting becomes the question
/// the page replies to.
enum HandwritingOCR {
    static func recognizeText(from drawing: PKDrawing) async -> String {
        let bounds = drawing.bounds.insetBy(dx: -40, dy: -40)
        guard !bounds.isEmpty else { return "" }
        let image = drawing.image(from: bounds, scale: 3)
        guard let cgImage = image.cgImage else { return "" }

        return await withCheckedContinuation { continuation in
            let request = VNRecognizeTextRequest { request, _ in
                let observations = request.results as? [VNRecognizedTextObservation] ?? []
                let text = observations
                    .compactMap { $0.topCandidates(1).first?.string }
                    .joined(separator: " ")
                continuation.resume(returning: text)
            }
            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = true
            request.recognitionLanguages = ["en-US"]
            request.minimumTextHeight = 0.05

            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            do {
                try handler.perform([request])
            } catch {
                continuation.resume(returning: "")
            }
        }
    }
}
