import Foundation

enum TranslationServiceError: Error {
    case invalidResponse
    case emptyTranslation
    case api(String)

    func localizedDescription(using copy: AppCopy) -> String {
        switch self {
        case .invalidResponse:
            return copy.text(.invalidResponse)
        case .emptyTranslation:
            return copy.text(.emptyTranslation)
        case .api(let message):
            return message
        }
    }
}

enum TranslationService {
    private struct APIError: Decodable {
        let message: String
    }

    private struct ChatRequest: Encodable {
        let model: String
        let messages: [Message]
        let temperature: Double
        let max_completion_tokens: Int

        struct Message: Encodable {
            let role: String
            let content: String
        }
    }

    private struct ChatResponse: Decodable {
        let choices: [Choice]?
        let error: APIError?

        struct Choice: Decodable {
            let message: Message
        }

        struct Message: Decodable {
            let content: String?
        }

        var translatedText: String? {
            choices?.first?.message.content
        }
    }

    private struct OpenAIRequest: Encodable {
        let model: String
        let input: String
    }

    private struct OpenAIResponse: Decodable {
        let output: [Output]?
        let error: APIError?

        struct Output: Decodable {
            let content: [Content]?
        }

        struct Content: Decodable {
            let text: String?
        }

        var translatedText: String? {
            output?
                .flatMap { $0.content ?? [] }
                .compactMap(\.text)
                .joined()
        }
    }

    private struct GeminiRequest: Encodable {
        let contents: [Content]

        struct Content: Encodable {
            let parts: [Part]
        }

        struct Part: Encodable {
            let text: String
        }
    }

    private struct GeminiResponse: Decodable {
        let candidates: [Candidate]?
        let error: APIError?

        struct Candidate: Decodable {
            let content: Content?
        }

        struct Content: Decodable {
            let parts: [Part]?
        }

        struct Part: Decodable {
            let text: String?
        }

        var translatedText: String? {
            candidates?
                .flatMap { $0.content?.parts ?? [] }
                .compactMap(\.text)
                .joined()
        }
    }

    private struct ClaudeRequest: Encodable {
        let model: String
        let max_tokens: Int
        let temperature: Double
        let messages: [Message]

        struct Message: Encodable {
            let role: String
            let content: String
        }
    }

    private struct ClaudeResponse: Decodable {
        let content: [Content]?
        let error: APIError?

        struct Content: Decodable {
            let text: String?
        }

        var translatedText: String? {
            content?.compactMap(\.text).joined()
        }
    }

    static func translate(
        _ text: String,
        apiKey: String,
        provider: AIProvider,
        from sourceLanguage: SupportedLanguage,
        to targetLanguage: SupportedLanguage
    ) async throws -> String {
        let prompt = """
        \(AppConfiguration.translationInstructions(from: sourceLanguage, to: targetLanguage))

        TEXT TO TRANSLATE:
        \(text)
        """

        let rawTranslation: String?
        switch provider {
        case .groq:
            rawTranslation = try await requestGroq(prompt: prompt, apiKey: apiKey)
        case .openAI:
            rawTranslation = try await requestOpenAI(prompt: prompt, apiKey: apiKey)
        case .gemini:
            rawTranslation = try await requestGemini(prompt: prompt, apiKey: apiKey)
        case .claude:
            rawTranslation = try await requestClaude(prompt: prompt, apiKey: apiKey)
        }

        guard let rawTranslation else {
            throw TranslationServiceError.emptyTranslation
        }

        let cleaned = cleanOutput(rawTranslation)
        guard !cleaned.isEmpty else {
            throw TranslationServiceError.emptyTranslation
        }
        return cleaned
    }

    private static func requestGroq(prompt: String, apiKey: String) async throws -> String? {
        let body = ChatRequest(
            model: AppConfiguration.groqModel,
            messages: [.init(role: "user", content: prompt)],
            temperature: 0.25,
            max_completion_tokens: 256
        )
        var request = authorizedRequest(
            url: URL(string: "https://api.groq.com/openai/v1/chat/completions")!,
            apiKey: apiKey
        )
        request.httpBody = try JSONEncoder().encode(body)
        let decoded: ChatResponse = try await perform(request)
        return decoded.translatedText
    }

    private static func requestOpenAI(prompt: String, apiKey: String) async throws -> String? {
        let body = OpenAIRequest(model: AppConfiguration.openAIModel, input: prompt)
        var request = authorizedRequest(
            url: URL(string: "https://api.openai.com/v1/responses")!,
            apiKey: apiKey
        )
        request.httpBody = try JSONEncoder().encode(body)
        let decoded: OpenAIResponse = try await perform(request)
        return decoded.translatedText
    }

    private static func requestGemini(prompt: String, apiKey: String) async throws -> String? {
        let body = GeminiRequest(contents: [.init(parts: [.init(text: prompt)])])
        let url = URL(string: "https://generativelanguage.googleapis.com/v1beta/models/\(AppConfiguration.geminiModel):generateContent")!
        var request = basicRequest(url: url)
        request.setValue(apiKey, forHTTPHeaderField: "x-goog-api-key")
        request.httpBody = try JSONEncoder().encode(body)
        let decoded: GeminiResponse = try await perform(request)
        return decoded.translatedText
    }

    private static func requestClaude(prompt: String, apiKey: String) async throws -> String? {
        let body = ClaudeRequest(
            model: AppConfiguration.claudeModel,
            max_tokens: 256,
            temperature: 0.25,
            messages: [.init(role: "user", content: prompt)]
        )
        var request = basicRequest(url: URL(string: "https://api.anthropic.com/v1/messages")!)
        request.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
        request.httpBody = try JSONEncoder().encode(body)
        let decoded: ClaudeResponse = try await perform(request)
        return decoded.translatedText
    }

    private static func basicRequest(url: URL) -> URLRequest {
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 30
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        return request
    }

    private static func authorizedRequest(url: URL, apiKey: String) -> URLRequest {
        var request = basicRequest(url: url)
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        return request
    }

    private static func perform<Response: Decodable>(_ request: URLRequest) async throws -> Response {
        let session = URLSession(configuration: .ephemeral)
        let (data, response) = try await session.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw TranslationServiceError.invalidResponse
        }

        guard (200..<300).contains(httpResponse.statusCode) else {
            let message = (try? JSONDecoder().decode(ErrorEnvelope.self, from: data))?.error.message
            throw TranslationServiceError.api(message ?? "HTTP \(httpResponse.statusCode)")
        }

        guard let decoded = try? JSONDecoder().decode(Response.self, from: data) else {
            throw TranslationServiceError.invalidResponse
        }
        return decoded
    }

    private struct ErrorEnvelope: Decodable {
        let error: APIError
    }

    private static func cleanOutput(_ output: String) -> String {
        output
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .trimmingCharacters(in: CharacterSet(charactersIn: "\"«»“”"))
    }
}
