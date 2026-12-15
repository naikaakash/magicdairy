import Foundation
import Combine

@MainActor
public final class MagicPageViewModel: ObservableObject {
    @Published public private(set) var entries: [DiaryEntry]
    @Published public var draftTitle = ""
    @Published public var draftText = ""
    @Published public var selectedMood: DiaryMood = .curious
    @Published public var selectedPrompt: String?
    @Published public var pageReply: String?
    @Published public var isThinking = false
    @Published public var savedMessage: String?
    @Published public var errorMessage: String?

    private let store: DiaryStore
    private let client: FoundryClient?
    private var editingEntryID: UUID?
    private var editingEntryDate: Date?

    public init(store: DiaryStore, config: FoundryConfig? = nil) {
        self.store = store
        self.entries = store.entries
        self.client = config.map { FoundryClient(config: $0) }
        self.selectedPrompt = DiaryPrompts.today
    }

    @discardableResult
    public func saveDraft(handwriting: Data? = nil) -> Bool {
        let text = draftText.trimmingCharacters(in: .whitespacesAndNewlines)
        let ink = handwriting ?? entries.first(where: { $0.id == editingEntryID })?.handwriting
        guard !text.isEmpty || ink?.isEmpty == false else {
            errorMessage = "Write a little something before saving your page."
            return false
        }

        let entry = DiaryEntry(
            id: editingEntryID ?? UUID(),
            date: editingEntryDate ?? .now,
            title: draftTitle.trimmingCharacters(in: .whitespacesAndNewlines),
            body: text,
            mood: selectedMood,
            prompt: selectedPrompt,
            reflection: pageReply,
            handwriting: ink
        )
        do {
            try store.save(entry)
            entries = store.entries
            startNewEntry()
            savedMessage = "Safely tucked into your journal."
            errorMessage = nil
            return true
        } catch {
            errorMessage = "\(error)"
            return false
        }
    }

    public func open(_ entry: DiaryEntry) {
        editingEntryID = entry.id
        editingEntryDate = entry.date
        draftTitle = entry.title
        draftText = entry.body
        selectedMood = entry.mood
        selectedPrompt = entry.prompt
        pageReply = entry.reflection
        savedMessage = nil
        errorMessage = nil
    }

    public func startNewEntry() {
        editingEntryID = nil
        editingEntryDate = nil
        draftTitle = ""
        draftText = ""
        selectedMood = .curious
        selectedPrompt = DiaryPrompts.today
        pageReply = nil
        savedMessage = nil
        errorMessage = nil
    }

    public func delete(_ entry: DiaryEntry) {
        do {
            try store.delete(id: entry.id)
            entries = store.entries
            if editingEntryID == entry.id {
                startNewEntry()
            }
            errorMessage = nil
        } catch {
            errorMessage = "\(error)"
        }
    }

    public func requestReflection() async {
        guard !draftText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            errorMessage = "Add a few thoughts to the page first."
            return
        }
        guard let client else {
            errorMessage = "Page reflections need an AI connection. Your journal still saves privately on this device."
            return
        }
        guard !isThinking else { return }

        errorMessage = nil
        isThinking = true
        pageReply = nil
        do {
            let prompt = """
            Journal entry title: \(draftTitle.isEmpty ? "Untitled" : draftTitle)
            Mood: \(selectedMood.title)
            \(draftText)
            """
            pageReply = try await client.reply(
                to: [DiaryMessage(role: "user", content: prompt)],
                system: DiaryPersona.text,
                maxTokens: 220
            )
        } catch {
            errorMessage = "\(error)"
        }
        isThinking = false
    }
}
