import Combine
import Foundation

public enum DiaryMood: String, Codable, CaseIterable, Identifiable, Sendable {
    case joyful
    case calm
    case grateful
    case curious
    case heavy
    case restless

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .joyful: "Bright"
        case .calm: "Calm"
        case .grateful: "Grateful"
        case .curious: "Curious"
        case .heavy: "Heavy"
        case .restless: "Restless"
        }
    }

    public var symbol: String {
        switch self {
        case .joyful: "sun.max.fill"
        case .calm: "moon.fill"
        case .grateful: "heart.fill"
        case .curious: "sparkle.magnifyingglass"
        case .heavy: "cloud.rain.fill"
        case .restless: "wind"
        }
    }
}

public struct DiaryEntry: Codable, Equatable, Identifiable, Sendable {
    public let id: UUID
    public var date: Date
    public var title: String
    public var body: String
    public var mood: DiaryMood
    public var prompt: String?
    public var reflection: String?
    public var handwriting: Data?

    public init(
        id: UUID = UUID(),
        date: Date = .now,
        title: String,
        body: String,
        mood: DiaryMood,
        prompt: String? = nil,
        reflection: String? = nil,
        handwriting: Data? = nil
    ) {
        self.id = id
        self.date = date
        self.title = title
        self.body = body
        self.mood = mood
        self.prompt = prompt
        self.reflection = reflection
        self.handwriting = handwriting
    }
}

@MainActor
public final class DiaryStore: ObservableObject {
    @Published public private(set) var entries: [DiaryEntry]
    private let fileURL: URL

    public init(fileURL: URL? = nil) throws {
        if let fileURL {
            self.fileURL = fileURL
        } else {
            let supportDirectory = try FileManager.default.url(
                for: .applicationSupportDirectory,
                in: .userDomainMask,
                appropriateFor: nil,
                create: true
            )
            let diaryDirectory = supportDirectory.appendingPathComponent("MagicDiary", isDirectory: true)
            try FileManager.default.createDirectory(at: diaryDirectory, withIntermediateDirectories: true)
            self.fileURL = diaryDirectory.appendingPathComponent("entries.json")
        }

        if FileManager.default.fileExists(atPath: self.fileURL.path) {
            do {
                let data = try Data(contentsOf: self.fileURL)
                self.entries = try JSONDecoder().decode([DiaryEntry].self, from: data)
                    .sorted { $0.date > $1.date }
            } catch {
                throw DiaryStoreError.couldNotLoad(error.localizedDescription)
            }
        } else {
            self.entries = []
        }
    }

    public func save(_ entry: DiaryEntry) throws {
        var updatedEntries = entries
        if let index = updatedEntries.firstIndex(where: { $0.id == entry.id }) {
            updatedEntries[index] = entry
        } else {
            updatedEntries.append(entry)
        }
        updatedEntries.sort { $0.date > $1.date }
        try persist(updatedEntries)
        entries = updatedEntries
    }

    public func delete(id: UUID) throws {
        let updatedEntries = entries.filter { $0.id != id }
        try persist(updatedEntries)
        entries = updatedEntries
    }

    private func persist(_ entries: [DiaryEntry]) throws {
        do {
            let data = try JSONEncoder().encode(entries)
            try data.write(to: fileURL, options: .atomic)
        } catch {
            throw DiaryStoreError.couldNotSave(error.localizedDescription)
        }
    }
}

public enum DiaryStoreError: Error, CustomStringConvertible {
    case couldNotLoad(String)
    case couldNotSave(String)

    public var description: String {
        switch self {
        case .couldNotLoad(let reason):
            "The diary could not be opened: \(reason)"
        case .couldNotSave(let reason):
            "The entry could not be saved: \(reason)"
        }
    }
}

public enum DiaryPrompts {
    public static let all = [
        "What felt like a small bit of magic today?",
        "What would you like to remember about this week?",
        "What is taking up the most space in your mind?",
        "What did you do today that your future self will thank you for?",
        "If today had a color, what would it be—and why?",
        "What are you ready to let go of?",
        "What surprised you about yourself lately?",
        "Who or what made you feel most like yourself today?"
    ]

    public static var today: String {
        let day = Calendar.current.ordinality(of: .day, in: .era, for: .now) ?? 0
        return all[day % all.count]
    }
}
