import SwiftUI
import DiaryKit

@main
struct MagicDiaryPhoneApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
                .preferredColorScheme(.light)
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
                    Text("Couldn't connect to the diary's magic.")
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
            guard let baseURL = URL(string: GeneratedSecrets.foundryBaseURL) else {
                setupError = "Invalid Foundry base URL."
                return
            }
            let config = FoundryConfig(
                baseURL: baseURL,
                apiKey: GeneratedSecrets.foundryAPIKey,
                model: GeneratedSecrets.foundryModel
            )
            viewModel = MagicPageViewModel(config: config)
        }
    }
}
