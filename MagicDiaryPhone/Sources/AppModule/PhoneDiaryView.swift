import SwiftUI
import PencilKit
import DiaryKit

struct PhoneDiaryView: View {
    @ObservedObject var viewModel: MagicPageViewModel

    @State private var canvasView = PKCanvasView()
    @State private var pauseTask: Task<Void, Never>?
    @State private var entryDissolve: Double = 0
    @State private var replyDissolve: Double = 0

    private let inkColor = Color(red: 0.22, green: 0.13, blue: 0.05)
    private let pageFont = Font.custom("Snell Roundhand", size: 24)

    private var isWriting: Bool {
        if case .writing = viewModel.phase { return true }
        return false
    }

    private var ghostText: String {
        switch viewModel.phase {
        case .writing, .awaitingReply:
            return ""
        case .vanishingEntry(let text):
            return text
        case .revealingReply(let partial):
            return partial
        case .lingering(let full), .vanishingReply(let full):
            return full
        }
    }

    private var ghostOpacity: Double {
        switch viewModel.phase {
        case .vanishingEntry:
            return 1 - entryDissolve
        case .revealingReply, .lingering, .vanishingReply:
            return 1 - replyDissolve
        case .writing, .awaitingReply:
            return 0
        }
    }

    private var ghostBlur: Double {
        switch viewModel.phase {
        case .vanishingEntry:
            return entryDissolve * 6
        case .vanishingReply:
            return replyDissolve * 6
        default:
            return 0
        }
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            ParchmentBackground()

            HandwritingCanvas(canvasView: $canvasView, isEnabled: isWriting) {
                handleDrawingChanged()
            }
            .padding(20)

            Text(ghostText)
                .font(pageFont)
                .foregroundStyle(inkColor)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
                .multilineTextAlignment(.center)
                .opacity(ghostOpacity)
                .blur(radius: ghostBlur)
                .contentTransition(.opacity)
                .animation(.easeOut(duration: 0.18), value: viewModel.phase)
                .allowsHitTesting(false)
                .padding(28)

            if case .awaitingReply = viewModel.phase {
                sparkle
            }

            if let error = viewModel.errorMessage {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .padding(8)
                    .background(.white.opacity(0.9), in: RoundedRectangle(cornerRadius: 6))
                    .padding(16)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
            }
        }
        .ignoresSafeArea()
        .onChange(of: viewModel.phase) { _, newPhase in
            switch newPhase {
            case .writing:
                entryDissolve = 0
                replyDissolve = 0
                canvasView.drawing = PKDrawing()
            case .vanishingEntry:
                entryDissolve = 0
                withAnimation(.easeIn(duration: viewModel.entryVanishSeconds)) {
                    entryDissolve = 1
                }
            case .awaitingReply:
                break
            case .revealingReply:
                replyDissolve = 0
            case .lingering:
                break
            case .vanishingReply:
                withAnimation(.easeIn(duration: viewModel.replyVanishSeconds)) {
                    replyDissolve = 1
                }
            }
        }
    }

    private func handleDrawingChanged() {
        guard isWriting else { return }
        pauseTask?.cancel()
        let pauseSeconds = viewModel.pauseBeforeReplying

        pauseTask = Task { [canvasView] in
            try? await Task.sleep(for: .seconds(pauseSeconds))
            guard !Task.isCancelled else { return }

            let drawing = canvasView.drawing
            guard !drawing.strokes.isEmpty else { return }

            let text = await HandwritingOCR.recognizeText(from: drawing)
            guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                viewModel.errorMessage = "Couldn't read that — try writing a bit bigger or clearer."
                return
            }

            canvasView.drawing = PKDrawing()
            Task { await viewModel.submitHandwrittenEntry(text) }
        }
    }

    private var sparkle: some View {
        Image(systemName: "sparkles")
            .font(.system(size: 16))
            .foregroundStyle(.secondary.opacity(0.6))
            .padding(16)
            .transition(.opacity)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
    }
}
