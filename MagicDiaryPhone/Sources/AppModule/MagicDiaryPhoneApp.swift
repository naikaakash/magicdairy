import SwiftUI
import DiaryKit

@main
struct MagicDiaryPhoneApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
                .preferredColorScheme(.dark)
        }
    }
}

struct RootView: View {
    @State private var viewModel: MagicPageViewModel?
    @State private var setupError: String?

    var body: some View {
        Group {
            if let viewModel {
                PhoneDiaryView(viewModel: viewModel)
            } else if let setupError {
                VStack(spacing: 12) {
                    Text("Couldn't open the diary.")
                        .font(.headline)
                    Text(setupError)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(40)
            } else {
                ProgressView()
            }
        }
        .task {
            do {
                let store = try DiaryStore()
                let config = try? FoundryConfig.fromEnvironment()
                viewModel = MagicPageViewModel(store: store, config: config)
            } catch {
                setupError = "\(error)"
            }
        }
    }
}
