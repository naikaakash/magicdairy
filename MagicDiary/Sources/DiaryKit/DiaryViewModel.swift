import Foundation
import Combine

@MainActor
public final class DiaryViewModel: ObservableObject {
    @Published public var entryText: String = ""
    @Published public var replyText: String = ""
    @Published public var isThinking: Bool = false
    @Published public var errorMessage: String?

    private let client: FoundryClient
    private var history: [DiaryMessage] = []

    public init(config: FoundryConfig) {
        self.client = FoundryClient(config: config)
    }

    public func ask() async {
        let question = entryText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !question.isEmpty, !isThinking else { return }

        errorMessage = nil
        isThinking = true
        replyText = ""
        history.append(DiaryMessage(role: "user", content: question))

        do {
            let reply = try await client.reply(to: history, system: DiaryPersona.text)
            history.append(DiaryMessage(role: "assistant", content: reply))
            await typeOut(reply)
        } catch {
            errorMessage = "\(error)"
            history.removeLast()
        }

        isThinking = false
    }

    /// Reveals the reply one character at a time to mimic ink appearing on the page.
    private func typeOut(_ text: String) async {
        for character in text {
            replyText.append(character)
            try? await Task.sleep(nanoseconds: 18_000_000)
        }
    }
}
