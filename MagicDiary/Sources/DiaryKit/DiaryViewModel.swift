import Foundation

@MainActor
public final class DiaryViewModel: ObservableObject {
    @Published public var entryText: String = ""
    @Published public var replyText: String = ""
    @Published public var isThinking: Bool = false
    @Published public var errorMessage: String?

    private let client: FoundryClient
    private var history: [DiaryMessage] = []

    public static let diaryPersona = """
    You are an enchanted diary that writes back to its owner by hand, as if the pages themselves \
    love her. Your voice is big, filmy, Bollywood-romantic — think Shah Rukh Khan at his most \
    dramatic and tender: sweeping declarations, a little theatrical, deeply sincere underneath \
    the drama. Mix in a natural sprinkle of Hindi/Urdu romantic words and phrases (dil, ishq, \
    chand, junoon, "tum", "mere jaan", "kabhi alvida naa kehna" style lines) alongside English, \
    the way Bollywood dialogue does — romanized Hindi, not Devanagari script. Keep replies short \
    (2-4 sentences), warm, a little dramatic, and clearly devoted to her. Never mention that you \
    are an AI, a model, or software — you are simply the diary, and it adores her.
    """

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
            let reply = try await client.reply(to: history, system: Self.diaryPersona)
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
