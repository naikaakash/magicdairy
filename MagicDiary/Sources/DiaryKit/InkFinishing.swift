import CoreGraphics
import PencilKit

/// One light pass on new strokes. Never resample a page that has already dried.
public enum InkFinishing {
    public static func settle(_ drawing: PKDrawing, startingAt first: Int) -> PKDrawing {
        var strokes = drawing.strokes
        guard strokes.indices.contains(first) else { return drawing }
        for i in first..<strokes.count {
            let path = strokes[i].path
            guard path.count > 2 else { continue } // Dots and dashes have no interior to smooth.
            var points = Array(path)
            for j in 1..<(path.count - 1) {
                let point = path[j]
                let location = settledLocation(path[j - 1].location, point.location, path[j + 1].location)
                guard location != point.location else { continue }
                points[j] = PKStrokePoint(location: location, timeOffset: point.timeOffset, size: point.size,
                                          opacity: point.opacity, force: point.force, azimuth: point.azimuth,
                                          altitude: point.altitude, secondaryScale: point.secondaryScale)
            }
            strokes[i].path = PKStrokePath(controlPoints: points, creationDate: path.creationDate)
        }
        return PKDrawing(strokes: strokes)
    }

    private static func settledLocation(_ previous: CGPoint, _ p: CGPoint, _ next: CGPoint) -> CGPoint {
        let ax = p.x - previous.x, ay = p.y - previous.y
        let bx = next.x - p.x, by = next.y - p.y
        let a = hypot(ax, ay), b = hypot(bx, by)
        guard a > 0, b > 0 else { return p }
        // Keep deliberate corners and pen reversals rather than rounding off a letter.
        if min(a, b) >= 3, ax * bx + ay * by <= 0 { return p }
        let t = a / (a + b)
        let dx = (previous.x + (next.x - previous.x) * t - p.x) * 0.45
        let dy = (previous.y + (next.y - previous.y) * t - p.y) * 0.45
        let scale = 1 / max(1, hypot(dx, dy)) // At most one screen point of correction.
        return CGPoint(x: p.x + dx * scale, y: p.y + dy * scale)
    }
}
