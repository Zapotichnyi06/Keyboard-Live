import Foundation

struct TranslationRequest: Equatable {
    let text: String
    let provider: AIProvider
    let model: String
    let source: SupportedLanguage
    let target: SupportedLanguage
    let style: TranslationStyle

    func validate() throws {
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw TranslationServiceError.emptyInput
        }
        guard text.count <= 4_000 else { throw TranslationServiceError.inputTooLong }
        guard source != target else { throw TranslationServiceError.sameLanguage }
        let allowed = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-_.:/")
        guard !model.isEmpty, model.count <= 160,
              model.unicodeScalars.allSatisfy(allowed.contains),
              !model.contains(".."), provider != .gemini || !model.contains("/") else {
            throw TranslationServiceError.invalidModel
        }
    }
}

protocol TranslationServing {
    func translate(_ request: TranslationRequest, apiKey: String) async throws -> String
}

extension AIProvider {
    var defaultModel: String {
        switch self {
        case .groq: return AppConfiguration.groqModel
        case .openAI: return AppConfiguration.openAIModel
        case .gemini: return AppConfiguration.geminiModel
        case .claude: return AppConfiguration.claudeModel
        }
    }
}
