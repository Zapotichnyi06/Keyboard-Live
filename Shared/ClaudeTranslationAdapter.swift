import Foundation

struct ClaudeTranslationAdapter: TranslationProviderAdapter {
    func makeRequest(_ input: TranslationRequest, apiKey: String) throws -> URLRequest {
        try request(url: "https://api.anthropic.com/v1/messages", body: [
            "model": input.model, "system": instructions(for: input),
            "max_tokens": 2048, "messages": [["role": "user", "content": input.text]]
        ], headers: ["x-api-key": apiKey, "anthropic-version": "2023-06-01"])
    }

    func translation(from data: Data) throws -> String {
        let response = try JSONDecoder().decode(Response.self, from: data)
        guard response.stop_reason == "end_turn" else {
            throw response.stop_reason == "max_tokens" ? TranslationServiceError.incompleteResponse : .blocked
        }
        return response.content.filter { $0.type == "text" }.compactMap(\.text).joined()
    }

    private struct Response: Decodable {
        let stop_reason: String?
        let content: [Content]
        struct Content: Decodable { let type: String; let text: String? }
    }
}
