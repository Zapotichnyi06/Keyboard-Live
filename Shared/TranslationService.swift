import Foundation

enum TranslationServiceError: Error, Equatable {
    case emptyInput, inputTooLong, sameLanguage, invalidModel
    case invalidResponse, emptyTranslation, incompleteResponse, blocked
    case unauthorized, forbidden, rateLimited, unavailable, network, timeout
    case http(Int)

    func localizedDescription(using copy: AppCopy) -> String {
        switch self {
        case .emptyInput: return copy.text(.noText)
        case .inputTooLong: return copy.feature(.inputTooLong)
        case .sameLanguage: return copy.feature(.sameLanguage)
        case .invalidModel: return copy.feature(.invalidModel)
        case .invalidResponse: return copy.text(.invalidResponse)
        case .emptyTranslation: return copy.text(.emptyTranslation)
        case .incompleteResponse: return copy.feature(.incompleteResponse)
        case .blocked: return copy.feature(.blocked)
        case .unauthorized: return copy.feature(.unauthorized)
        case .forbidden: return copy.feature(.forbidden)
        case .rateLimited: return copy.feature(.rateLimited)
        case .unavailable: return copy.feature(.unavailable)
        case .network: return copy.feature(.network)
        case .timeout: return copy.feature(.timeout)
        case .http(let code): return "\(copy.text(.translationFailed)) (HTTP \(code))"
        }
    }
}

protocol HTTPTransport {
    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse)
}

private final class NoRedirectDelegate: NSObject, URLSessionTaskDelegate {
    func urlSession(_ session: URLSession, task: URLSessionTask,
                    willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest,
                    completionHandler: @escaping (URLRequest?) -> Void) {
        completionHandler(nil)
    }
}

final class URLSessionTransport: HTTPTransport {
    private let session: URLSession

    init() {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.urlCache = nil
        configuration.httpShouldSetCookies = false
        configuration.timeoutIntervalForRequest = 30
        configuration.timeoutIntervalForResource = 45
        session = URLSession(configuration: configuration, delegate: NoRedirectDelegate(), delegateQueue: nil)
    }

    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        let (data, response) = try await session.data(for: request)
        guard let response = response as? HTTPURLResponse else {
            throw TranslationServiceError.invalidResponse
        }
        return (data, response)
    }

    deinit { session.invalidateAndCancel() }
}

protocol TranslationProviderAdapter {
    func makeRequest(_ input: TranslationRequest, apiKey: String) throws -> URLRequest
    func translation(from data: Data) throws -> String
}

extension TranslationProviderAdapter {
    func request(url: String, body: [String: Any], headers: [String: String]) throws -> URLRequest {
        guard let url = URL(string: url) else { throw TranslationServiceError.invalidModel }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 30
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        for (key, value) in headers { request.setValue(value, forHTTPHeaderField: key) }
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        return request
    }

    func instructions(for input: TranslationRequest) -> String {
        AppConfiguration.translationInstructions(from: input.source, to: input.target, style: input.style)
    }
}

struct TranslationService: TranslationServing {
    private let transport: HTTPTransport
    init(transport: HTTPTransport = URLSessionTransport()) { self.transport = transport }

    func translate(_ input: TranslationRequest, apiKey: String) async throws -> String {
        try input.validate()
        guard !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              !apiKey.contains("\n"), !apiKey.contains("\r") else {
            throw TranslationServiceError.unauthorized
        }
        let adapter: TranslationProviderAdapter
        switch input.provider {
        case .groq: adapter = GroqTranslationAdapter()
        case .openAI: adapter = OpenAITranslationAdapter()
        case .gemini: adapter = GeminiTranslationAdapter()
        case .claude: adapter = ClaudeTranslationAdapter()
        }
        try Task.checkCancellation()
        let request = try adapter.makeRequest(input, apiKey: apiKey)
        do {
            let (data, response) = try await transport.send(request)
            try Task.checkCancellation()
            switch response.statusCode {
            case 200..<300: break
            case 401: throw TranslationServiceError.unauthorized
            case 403: throw TranslationServiceError.forbidden
            case 429: throw TranslationServiceError.rateLimited
            case 500...599: throw TranslationServiceError.unavailable
            default: throw TranslationServiceError.http(response.statusCode)
            }
            guard data.count <= 2_000_000 else { throw TranslationServiceError.invalidResponse }
            let output: String
            do { output = try adapter.translation(from: data) }
            catch let error as TranslationServiceError { throw error }
            catch { throw TranslationServiceError.invalidResponse }
            // Preserve intentional punctuation and quotes; instructions request only translation.
            let cleaned = output.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !cleaned.isEmpty else { throw TranslationServiceError.emptyTranslation }
            return cleaned
        } catch let error as URLError {
            if error.code == .cancelled { throw CancellationError() }
            if error.code == .timedOut { throw TranslationServiceError.timeout }
            throw TranslationServiceError.network
        }
    }
}
