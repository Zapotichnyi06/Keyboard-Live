import Foundation

struct GroqTranslationAdapter: TranslationProviderAdapter {
    func makeRequest(_ input: TranslationRequest, apiKey: String) throws -> URLRequest {
        try request(url: "https://api.groq.com/openai/v1/chat/completions", body: [
            "model": input.model,
            "messages": [["role": "system", "content": instructions(for: input)],
                         ["role": "user", "content": input.text]],
            "temperature": 0.25, "max_completion_tokens": 2048
        ], headers: ["Authorization": "Bearer \(apiKey)"])
    }

    func translation(from data: Data) throws -> String {
        let response = try JSONDecoder().decode(Response.self, from: data)
        guard let choice = response.choices.first else { throw TranslationServiceError.emptyTranslation }
        guard choice.finish_reason == "stop" else {
            throw choice.finish_reason == "length" ? TranslationServiceError.incompleteResponse : .blocked
        }
        guard choice.message.refusal == nil else { throw TranslationServiceError.blocked }
        return choice.message.content ?? ""
    }

    private struct Response: Decodable {
        let choices: [Choice]
        struct Choice: Decodable {
            let finish_reason: String?
            let message: Message
        }
        struct Message: Decodable { let content: String?; let refusal: String? }
    }
}
