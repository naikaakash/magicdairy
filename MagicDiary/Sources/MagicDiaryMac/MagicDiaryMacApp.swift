import SwiftUI
import DiaryKit

@main
struct MagicDiaryMacApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .windowResizability(.contentSize)
    }
}

struct RootView: View {
    @State private var viewModel: DiaryViewModel?
    @State private var setupError: String?

    var body: some View {
        Group {
            if let viewModel {
                DiaryView(viewModel: viewModel)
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
                .frame(width: 480)
            } else {
                ProgressView()
                    .frame(width: 480, height: 300)
            }
        }
        .task {
            do {
                let config = try FoundryConfig.fromEnvironment()
                viewModel = DiaryViewModel(config: config)
            } catch {
                setupError = "\(error)"
            }
        }
    }
}
