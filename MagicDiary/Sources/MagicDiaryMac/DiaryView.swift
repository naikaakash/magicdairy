import SwiftUI
import DiaryKit

struct DiaryView: View {
    @ObservedObject var viewModel: MagicPageViewModel
    @FocusState private var pageFocused: Bool

    @State private var entryDissolve: Double = 0
    @State private var replyDissolve: Double = 0

    private let inkColor = Color(red: 0.22, green: 0.13, blue: 0.05)
    private let pageFont = Font.custom("Apple Chancery", size: 22)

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
        case .revealingReply, .lingering:
            return 1 - replyDissolve
        case .vanishingReply:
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
        Group {
            ZStack(alignment: .topLeading) {
                ParchmentBackground()

                TextEditor(text: $viewModel.draftText)
                    .font(pageFont)
                    .foregroundStyle(inkColor)
                    .scrollContentBackground(.hidden)
                    .focused($pageFocused)
                    .opacity(isWriting ? 1 : 0)
                    .disabled(!isWriting)
                    .onChange(of: viewModel.draftText) {
                        viewModel.draftDidChange()
                    }
                    .padding(28)

                Text(ghostText)
                    .font(pageFont)
                    .foregroundStyle(inkColor)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .multilineTextAlignment(.leading)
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
                }
            }
            .frame(width: 480, height: 660)
            .shadow(color: .black.opacity(0.35), radius: 12, x: 0, y: 6)
        }
        .padding(24)
        .background(Color(red: 0.08, green: 0.07, blue: 0.06))
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                pageFocused = true
            }
        }
        .onChange(of: viewModel.phase) { _, newPhase in
            switch newPhase {
            case .writing:
                entryDissolve = 0
                replyDissolve = 0
                pageFocused = true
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

    private var sparkle: some View {
        Image(systemName: "sparkles")
            .font(.system(size: 16))
            .foregroundStyle(.secondary.opacity(0.6))
            .padding(16)
            .transition(.opacity)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
    }
}
