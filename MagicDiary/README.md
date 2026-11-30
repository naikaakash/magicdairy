# Magic Diary

A Harry-Potter-diary-style gift: you write a question, Claude (via Azure AI Foundry)
writes back in character, revealed like ink appearing on the page.

## Layout

- `Sources/DiaryKit` — shared logic: Foundry config/client, the typewriter-reveal view model.
  No SwiftUI, builds with just Xcode Command Line Tools.
- `Sources/MagicDiaryCLI` — terminal simulator for DiaryKit. Works today, no Xcode needed.
- `Sources/MagicDiaryMac` — SwiftUI Mac app (the real "diary page" UI). **Requires full Xcode**
  (the SwiftUI macro plugin isn't in Command Line Tools), will build once Xcode is installed.
- Later: an iOS app target (via an Xcode project) reusing `DiaryKit` as-is, to run on iPhone.

## Running the terminal simulator

```
cd /Users/aakash/src/AI_Project
set -a; source .env; set +a
source ~/.zshrc
cd MagicDiary
swift run MagicDiaryCLI
```

Type an entry, press Return, watch the diary write back. Empty line or Ctrl-D closes the book.

## Environment variables required

- `ANTHROPIC_FOUNDRY_BASE_URL` — Azure AI Foundry Anthropic-compatible base URL (set in `~/.zshrc`)
- `ANTHROPIC_FOUNDRY_API_KEY` — Foundry key (in project `.env`, gitignored)
- `ANTHROPIC_DEFAULT_SONNET_MODEL` — model id, defaults to `claude-sonnet-5` if unset

## Next steps

1. Install Xcode from the App Store (needed for any SwiftUI view, Mac or iOS).
2. `swift build --target MagicDiaryMac` and `swift run MagicDiaryMac` to see the real diary page UI.
3. Wrap this package in an Xcode iOS app project and run on iPhone via a USB-connected device or the simulator.
