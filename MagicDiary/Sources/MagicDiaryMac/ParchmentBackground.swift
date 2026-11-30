import SwiftUI

/// A rough, hand-torn deckled edge, as if the paper were cut from a larger sheet.
struct DeckledEdge: Shape {
    var amplitude: CGFloat = 3
    var wavelength: CGFloat = 14

    func path(in rect: CGRect) -> Path {
        var path = Path()

        func jitter(_ seed: CGFloat) -> CGFloat {
            let value = sin(seed * 12.9898) * 43758.5453
            return value - value.rounded(.down)
        }

        func edgePoints(from start: CGPoint, to end: CGPoint, seedBase: CGFloat) -> [CGPoint] {
            let distance = hypot(end.x - start.x, end.y - start.y)
            let steps = max(2, Int(distance / wavelength))
            return (0...steps).map { i in
                let t = CGFloat(i) / CGFloat(steps)
                let base = CGPoint(x: start.x + (end.x - start.x) * t, y: start.y + (end.y - start.y) * t)
                let n = (jitter(seedBase + t * 97) - 0.5) * 2 * amplitude
                let dx = end.x - start.x
                let dy = end.y - start.y
                let len = max(distance, 1)
                let nx = -dy / len
                let ny = dx / len
                return CGPoint(x: base.x + nx * n, y: base.y + ny * n)
            }
        }

        let corners = [
            CGPoint(x: rect.minX, y: rect.minY),
            CGPoint(x: rect.maxX, y: rect.minY),
            CGPoint(x: rect.maxX, y: rect.maxY),
            CGPoint(x: rect.minX, y: rect.maxY),
        ]

        var allPoints: [CGPoint] = []
        for i in 0..<4 {
            let start = corners[i]
            let end = corners[(i + 1) % 4]
            allPoints.append(contentsOf: edgePoints(from: start, to: end, seedBase: CGFloat(i) * 31 + 7))
        }

        guard let first = allPoints.first else { return path }
        path.move(to: first)
        for point in allPoints.dropFirst() {
            path.addLine(to: point)
        }
        path.closeSubpath()
        return path
    }
}

/// Aged paper: warm beige/yellow base, soft bleeding watercolor-like blotches, fine grain.
struct ParchmentBackground: View {
    private static let blotches: [(x: CGFloat, y: CGFloat, w: CGFloat, h: CGFloat, color: Color, opacity: Double)] = [
        (0.15, 0.10, 220, 160, Color(red: 0.72, green: 0.56, blue: 0.30), 0.16),
        (0.80, 0.08, 180, 200, Color(red: 0.68, green: 0.50, blue: 0.26), 0.14),
        (0.10, 0.80, 240, 180, Color(red: 0.70, green: 0.54, blue: 0.28), 0.15),
        (0.85, 0.82, 200, 170, Color(red: 0.65, green: 0.48, blue: 0.24), 0.13),
        (0.50, 0.45, 300, 240, Color(red: 0.74, green: 0.60, blue: 0.34), 0.08),
        (0.35, 0.65, 160, 140, Color(red: 0.60, green: 0.42, blue: 0.20), 0.10),
        (0.65, 0.25, 150, 130, Color(red: 0.63, green: 0.45, blue: 0.22), 0.09),
    ]

    private static let speckles: [(x: CGFloat, y: CGFloat, radius: CGFloat, opacity: Double)] = {
        var points: [(CGFloat, CGFloat, CGFloat, Double)] = []
        var seed: UInt64 = 88172645463325252
        func nextRandom() -> Double {
            seed ^= seed << 13
            seed ^= seed >> 7
            seed ^= seed << 17
            return Double(seed % 10_000) / 10_000
        }
        for _ in 0..<140 {
            points.append((
                CGFloat(nextRandom()),
                CGFloat(nextRandom()),
                CGFloat(0.6 + nextRandom() * 1.6),
                0.04 + nextRandom() * 0.10
            ))
        }
        return points
    }()

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.97, green: 0.92, blue: 0.78),
                    Color(red: 0.93, green: 0.85, blue: 0.66),
                    Color(red: 0.95, green: 0.88, blue: 0.70),
                ],
                startPoint: .top,
                endPoint: .bottom
            )

            GeometryReader { geo in
                ZStack {
                    ForEach(0..<Self.blotches.count, id: \.self) { i in
                        let b = Self.blotches[i]
                        Ellipse()
                            .fill(b.color.opacity(b.opacity))
                            .frame(width: b.w, height: b.h)
                            .position(x: geo.size.width * b.x, y: geo.size.height * b.y)
                            .blur(radius: 26)
                    }
                }
            }
            .blendMode(.multiply)

            Canvas { context, size in
                for s in Self.speckles {
                    let rect = CGRect(x: size.width * s.x, y: size.height * s.y, width: s.radius * 2, height: s.radius * 2)
                    context.fill(Path(ellipseIn: rect), with: .color(Color(red: 0.35, green: 0.24, blue: 0.10).opacity(s.opacity)))
                }
            }
            .blendMode(.multiply)

            RadialGradient(
                colors: [.clear, Color(red: 0.30, green: 0.18, blue: 0.06).opacity(0.30)],
                center: .center,
                startRadius: 160,
                endRadius: 420
            )
        }
        .clipShape(DeckledEdge())
        .overlay(
            DeckledEdge()
                .stroke(Color(red: 0.35, green: 0.22, blue: 0.08).opacity(0.35), lineWidth: 1.5)
        )
    }
}
