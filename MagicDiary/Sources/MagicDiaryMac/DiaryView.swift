import SwiftUI
import DiaryKit

struct DiaryView: View {
    @ObservedObject var viewModel: DiaryViewModel
    @FocusState private var entryFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("The Enchanted Diary")
                .font(.custom("Snell Roundhand", size: 28))
                .foregroundStyle(.indigo)

            Divider()

            ScrollView {
                Text(viewModel.replyText.isEmpty ? " " : viewModel.replyText)
                    .font(.custom("Noteworthy", size: 20))
                    .foregroundStyle(.indigo.opacity(0.85))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .multilineTextAlignment(.leading)
                    .animation(.default, value: viewModel.replyText)
            }
            .frame(height: 160)

            if viewModel.isThinking {
                HStack(spacing: 6) {
                    ProgressView().controlSize(.small)
                    Text("the pages are rustling…")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            if let error = viewModel.errorMessage {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
            }

            Spacer(minLength: 0)

            Divider()

            HStack(alignment: .bottom, spacing: 8) {
                TextEditor(text: $viewModel.entryText)
                    .font(.custom("Noteworthy", size: 18))
                    .frame(height: 70)
                    .focused($entryFocused)
                    .scrollContentBackground(.hidden)
                    .background(Color.white.opacity(0.6))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(.quaternary))

                Button {
                    entryFocused = false
                    Task {
                        await viewModel.ask()
                        viewModel.entryText = ""
                    }
                } label: {
                    Label("Write", systemImage: "quill")
                }
                .keyboardShortcut(.return, modifiers: .command)
                .disabled(viewModel.entryText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || viewModel.isThinking)
            }
        }
        .padding(28)
        .frame(width: 520, height: 480)
        .background(
            LinearGradient(colors: [.yellow.opacity(0.08), .brown.opacity(0.08)], startPoint: .top, endPoint: .bottom)
        )
    }
}
