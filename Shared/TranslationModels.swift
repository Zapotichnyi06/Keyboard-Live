import Foundation

enum SupportedLanguage: String, CaseIterable, Identifiable {
    case english
    case french
    case russian
    case ukrainian

    var id: String { rawValue }

    var nativeName: String {
        switch self {
        case .english: return "English"
        case .french: return "Français"
        case .russian: return "Русский"
        case .ukrainian: return "Українська"
        }
    }

    var shortName: String {
        switch self {
        case .english: return "EN"
        case .french: return "FR"
        case .russian: return "RU"
        case .ukrainian: return "UK"
        }
    }

    var promptName: String {
        switch self {
        case .english: return "English"
        case .french: return "French"
        case .russian: return "Russian"
        case .ukrainian: return "Ukrainian"
        }
    }
}

enum TranslationStyle: String, CaseIterable {
    case casual
    case formal

    var titleKey: CopyKey {
        switch self {
        case .casual: return .casualStyle
        case .formal: return .formalStyle
        }
    }
}

enum AIProvider: String, CaseIterable, Identifiable {
    case groq
    case openAI
    case gemini
    case claude

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .groq: return "Groq"
        case .openAI: return "OpenAI"
        case .gemini: return "Gemini"
        case .claude: return "Claude"
        }
    }

    var keyPlaceholder: String {
        switch self {
        case .groq: return "gsk_..."
        case .openAI: return "sk-..."
        case .gemini: return "AIza..."
        case .claude: return "sk-ant-..."
        }
    }
}
