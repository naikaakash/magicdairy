import SwiftUI
import DiaryKit

private enum DiarySection: String, CaseIterable {
    case today = "Today"
    case archive = "Archive"
}

struct DiaryView: View {
    @ObservedObject var viewModel: MagicPageViewModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var section: DiarySection = .today
    @State private var searchText = ""
    @State private var selectedEntryID: UUID?
    @State private var promptIndex = 0

    private let ink = Color(red: 0.18, green: 0.13, blue: 0.20)
    private let plum = Color(red: 0.25, green: 0.16, blue: 0.29)
    private let gold = Color(red: 0.79, green: 0.62, blue: 0.32)
    private let paper = Color(red: 0.96, green: 0.92, blue: 0.81)

    private var filteredEntries: [DiaryEntry] {
        guard !searchText.isEmpty else { return viewModel.entries }
        return viewModel.entries.filter {
            $0.title.localizedCaseInsensitiveContains(searchText)
                || $0.body.localizedCaseInsensitiveContains(searchText)
                || $0.mood.title.localizedCaseInsensitiveContains(searchText)
        }
    }

    private var selectedEntry: DiaryEntry? {
        viewModel.entries.first { $0.id == selectedEntryID }
    }

    var body: some View {
        HStack(spacing: 0) {
            sidebar
            Rectangle().fill(gold.opacity(0.18)).frame(width: 1)
            Group {
                if section == .today {
                    editor
                } else {
                    archive
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(red: 0.12, green: 0.09, blue: 0.16))
        }
        .frame(minWidth: 920, minHeight: 720)
        .background(Color(red: 0.12, green: 0.09, blue: 0.16))
        .preferredColorScheme(.dark)
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 26) {
            HStack(spacing: 10) {
                Image(systemName: "sparkles")
                    .font(.system(size: 23, weight: .light))
                    .foregroundStyle(gold)
                    .symbolEffect(.pulse, isActive: !reduceMotion && viewModel.isThinking)
                VStack(alignment: .leading, spacing: 2) {
                    Text("THE LITTLE")
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .tracking(2.2)
                    Text("Enchanted Diary")
                        .font(.custom("SnellRoundhand-Bold", size: 23, relativeTo: .title3))
                        .foregroundStyle(paper)
                }
            }
            .padding(.top, 12)

            VStack(alignment: .leading, spacing: 8) {
                ForEach(DiarySection.allCases, id: \.self) { item in
                    Button {
                        withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.25)) {
                            section = item
                        }
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: item == .today ? "pencil.and.outline" : "books.vertical")
                                .frame(width: 18)
                            Text(item.rawValue)
                                .font(.system(size: 14, weight: .medium))
                            Spacer()
                            if item == .archive {
                                Text("\(viewModel.entries.count)")
                                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                                    .foregroundStyle(gold)
                            }
                        }
                        .foregroundStyle(section == item ? paper : paper.opacity(0.64))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 11)
                        .background(section == item ? .white.opacity(0.09) : .clear, in: RoundedRectangle(cornerRadius: 10))
                    }
                    .buttonStyle(.plain)
                }
            }

            Spacer()

            VStack(alignment: .leading, spacing: 7) {
                Text("A private place")
                    .font(.system(size: 13, weight: .semibold, design: .serif))
                    .foregroundStyle(paper)
                Text("Saved pages stay on this device. A page is shared with your configured AI service only when you tap Ask the page.")
                    .font(.system(size: 11))
                    .foregroundStyle(paper.opacity(0.56))
                    .fixedSize(horizontal: false, vertical: true)
                    .lineSpacing(3)
            }
            .padding(14)
            .background(.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 12))
            .padding(.bottom, 8)
        }
        .padding(.horizontal, 18)
        .frame(width: 228)
        .background(Color(red: 0.15, green: 0.11, blue: 0.20))
    }

    private var editor: some View {
        ScrollView {
            VStack(spacing: 22) {
                pageHeading
                VStack(alignment: .leading, spacing: 22) {
                    HStack {
                        Label(Date.now.formatted(date: .complete, time: .omitted), systemImage: "calendar")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(ink.opacity(0.56))
                        Spacer()
                        Text("YOUR PRIVATE PAGES")
                            .font(.system(size: 9, weight: .bold, design: .rounded))
                            .tracking(1.8)
                            .foregroundStyle(ink.opacity(0.40))
                    }

                    TextField("Give this day a title (optional)", text: $viewModel.draftTitle)
                        .font(.system(size: 29, design: .serif))
                        .textFieldStyle(.plain)
                        .foregroundStyle(ink)
                        .accessibilityLabel("Entry title")

                    moodPicker

                    promptCard

                    TextEditor(text: $viewModel.draftText)
                        .font(.system(size: 18, design: .serif))
                        .foregroundStyle(ink)
                        .scrollContentBackground(.hidden)
                        .frame(minHeight: 270)
                        .overlay(alignment: .topLeading) {
                            if viewModel.draftText.isEmpty {
                                Text("Dear diary,\n\nNo perfect opening required. Start anywhere.")
                                    .font(.system(size: 18, design: .serif))
                                    .foregroundStyle(ink.opacity(0.42))
                                    .padding(.top, 8)
                                    .padding(.leading, 5)
                                    .allowsHitTesting(false)
                            }
                        }
                        .accessibilityLabel("Write your journal entry")

                    if let reflection = viewModel.pageReply {
                        reflectionCard(reflection)
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    }

                    if let message = viewModel.savedMessage {
                        Label(message, systemImage: "checkmark.seal.fill")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Color(red: 0.19, green: 0.42, blue: 0.27))
                            .transition(.scale.combined(with: .opacity))
                    }

                    if let error = viewModel.errorMessage {
                        Label(error, systemImage: "exclamationmark.triangle")
                            .font(.system(size: 12))
                            .foregroundStyle(Color(red: 0.63, green: 0.23, blue: 0.18))
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    HStack(spacing: 12) {
                        Button {
                            withAnimation(reduceMotion ? nil : .spring(response: 0.38, dampingFraction: 0.72)) {
                                _ = viewModel.saveDraft()
                            }
                        } label: {
                            Label("Save this page", systemImage: "bookmark.fill")
                                .font(.system(size: 13, weight: .semibold))
                                .padding(.horizontal, 17)
                                .padding(.vertical, 12)
                                .foregroundStyle(.white)
                                .background(plum, in: Capsule())
                        }
                        .buttonStyle(.plain)

                        Button {
                            Task { await viewModel.requestReflection() }
                        } label: {
                            Label(viewModel.isThinking ? "The page is pondering…" : "Ask the page", systemImage: "sparkles")
                                .font(.system(size: 13, weight: .medium))
                                .padding(.horizontal, 15)
                                .padding(.vertical, 11)
                                .foregroundStyle(plum)
                                .background(gold.opacity(0.18), in: Capsule())
                        }
                        .buttonStyle(.plain)
                        .disabled(viewModel.isThinking)

                        Spacer()
                        Text("Only save when you're ready.")
                            .font(.system(size: 11))
                            .foregroundStyle(ink.opacity(0.48))
                    }
                }
                .padding(34)
                .foregroundStyle(ink)
                .background {
                    ParchmentBackground()
                        .overlay(alignment: .topTrailing) {
                            Image(systemName: "sparkle")
                                .font(.system(size: 22, weight: .ultraLight))
                                .foregroundStyle(gold.opacity(0.5))
                                .padding(25)
                                .rotationEffect(.degrees(-12))
                        }
                }
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(gold.opacity(0.48), lineWidth: 1))
                .shadow(color: .black.opacity(0.35), radius: 25, x: 0, y: 12)
            }
            .frame(maxWidth: 740)
            .padding(.horizontal, 44)
            .padding(.vertical, 34)
            .frame(maxWidth: .infinity)
        }
    }

    private var pageHeading: some View {
        HStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: 6) {
                Text("A page for your thoughts")
                    .font(.custom("HoeflerText-Regular", size: 32, relativeTo: .title))
                    .foregroundStyle(paper)
                Text("The day, as you lived it—not as anyone else expects it.")
                    .font(.system(size: 12))
                    .foregroundStyle(paper.opacity(0.58))
            }
            Spacer()
            Button {
                viewModel.startNewEntry()
            } label: {
                Label("New page", systemImage: "plus")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(gold)
            }
            .buttonStyle(.plain)
        }
    }

    private var moodPicker: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("THE WEATHER INSIDE")
                .font(.system(size: 9, weight: .bold, design: .rounded))
                .tracking(1.7)
                .foregroundStyle(ink.opacity(0.48))
            HStack(spacing: 8) {
                ForEach(DiaryMood.allCases) { mood in
                    Button {
                        viewModel.selectedMood = mood
                    } label: {
                        Label(mood.title, systemImage: mood.symbol)
                            .font(.system(size: 11, weight: viewModel.selectedMood == mood ? .semibold : .regular))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                            .foregroundStyle(viewModel.selectedMood == mood ? .white : ink.opacity(0.75))
                            .background(viewModel.selectedMood == mood ? plum : ink.opacity(0.06), in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var promptCard: some View {
        let prompt = viewModel.selectedPrompt ?? (promptIndex == 0 ? DiaryPrompts.today : DiaryPrompts.all[promptIndex % DiaryPrompts.all.count])
        return HStack(alignment: .top, spacing: 12) {
            Image(systemName: "sparkles")
                .foregroundStyle(gold)
                .rotationEffect(.degrees(!reduceMotion && promptIndex.isMultiple(of: 2) ? -12 : 0))
                .animation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.55), value: promptIndex)
            VStack(alignment: .leading, spacing: 6) {
                Text("A THOUGHT TO UNLOCK")
                    .font(.system(size: 9, weight: .bold, design: .rounded))
                    .tracking(1.5)
                    .foregroundStyle(ink.opacity(0.5))
                Text(prompt)
                    .font(.system(size: 15, design: .serif))
                    .foregroundStyle(ink)
            }
            Spacer()
            Button("Another") {
                let currentPrompt = viewModel.selectedPrompt ?? DiaryPrompts.today
                let currentIndex = DiaryPrompts.all.firstIndex(of: currentPrompt) ?? promptIndex
                promptIndex = (currentIndex + 1) % DiaryPrompts.all.count
                viewModel.selectedPrompt = DiaryPrompts.all[promptIndex]
            }
            .font(.system(size: 11, weight: .medium))
            .buttonStyle(.plain)
            .foregroundStyle(plum)
        }
        .padding(14)
        .background(gold.opacity(0.13), in: RoundedRectangle(cornerRadius: 10))
    }

    private func reflectionCard(_ reflection: String) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            Label("A note from the page", systemImage: "sparkles")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(plum)
            Text(reflection)
                .font(.system(size: 15, design: .serif))
                .foregroundStyle(ink)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.white.opacity(0.38), in: RoundedRectangle(cornerRadius: 10))
    }

    private var archive: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 5) {
                    Text("The archive")
                        .font(.system(size: 30, design: .serif))
                        .foregroundStyle(paper)
                    Text("\(viewModel.entries.count) \(viewModel.entries.count == 1 ? "page" : "pages") gathered so far")
                        .font(.system(size: 12))
                        .foregroundStyle(paper.opacity(0.56))
                }
                Spacer()
                Button {
                    section = .today
                    viewModel.startNewEntry()
                } label: {
                    Label("Write today", systemImage: "pencil")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(gold)
                }
                .buttonStyle(.plain)
            }

            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass").foregroundStyle(paper.opacity(0.5))
                TextField("Search words, titles, moods…", text: $searchText)
                    .textFieldStyle(.plain)
                    .foregroundStyle(paper)
            }
            .padding(12)
            .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 10))

            HStack(spacing: 16) {
                ScrollView {
                    LazyVStack(spacing: 9) {
                        if filteredEntries.isEmpty {
                            Text(searchText.isEmpty ? "Your first page is waiting." : "No pages found. Try another word.")
                                .font(.system(size: 14, design: .serif))
                                .foregroundStyle(paper.opacity(0.55))
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(20)
                        }
                        ForEach(filteredEntries) { entry in
                            Button {
                                selectedEntryID = entry.id
                            } label: {
                                VStack(alignment: .leading, spacing: 7) {
                                    HStack {
                                        Text(entry.date.formatted(date: .abbreviated, time: .omitted))
                                            .font(.system(size: 10, weight: .medium))
                                            .foregroundStyle(gold)
                                        Spacer()
                                        Image(systemName: entry.mood.symbol)
                                            .font(.system(size: 11))
                                            .foregroundStyle(gold)
                                    }
                                    Text(entry.title.isEmpty ? "Untitled page" : entry.title)
                                        .font(.system(size: 16, design: .serif))
                                        .foregroundStyle(paper)
                                    Text(entry.body)
                                        .font(.system(size: 11))
                                        .foregroundStyle(paper.opacity(0.55))
                                        .lineLimit(2)
                                        .multilineTextAlignment(.leading)
                                }
                                .padding(14)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(selectedEntryID == entry.id ? .white.opacity(0.1) : .white.opacity(0.04), in: RoundedRectangle(cornerRadius: 10))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .frame(width: 280)

                if let entry = selectedEntry {
                    archiveDetail(entry)
                } else {
                    VStack(spacing: 12) {
                        Image(systemName: "book.closed")
                            .font(.system(size: 35, weight: .ultraLight))
                            .foregroundStyle(gold.opacity(0.75))
                        Text("Choose a page to revisit")
                            .font(.system(size: 17, design: .serif))
                            .foregroundStyle(paper.opacity(0.68))
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(.white.opacity(0.035), in: RoundedRectangle(cornerRadius: 14))
                }
            }
        }
        .padding(34)
    }

    private func archiveDetail(_ entry: DiaryEntry) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    Label(entry.date.formatted(date: .complete, time: .omitted), systemImage: "calendar")
                    Spacer()
                    Button(role: .destructive) {
                        viewModel.delete(entry)
                        selectedEntryID = nil
                    } label: {
                        Image(systemName: "trash")
                    }
                    .buttonStyle(.plain)
                }
                .font(.system(size: 11))
                .foregroundStyle(ink.opacity(0.55))

                Text(entry.title.isEmpty ? "Untitled page" : entry.title)
                    .font(.system(size: 28, design: .serif))
                    .foregroundStyle(ink)
                Label(entry.mood.title, systemImage: entry.mood.symbol)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(plum)
                if let prompt = entry.prompt {
                    Text(prompt)
                        .font(.system(size: 14, design: .serif))
                        .foregroundStyle(ink.opacity(0.58))
                        .italic()
                }
                Text(entry.body)
                    .font(.system(size: 16, design: .serif))
                    .foregroundStyle(ink)
                    .lineSpacing(6)
                    .textSelection(.enabled)
                if let reflection = entry.reflection {
                    reflectionCard(reflection)
                }
                Button {
                    viewModel.open(entry)
                    section = .today
                } label: {
                    Label("Edit this page", systemImage: "pencil")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 15)
                        .padding(.vertical, 10)
                        .background(plum, in: Capsule())
                }
                .buttonStyle(.plain)
            }
            .padding(26)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(ParchmentBackground())
            .clipShape(RoundedRectangle(cornerRadius: 8))
        }
        .padding(.leading, 4)
    }
}
