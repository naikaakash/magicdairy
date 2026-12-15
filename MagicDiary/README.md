# The Enchanted Diary

A private, parchment-themed journal for everyday life—not a romance chatbot. Write
full entries, name the day's mood, use a rotating reflection prompt, and revisit
or search saved pages. The optional enchanted-page reflection is a small, thoughtful
response to an entry, never a substitute for the entry itself.

The visual language is original storybook fantasy: aged paper, deep plum, warm
brass, system serif typography, and restrained sparkle animations. It does not use
Harry Potter artwork, names, or proprietary typefaces.

## What is here

- `Sources/DiaryKit` — journal entry model, local JSON archive, prompts, optional
  Foundry client, and shared view model.
- `Sources/MagicDiaryMac` — Mac writing page and searchable archive with mood,
  prompts, edit/delete, and optional page reflections.
- `Sources/MagicDiaryCLI` — terminal reflection prototype.
- `MagicDiaryPhone` — iPhone handwriting prototype; recognized writing is saved
  before the optional reply is requested.

## Run the Mac app

Open `MagicDiaryPhone/MagicDiaryPhone.xcodeproj` for the iOS app, or build/run the
Mac target from Xcode. The shared Swift package is in `MagicDiary`.

The journal itself works without an AI connection. Diary pages are saved locally
in the app's Application Support directory as `MagicDiary/entries.json`. If
configured, tapping **Ask the page** sends the current entry to the configured
Azure AI Foundry Anthropic-compatible endpoint for a reflection.

## Optional AI connection

Provide these environment variables to the Mac app or CLI:

- `ANTHROPIC_FOUNDRY_BASE_URL`
- `ANTHROPIC_FOUNDRY_API_KEY`
- `ANTHROPIC_DEFAULT_SONNET_MODEL` (defaults to `claude-sonnet-5`)

The CLI can be run with `cd MagicDiary && swift run MagicDiaryCLI`. The iPhone app
does not require AI credentials to open or save pages.
