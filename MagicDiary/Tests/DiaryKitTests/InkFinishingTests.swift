import PencilKit
import XCTest
@testable import DiaryKit

final class InkFinishingTests: XCTestCase {
    private func stroke(_ positions: [CGPoint]) -> PKStroke {
        let points = positions.enumerated().map { index, position in
            PKStrokePoint(location: position, timeOffset: Double(index) / 60,
                          size: CGSize(width: 3, height: 4), opacity: 0.8, force: 0.6,
                          azimuth: 0.2, altitude: 0.5, secondaryScale: 1)
        }
        return PKStroke(ink: PKInk(.pen, color: .black),
                        path: PKStrokePath(controlPoints: points, creationDate: Date(timeIntervalSince1970: 42)))
    }

    func testOnlyNewInkSettlesWithoutMovingTipsOrLosingPenDynamics() {
        let wavering = stroke([.zero, CGPoint(x: 2, y: 1.4), CGPoint(x: 4, y: 0)])
        let drawing = PKDrawing(strokes: [wavering, wavering])
        let finished = InkFinishing.settle(drawing, startingAt: 1)
        XCTAssertEqual(finished.strokes[0].path[1].location, wavering.path[1].location)
        let path = finished.strokes[1].path
        XCTAssertEqual(path.count, wavering.path.count)
        XCTAssertEqual(path[0].location, wavering.path[0].location)
        XCTAssertEqual(path[2].location, wavering.path[2].location)
        XCTAssertLessThan(path[1].location.y, wavering.path[1].location.y)
        XCTAssertLessThanOrEqual(abs(path[1].location.y - wavering.path[1].location.y), 1)
        XCTAssertEqual(path[1].size, wavering.path[1].size)
        XCTAssertEqual(path[1].force, wavering.path[1].force)
        XCTAssertEqual(path[1].timeOffset, wavering.path[1].timeOffset)
        XCTAssertEqual(path.creationDate, wavering.path.creationDate)
    }

    func testDotsAndDeliberateCornersSurviveSettling() {
        let dot = stroke([CGPoint(x: 5, y: 5)])
        let corner = stroke([.zero, CGPoint(x: 8, y: 0), CGPoint(x: 8, y: 9)])
        let result = InkFinishing.settle(PKDrawing(strokes: [dot, corner]), startingAt: 0)
        XCTAssertEqual(result.strokes[0].path.map(\.location), dot.path.map(\.location))
        XCTAssertEqual(result.strokes[1].path.map(\.location), corner.path.map(\.location))
    }

    @MainActor
    func testInkOnlyEntryCanBeSealedAndReopenedWithoutTranscription() async throws {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: file) }
        let model = MagicPageViewModel(store: try DiaryStore(fileURL: file))
        let original = stroke([.zero, CGPoint(x: 6, y: 4)])
        let drawing = PKDrawing(strokes: [original])
        XCTAssertFalse(model.saveDraft())
        XCTAssertTrue(model.saveDraft(handwriting: drawing.dataRepresentation()))

        let entry = try XCTUnwrap(DiaryStore(fileURL: file).entries.first)
        XCTAssertEqual(entry.body, "")
        let saved = try PKDrawing(data: XCTUnwrap(entry.handwriting))
        XCTAssertEqual(saved.strokes.count, 1)
        XCTAssertEqual(saved.strokes[0].path.map(\.location), original.path.map(\.location))
    }
}
