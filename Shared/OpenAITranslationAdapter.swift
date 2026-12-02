import Foundation

struct OpenAITranslationAdapter: TranslationProviderAdapter {
    func makeRequest(_ input: TranslationRequest, apiKey: String) throws -> URLRequest {
        try request(url: "https://api.openai.com/v1/responses", body: [
            "model": input.model, "instructions": instructions(for: input),
            "input": input.text, "max_output_tokens": 4096, "store": false
        ], headers: ["Authorization": "Bearer \(apiKey)"])
    }

    func translation(from data: Data) throws -> String {
        let response = try JSONDecoder().decode(Response.self, from: data)
        guard response.status == "completed" else { throw TranslationServiceError.incompleteResponse }
        let messages = response.output.filter { $0.type == "message" && $0.role == "assistant" }
        guard messages.allSatisfy({ $0.status == "completed" }) else {
            throw TranslationServiceError.incompleteResponse
        }
        let content = messages.flatMap { $0.content ?? [] }
        guard !content.contains(where: { $0.type == "refusal" }) else { throw TranslationServiceError.blocked }
        return content.filter { $0.type == "output_text" }.compactMap(\.text).joined()
    }

    private struct Response: Decodable {
        let status: String
        let output: [Output]
        struct Output: Decodable {
            let type: String
            let role: String?
            let status: String?
            let content: [Content]?
        }
        struct Content: Decodable { let type: String; let text: String? }
    }
}
