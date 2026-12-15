import SwiftUI
import PencilKit
import DiaryKit

enum InkState: Equatable {
    case blank, wet, dry
}

struct HandwritingCanvas: UIViewRepresentable {
    let canvasView: PKCanvasView
    var onStateChange: (InkState) -> Void

    func makeUIView(context: Context) -> PKCanvasView {
        canvasView.overrideUserInterfaceStyle = .light
        canvasView.tool = PKInkingTool(.pen, color: UIColor(red: 0.17, green: 0.10, blue: 0.15, alpha: 1), width: 3.4)
        canvasView.drawingPolicy = .anyInput
        canvasView.isScrollEnabled = false
        canvasView.backgroundColor = .clear
        canvasView.isOpaque = false
        canvasView.delegate = context.coordinator
        return canvasView
    }

    func updateUIView(_ uiView: PKCanvasView, context: Context) {
        context.coordinator.onStateChange = onStateChange
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(onStateChange: onStateChange)
    }

    static func dismantleUIView(_ uiView: PKCanvasView, coordinator: Coordinator) {
        coordinator.pause?.cancel()
        uiView.delegate = nil
    }

    @MainActor
    final class Coordinator: NSObject, PKCanvasViewDelegate {
        var onStateChange: (InkState) -> Void
        var pause: Task<Void, Never>?
        private var toolDown = false
        private var dryCount = 0

        init(onStateChange: @escaping (InkState) -> Void) {
            self.onStateChange = onStateChange
        }

        func canvasViewDidBeginUsingTool(_ canvasView: PKCanvasView) {
            toolDown = true
            pause?.cancel()
            dryCount = min(dryCount, canvasView.drawing.strokes.count)
            onStateChange(.wet)
        }

        func canvasViewDidEndUsingTool(_ canvasView: PKCanvasView) {
            toolDown = false
            scheduleFinish(canvasView)
        }

        func canvasViewDrawingDidChange(_ canvasView: PKCanvasView) {
            if !toolDown { scheduleFinish(canvasView) }
        }

        private func scheduleFinish(_ canvas: PKCanvasView) {
            pause?.cancel()
            let count = canvas.drawing.strokes.count
            dryCount = min(dryCount, count)
            guard count > dryCount else {
                onStateChange(count == 0 ? .blank : .dry)
                return
            }
            onStateChange(.wet)
            pause = Task { [weak self, weak canvas] in
                do { try await Task.sleep(for: .milliseconds(700)) }
                catch { return }
                guard let self, let canvas, !Task.isCancelled, !self.toolDown else { return }
                let drawing = canvas.drawing
                guard drawing.strokes.count == count else { return }
                let finished = InkFinishing.settle(drawing, startingAt: self.dryCount)
                // Set the boundary before assigning: PencilKit may call the delegate again.
                self.dryCount = count
                canvas.drawing = finished
                self.onStateChange(.dry)
            }
        }
    }
}
