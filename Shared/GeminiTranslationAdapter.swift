import Foundation

struct GeminiTranslationAdapter: TranslationProviderAdapter {
    func makeRequest(_ input: TranslationRequest, apiKey: String) throws -> URLRequest {
        try request(url: "https://generativelanguage.googleapis.com/v1beta/models/\(input.model):generateContent", body: [
            "systemInstruction": ["parts": [["text": instructions(for: input)]]],
            "contents": [["role": "user", "parts": [["text": input.text]]]],
            "generationConfig": ["maxOutputTokens": 4096]
        ], headers: ["x-goog-api-key": apiKey])
    }

    func translation(from data: Data) throws -> String {
        let response = try JSONDecoder().decode(Response.self, from: data)
        guard let candidate = response.candidates?.first else { throw TranslationServiceError.blocked }
        guard candidate.finishReason == "STOP" else {
            throw candidate.finishReason == "MAX_TOKENS" ? TranslationServiceError.incompleteResponse : .blocked
        }
        return candidate.content?.parts.filter { $0.thought != true }.compactMap(\.text).joined() ?? ""
    }

    private struct Response: Decodable {
        let candidates: [Candidate]?
        struct Candidate: Decodable { let finishReason: String?; let content: Content? }
        struct Content: Decodable { let parts: [Part] }
        struct Part: Decodable { let text: String?; let thought: Bool? }
    }
}
