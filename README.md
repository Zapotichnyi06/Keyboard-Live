# Keyboard Live

[![CI](https://github.com/Zapotichnyi06/Keyboard-Live/actions/workflows/ci.yml/badge.svg)](https://github.com/Zapotichnyi06/Keyboard-Live/actions/workflows/ci.yml)

A native iOS keyboard for translating messages where you write them. Type normally, select a passage or place the cursor after a paragraph, and translate with your own AI provider account.

## Features

- English QWERTY, French AZERTY, Russian and Ukrainian layouts.
- Translation of selected text or the visible paragraph before the cursor.
- A preview with **Insert** and **Cancel**, enabled by default; optional direct replacement.
- **Restore original** while the translated text, field and cursor remain unchanged.
- Casual and formal communication styles.
- Groq, OpenAI, Gemini and Claude integrations, with a separate model ID and Keychain credential for each provider.
- Cancellation when typing, moving the cursor, changing settings or leaving the keyboard makes a result stale.
- Automatic capitalization, double-space period, Shift/Caps Lock and hold-to-delete.
- Long-press accent menus, including French `é è ê ë`, `à â æ`, `ô œ`, Russian `ё ъ` and Ukrainian `ґ`.
- A monochrome settings app, localized in English, French, Russian and Ukrainian.
- An optional sample translator in the app to check configuration before using the keyboard.

## Requirements

- iOS 17 or newer and Xcode 16 or newer.
- A valid API key and a model available to your chosen provider account.
- Full Access for network translation from the keyboard. Ordinary typing does not require it.

## Run locally

1. Clone the repository and open `Keyboard - Live.xcodeproj`.
2. Select the **Keyboard - Live** scheme and your iPhone or an installed iOS simulator.
3. Set your own signing team and configure matching App Group and shared Keychain entitlements for both targets when running on a device.
4. Build and launch the app. Choose the languages, style, provider and model; save your API key.
5. In iOS Settings, go to **General → Keyboard → Keyboards → Add New Keyboard** and enable **Keyboard - Live**.
6. Enable **Allow Full Access** for translation requests.
7. In an app that allows third-party keyboards, switch to Keyboard Live using the globe button.

The settings shortcut opens this app's iOS Settings page; keyboard installation and Full Access still require the system Settings steps above.

Model defaults live in `Shared/AppConfiguration.swift`. Model access and availability depend on the provider account and can change. Enter a different model ID in the app if necessary; leaving the field empty restores that provider's configured default. A saved key means it is stored locally, not that the provider has accepted it. The sample translator makes an actual request only when you tap Translate; provider charges may apply.

## How translation works

1. Capture the host field's identifier, visible text on both sides of the cursor and any selection.
2. Send the selection, or the visible current paragraph, to the selected provider. Instructions and user content are separate API fields/messages.
3. Require a completed response. Partial output, blocked output and failures leave the original text untouched.
4. Verify the field and context again before showing or inserting the result.
5. Keep one in-memory undo record only while the post-translation context is still unchanged.

There are no automatic network retries or provider fallbacks. An explicit new tap starts a new request. Cancellation suppresses late results; it cannot guarantee that a provider stops processing or charging for a request it already received.

## Architecture

| Component | Responsibility |
| --- | --- |
| `KeyboardExtension/KeyboardViewController.swift` | Input actions, host context, preview/apply/undo and keyboard lifecycle |
| `KeyboardExtension/KeyboardView.swift` | UIKit key construction, layout, styling and accent menus |
| `KeyboardExtension/ProxyDocument.swift` | Adapts the iOS text proxy to the tested document-editing interface |
| `KeyboardExtension/TranslationPreviewView.swift` | Read-only original/result preview and insert/cancel actions |
| `LiveTranslateKeyboardApp/ContentView.swift` | SwiftUI settings and setup presentation |
| `LiveTranslateKeyboardApp/SettingsViewModel.swift` | Settings synchronization, credential actions and sample translation state |
| `Shared/TranslationCoordinator.swift` | Request ownership, cancellation and suppression of stale completions |
| `Shared/TranslationService.swift` | Input validation, reusable ephemeral HTTP transport and typed errors |
| `Shared/*TranslationAdapter.swift` | Provider-specific request encoding and completed-response decoding |
| `Shared/DocumentEditing.swift` | Context matching, undo eligibility and typing rules |
| `Shared/SettingsStore.swift` | Testable App Group preferences and migration-compatible language pairs |
| `Shared/SharedKeychain.swift`, `Shared/CredentialStore.swift` | Shared credentials and non-destructive key updates |
| `Shared/TranslationModels.swift`, `Shared/KeyboardLayout.swift` | Languages, providers, styles, layouts and alternate characters |
| `Shared/AppCopy.swift`, `Shared/FeatureCopy.swift` | Localized interface text |

Both Xcode targets compile the same shared source files. A dependency-free Swift package compiles that same core for automated tests; it is not a second implementation.

## Privacy and platform limits

- Translation text is sent directly to the selected provider only after a translation action. Each provider's account settings and data policies apply.
- API keys stay in the shared iOS Keychain. Updating a key uses an update-first operation rather than deleting the old item before attempting to save the new one.
- The app does not create translation history, text logs or automatic clipboard copies. Preview, undo and sample results are held in memory.
- iOS and the host app control the available document context. A long paragraph may be truncated before this keyboard receives it; the keyboard does not try to read around that restriction. Use a selection or review the preview for precise scope.
- Restore original is deliberately unavailable when iOS cannot expose the whole inserted result, or after the field, cursor or surrounding text changes. A new keyboard session clears it.
- Secure fields and apps that disallow third-party keyboards use the system keyboard. Layout and behavior still require verification on real devices and host apps.
- Messages are limited to 4,000 characters per request. A model may reach its output limit sooner; incomplete output is rejected.

## Verification

GitHub Actions runs the shared-core tests and an unsigned simulator build on every push to `main` and each pull request. CI uses local fixtures and requires no API keys or signing credentials.

Run core tests without API keys or network access:

```sh
swift test
```

Build both iOS targets for a simulator:

```sh
xcodebuild -project 'Keyboard - Live.xcodeproj' \
  -scheme 'Keyboard - Live' -configuration Debug \
  -destination 'generic/platform=iOS Simulator' \
  CODE_SIGNING_ALLOWED=NO build
```

Tests cover document/selection guards, undo invalidation, typing rules, settings fallback and language-pair migration, Keychain write failures, all four provider formats, incomplete and malformed responses, HTTP errors and late/cancelled requests. They use local fixtures and test doubles, not real provider credentials.

Before distributing a release, also exercise the app and installed keyboard on a device: setup and shared credentials, Full Access, selection and long paragraphs, typing during translation, field/cursor changes, preview/undo, accent menus, hold-delete while dismissing, and light/dark appearance. A successful build alone does not establish those runtime behaviors or translation quality.

## API references

- [Apple: UITextDocumentProxy](https://developer.apple.com/documentation/uikit/uitextdocumentproxy)
- [Groq: OpenAI compatibility](https://console.groq.com/docs/openai)
- [OpenAI: Responses API](https://developers.openai.com/api/reference/resources/responses/methods/create)
- [Gemini: Generate content](https://ai.google.dev/api/generate-content)
- [Claude: Messages API](https://platform.claude.com/docs/en/api/messages/create)

## License

No open-source license has been selected for this repository.
