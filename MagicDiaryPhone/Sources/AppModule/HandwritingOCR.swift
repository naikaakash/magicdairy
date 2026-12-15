import Vision
import PencilKit
import UIKit

/// Optional, on-device transcription. Never modifies the drawing.
enum HandwritingOCR {
    static func recognizeText(from drawing: PKDrawing) async throws -> String {
        let bounds = drawing.bounds.insetBy(dx: -40, dy: -40)
        guard !bounds.isEmpty else { return "" }
        let image = drawing.image(from: bounds, scale: 3)
        guard let cgImage = image.cgImage else { return "" }

        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = true
        request.recognitionLanguages = ["en-US"]
        try VNImageRequestHandler(cgImage: cgImage, options: [:]).perform([request])
        return (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }.joined(separator: "\n")
    }
}
