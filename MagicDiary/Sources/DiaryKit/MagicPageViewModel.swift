import Foundation

/// A single visible exchange moving through the page's life cycle, like ink
/// sinking into parchment and a reply being written by an invisible hand.
public enum PagePhase: Equatable {
    case writing
    case vanishingEntry(String)
    case awaitingReply
    case revealingReply(String)
    case lingering(String)
    case vanishingReply(String)
}

@MainActor
public final class MagicPageViewModel: ObservableObject {
    @Published public var draftText: String = ""
    @Published public private(set) var phase: PagePhase = .writing
    @Published public var errorMessage: String?

    private let client: FoundryClient
    private var history: [DiaryMessage] = []
    private var pauseTask: Task<Void, Never>?

    public let pauseBeforeReplying: Double = 1.1
    public let entryVanishSeconds: Double = 0.9
    public let replyVanishSeconds: Double = 1.1
    private let replyLingerBase: Double = 2.6
    private let replyLingerPerCharacter: Double = 0.05
    private let replyLingerMax: Double = 6.5

    public init(config: FoundryConfig) {
        self.client = FoundryClient(config: config)
    }

    /// Call this on every keystroke/edit to the draft text.
    public func draftDidChange() {
        guard phase == .writing else { return }
        pauseTask?.cancel()

        pauseTask = Task { [weak self] in
            guard let self else { return }
            try? await Task.sleep(for: .seconds(self.pauseBeforeReplying))
            guard !Task.isCancelled else { return }
            await self.beginExchange(rawEntry: self.draftText)
        }
    }

    /// Call this once handwriting has been OCR'd to text (e.g. on iOS, after
    /// the pen has paused and Vision has recognized the ink). Skips the
    /// typing-pause detection since the pause already happened on paper.
    public func submitHandwrittenEntry(_ text: String) async {
        await beginExchange(rawEntry: text)
    }

    private func beginExchange(rawEntry raw: String) async {
        guard phase == .writing else { return }

        let entry = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !entry.isEmpty else { return }

        errorMessage = nil
        phase = .vanishingEntry(raw)
        draftText = ""
        history.append(DiaryMessage(role: "user", content: entry))

        async let replyOutcome: Result<String, Error> = fetchReply()

        try? await Task.sleep(for: .seconds(entryVanishSeconds))
        if phase == .vanishingEntry(raw) {
            phase = .awaitingReply
        }

        switch await replyOutcome {
        case .failure(let error):
            errorMessage = "\(error)"
            history.removeLast()
            phase = .writing
        case .success(let reply):
            history.append(DiaryMessage(role: "assistant", content: reply))
            await revealReply(reply)
        }
    }

    private func fetchReply() async -> Result<String, Error> {
        do {
            let text = try await client.reply(to: history, system: DiaryPersona.text, maxTokens: 200)
            return .success(text)
        } catch {
            return .failure(error)
        }
    }

    private func revealReply(_ reply: String) async {
        var shown = ""
        for character in reply {
            shown.append(character)
            phase = .revealingReply(shown)

            var delay = UInt64.random(in: 42_000_000...68_000_000)
            if ",;".contains(character) {
                delay += 120_000_000
            } else if ".!?".contains(character) {
                delay += 220_000_000
            } else if character == " " {
                delay += UInt64.random(in: 0...20_000_000)
            }
            try? await Task.sleep(nanoseconds: delay)
        }

        phase = .lingering(reply)
        let lingerSeconds = min(replyLingerMax, replyLingerBase + Double(reply.count) * replyLingerPerCharacter)
        try? await Task.sleep(for: .seconds(lingerSeconds))

        guard phase == .lingering(reply) else { return }
        phase = .vanishingReply(reply)
        try? await Task.sleep(for: .seconds(replyVanishSeconds))
        phase = .writing
    }
}
