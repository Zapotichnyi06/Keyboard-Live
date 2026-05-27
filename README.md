# Keyboard - Live

Keyboard - Live is an iOS keyboard extension for fast, casual translation directly inside chats.

It is built for real conversations: short messages, friendly tone, modern chat phrasing, and quick switching between supported languages.

## Features

- Custom iOS keyboard extension
- Live translation from the text before the cursor
- Very chatty translation style for friendly messages
- Support for English, French, Russian, and Ukrainian
- AI provider selection: Groq, OpenAI, Gemini, and Claude
- Secure API key storage with Keychain
- Dark Apple-inspired keyboard layout
- Long-press alternate characters like `ё`, `ъ`, `ґ`, `é`, and `ç`
- Fast delete repeat and Shift/Caps Lock behavior

## How It Works

1. Open the app and choose your keyboard language, target language, and AI provider.
2. Save your API key locally.
3. Enable the keyboard in iOS Settings.
4. Type in any app, then tap the translate button on the keyboard.
5. The keyboard replaces the current text with a ready-to-send chat-style translation.

## Translation Style

Keyboard - Live is tuned for casual friend-to-friend messaging. Translations are designed to be:

- short and natural
- informal and direct
- closer to chat language than textbook language
- comfortable with common abbreviations and slang when appropriate

Examples of supported chat-style output include common forms such as `u`, `rn`, `idk`, `btw`, `lol`, `tkt`, `jsp`, `mdr`, and similar native shorthand when it fits the message.

## Supported Languages

| Keyboard Language | Target Translation |
| --- | --- |
| English | English, French, Russian, Ukrainian |
| French | English, French, Russian, Ukrainian |
| Russian | English, French, Russian, Ukrainian |
| Ukrainian | English, French, Russian, Ukrainian |

The app prevents selecting the same source and target language.

## AI Providers

Keyboard - Live supports bring-your-own-key access for:

- Groq
- OpenAI
- Gemini
- Claude

API keys are stored locally in the iOS Keychain and are not committed to the project.

## Requirements

- Xcode 16 or newer
- iOS 17 or newer
- A valid API key for at least one supported provider

## Setup

1. Clone the repository.
2. Open `Keyboard - Live.xcodeproj` in Xcode.
3. Select the `Keyboard - Live` scheme.
4. Build and run the app on an iPhone or iOS Simulator.
5. On device, enable the keyboard in:

   `Settings -> General -> Keyboard -> Keyboards -> Add New Keyboard`

6. Grant Full Access if translation requests should work from the keyboard extension.

## Privacy

API keys are saved in Keychain. Translation requests are sent only to the selected AI provider when the translate button is tapped.

The keyboard does not translate automatically while typing.

## Project Structure

```text
KeyboardExtension/          iOS keyboard extension UI and input logic
LiveTranslateKeyboardApp/   Main SwiftUI settings app
Shared/                     Shared settings, keychain, configuration, and translation service
```

## License

No license has been added yet.
