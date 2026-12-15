import SwiftUI
import PencilKit
import DiaryKit

struct PhoneDiaryView: View {
    @ObservedObject var viewModel: MagicPageViewModel

    @State private var canvasView = PKCanvasView()
    @State private var ink: InkState = .blank
    @State private var showsNotes = false
    @State private var showsShelf = false
    @State private var isReading = false
    @State private var search = ""
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let midnight = Color(red: 0.10, green: 0.09, blue: 0.18)
    private let brass = Color(red: 0.95, green: 0.79, blue: 0.51)
    private let sepia = Color(red: 0.23, green: 0.14, blue: 0.14)
    private let display = Font.custom("HoeflerText-Regular", size: 32, relativeTo: .title)

    private var canSeal: Bool {
        ink != .wet && (ink == .dry || !viewModel.draftText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
    }

    var body: some View {
        VStack(spacing: 14) {
            HStack {
                ZStack {
                    Circle().strokeBorder(brass.opacity(0.7), lineWidth: 0.75)
                    Circle().strokeBorder(brass.opacity(0.35), style: StrokeStyle(lineWidth: 1, dash: [1, 4])).padding(3)
                    Image(systemName: "moon.stars.fill").font(.title3)
                }
                .frame(width: 40, height: 40)
                .rotationEffect(.degrees(!reduceMotion && ink == .wet ? -12 : 0))
                .animation(reduceMotion ? nil : .spring(response: 0.55, dampingFraction: 0.55), value: ink)
                .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    Text("THE ENCHANTED DIARY").font(.caption2.smallCaps()).tracking(2.6)
                    Text("The Night Ledger").font(display).foregroundStyle(.white)
                }
                Spacer()
                Button { showsShelf = true } label: {
                    Image(systemName: "books.vertical").frame(width: 44, height: 44)
                        .overlay(Circle().stroke(brass.opacity(0.5)))
                }
                .accessibilityLabel("Open saved pages")
            }
            .foregroundStyle(brass)

            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text(Date.now, format: .dateTime.month(.wide).day().year())
                    Spacer()
                    Label("Folio \(viewModel.entries.count + 1)", systemImage: "moon.stars")
                }
                .font(.caption.smallCaps())
                Divider()
                Text(viewModel.draftTitle.isEmpty ? "Dear diary," : viewModel.draftTitle)
                    .font(.custom("SnellRoundhand-Bold", size: 30, relativeTo: .title2))
                    .lineLimit(2)
                ZStack(alignment: .topLeading) {
                    Canvas { context, size in
                        var lines = Path()
                        for y in stride(from: 28.0, to: size.height, by: 32.0) {
                            lines.move(to: CGPoint(x: 0, y: y))
                            lines.addLine(to: CGPoint(x: size.width, y: y))
                        }
                        context.stroke(lines, with: .color(sepia.opacity(0.13)), lineWidth: 0.6)
                    }
                    .accessibilityHidden(true)
                    if ink == .blank {
                        Text(viewModel.draftText.isEmpty ? "Write here. Even the margins can keep a secret." : viewModel.draftText)
                            .font(.body.italic()).foregroundStyle(sepia.opacity(0.7)).lineLimit(3)
                            .allowsHitTesting(false)
                    }
                    HandwritingCanvas(canvasView: canvasView) { state in
                        if state == .wet { viewModel.savedMessage = nil }
                        ink = state
                    }
                    .accessibilityLabel("Handwriting page. Use Page notes to type instead.")
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                HStack(spacing: 8) {
                    Image(systemName: "sparkle")
                        .rotationEffect(.degrees(ink == .wet && !reduceMotion ? -32 : 0))
                        .scaleEffect(ink == .wet && !reduceMotion ? 0.75 : 1)
                        .animation(reduceMotion ? nil : .spring(response: 0.45, dampingFraction: 0.6), value: ink)
                    Text(status).font(.footnote.italic())
                }
                .foregroundStyle(sepia)
            }
            .padding(20)
            .foregroundStyle(sepia)
            .background {
                ParchmentBackground()
                    .overlay(alignment: .leading) {
                        LinearGradient(colors: [sepia.opacity(0.22), .clear], startPoint: .leading, endPoint: .trailing)
                            .frame(width: 12).padding(.vertical, 4)
                    }
                    .allowsHitTesting(false)
            }
            .shadow(color: .black.opacity(0.4), radius: 8, y: 4)
            .environment(\.colorScheme, .light)

            if let error = viewModel.errorMessage {
                Text(error).font(.footnote).foregroundStyle(.white)
            }
            HStack {
                Button { showsNotes = true } label: {
                    Label("Page notes", systemImage: "pencil.line").frame(minHeight: 44)
                }
                Spacer()
                Button(action: seal) {
                    Label("Seal page", systemImage: "seal.fill")
                        .padding(.horizontal, 18).frame(minHeight: 44)
                        .foregroundStyle(midnight).background(brass, in: Capsule())
                }
                .disabled(!canSeal)
                .opacity(canSeal ? 1 : 0.55)
            }
            .font(.headline).foregroundStyle(brass)
        }
        .padding(.horizontal, 16).padding(.vertical, 8)
        .background(nightSky)
        .sensoryFeedback(.success, trigger: viewModel.entries.count)
        .sheet(isPresented: $showsNotes) { notes }
        .sheet(isPresented: $showsShelf) { shelf }
    }

    private var nightSky: some View {
        RadialGradient(colors: [Color(red: 0.28, green: 0.19, blue: 0.32), midnight],
                       center: .topTrailing, startRadius: 0, endRadius: 450)
            .overlay {
                Canvas { context, size in
                    let stars = [CGPoint(x: 0.52, y: 15), CGPoint(x: 0.63, y: 36), CGPoint(x: 0.72, y: 20),
                                 CGPoint(x: 0.84, y: 54), CGPoint(x: 0.95, y: 30)].map {
                        CGPoint(x: $0.x * size.width, y: $0.y)
                    }
                    var thread = Path()
                    thread.addLines(stars)
                    context.stroke(thread, with: .color(brass.opacity(0.18)), lineWidth: 0.6)
                    for star in stars {
                        context.fill(Path(ellipseIn: CGRect(x: star.x - 1.5, y: star.y - 1.5, width: 3, height: 3)),
                                     with: .color(brass.opacity(0.55)))
                    }
                }
            }
            .ignoresSafeArea().allowsHitTesting(false).accessibilityHidden(true)
    }

    private var status: String {
        switch ink {
        case .blank: viewModel.savedMessage ?? "The ink is yours. Write at your own pace."
        case .wet: "Wet ink…"
        case .dry: "Ink settled. Still your handwriting."
        }
    }

    private func seal() {
        guard canSeal else { return }
        let drawing = canvasView.drawing
        let data = drawing.strokes.isEmpty ? nil : drawing.dataRepresentation()
        if viewModel.saveDraft(handwriting: data) {
            canvasView.drawing = PKDrawing()
            ink = .blank
        }
    }

    private var notes: some View {
        NavigationStack {
            Form {
                Section("On this page") {
                    TextField("Title (optional)", text: $viewModel.draftTitle)
                    Picker("Mood", selection: $viewModel.selectedMood) {
                        ForEach(DiaryMood.allCases) { mood in Text(mood.title).tag(mood) }
                    }
                }
                if let prompt = viewModel.selectedPrompt {
                    Section("A thought to unlock") { Text(prompt).font(.system(.body, design: .serif)).italic() }
                }
                Section {
                    TextEditor(text: $viewModel.draftText).frame(minHeight: 100)
                        .font(.system(.body, design: .serif)).accessibilityLabel("Page text")
                    if ink == .dry && viewModel.draftText.isEmpty {
                        Button(isReading ? "Reading…" : "Transcribe my ink on this device") {
                            Task { await transcribe() }
                        }
                    }
                } header: { Text("In your words") } footer: {
                    Text("A typed note is optional. Your pen strokes are kept either way.")
                }
                Section {
                    Button(viewModel.isThinking ? "The page is pondering…" : "Ask the page for a reflection") {
                        Task { await viewModel.requestReflection() }
                    }
                    .disabled(viewModel.draftText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    if let reply = viewModel.pageReply { Text(reply).font(.body.italic()) }
                } footer: { Text("Only this title, mood and text go to your configured AI service. Your drawing stays here.") }
                if let error = viewModel.errorMessage { Text(error).foregroundStyle(.red) }
            }
            .disabled(isReading || viewModel.isThinking)
            .scrollContentBackground(.hidden).background(nightSky)
            .navigationTitle("Page notes")
            .toolbar { Button("Done") { showsNotes = false }.disabled(isReading || viewModel.isThinking) }
        }
        .preferredColorScheme(.dark).tint(brass)
        .interactiveDismissDisabled(isReading || viewModel.isThinking)
    }

    private func transcribe() async {
        guard !isReading, viewModel.draftText.isEmpty else { return }
        isReading = true
        defer { isReading = false }
        do {
            let text = try await HandwritingOCR.recognizeText(from: canvasView.drawing)
            if text.isEmpty {
                viewModel.errorMessage = "No words could be read. You can still seal the ink as it is."
            } else {
                viewModel.draftText = text
                viewModel.errorMessage = nil
            }
        } catch {
            viewModel.errorMessage = "Could not transcribe this page: \(error.localizedDescription)"
        }
    }

    private var shelf: some View {
        NavigationStack {
            let pages = viewModel.entries.filter {
                search.isEmpty || $0.title.localizedCaseInsensitiveContains(search)
                    || $0.body.localizedCaseInsensitiveContains(search) || $0.mood.title.localizedCaseInsensitiveContains(search)
            }
            List(pages) { entry in
                NavigationLink {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 16) {
                            Label(entry.mood.title, systemImage: entry.mood.symbol)
                            if let data = entry.handwriting {
                                ArchivedInk(data: data)
                            }
                            if !entry.body.isEmpty { Text(entry.body).textSelection(.enabled) }
                            if let reply = entry.reflection { Text(reply).italic() }
                        }
                        .font(.system(.body, design: .serif))
                        .padding(20).frame(maxWidth: .infinity, alignment: .leading)
                        .foregroundStyle(sepia).background(ParchmentBackground())
                        .padding()
                    }
                    .background(midnight)
                    .navigationTitle(entry.title.isEmpty ? "A sealed page" : entry.title)
                } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(entry.title.isEmpty ? "A sealed page" : entry.title).font(.headline)
                        Label(entry.date.formatted(date: .abbreviated, time: .shortened),
                              systemImage: entry.handwriting == nil ? "text.alignleft" : "hand.draw")
                            .font(.caption).foregroundStyle(brass)
                    }
                }
            }
            .overlay {
                if pages.isEmpty {
                    ContentUnavailableView(search.isEmpty ? "No sealed pages yet" : "No matching pages",
                                           systemImage: "book.closed")
                }
            }
            .navigationTitle("The bookshelf")
            .scrollContentBackground(.hidden).background(nightSky)
            .searchable(text: $search)
            .toolbar { Button("Done") { showsShelf = false } }
        }
        .preferredColorScheme(.dark).tint(brass)
    }
}

private struct ArchivedInk: View {
    let data: Data
    @State private var image: UIImage?
    @State private var error: String?

    var body: some View {
        Group {
            if let image {
                Image(uiImage: image).resizable().scaledToFit().accessibilityLabel("Saved handwriting")
            } else if let error {
                Text(error).font(.footnote)
            } else {
                ProgressView()
            }
        }
        .task(id: data) {
            do {
                let drawing = try PKDrawing(data: data)
                image = drawing.image(from: drawing.bounds.insetBy(dx: -4, dy: -4), scale: 2)
            } catch {
                self.error = "The saved ink could not be opened: \(error.localizedDescription)"
            }
        }
    }
}
