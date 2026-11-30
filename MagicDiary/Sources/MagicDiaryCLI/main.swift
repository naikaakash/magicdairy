import Foundation
import Combine
import DiaryKit

print("✦ The Enchanted Diary (terminal simulator) ✦")
print("Type an entry and press Return. Empty line or Ctrl-D to close the book.\n")

let config: FoundryConfig
do {
    config = try FoundryConfig.fromEnvironment()
} catch {
    print("⚠️  \(error)")
    exit(1)
}

let viewModel = DiaryViewModel(config: config)

// Stream the reply live so the terminal mimics the character-by-character reveal.
var printedCount = 0
let cancellable = await MainActor.run {
    viewModel.$replyText.sink { text in
        guard text.count > printedCount else { return }
        let newPart = text.dropFirst(printedCount)
        print(newPart, terminator: "")
        fflush(stdout)
        printedCount = text.count
    }
}

while true {
    print("You write:")
    guard let line = readLine(), !line.trimmingCharacters(in: .whitespaces).isEmpty else {
        print("\nThe book closes.")
        break
    }

    printedCount = 0
    await MainActor.run { viewModel.entryText = line }
    print("\nThe diary writes back:")
    await viewModel.ask()
    print("\n")

    let error = await MainActor.run { viewModel.errorMessage }
    if let error {
        print("⚠️  \(error)\n")
    }
}

withExtendedLifetime(cancellable) {}
