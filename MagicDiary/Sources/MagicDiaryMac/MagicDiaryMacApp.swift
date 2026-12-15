import SwiftUI
import DiaryKit
import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
        for window in NSApp.windows {
            window.makeKeyAndOrderFront(nil)
        }
    }
}

@main
struct MagicDiaryMacApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        WindowGroup {
            RootView()
        }
        .windowResizability(.contentSize)
    }
}

struct RootView: View {
    @State private var viewModel: MagicPageViewModel?
    @State private var setupError: String?

    var body: some View {
        Group {
            if let viewModel {
                DiaryView(viewModel: viewModel)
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
                .frame(width: 480)
            } else {
                ProgressView()
                    .frame(width: 480, height: 300)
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
