import Foundation

/// Owns request lifetime. A cancelled request cannot deliver into a newer request.
@MainActor
final class TranslationCoordinator {
    private let service: TranslationServing
    private var task: Task<Void, Never>?
    private var generation = UUID()
    private(set) var isTranslating = false

    init(service: TranslationServing = TranslationService()) { self.service = service }

    func start(_ request: TranslationRequest, apiKey: String,
               completion: @escaping (Result<String, Error>) -> Void) {
        cancel()
        let token = generation
        let service = service
        isTranslating = true
        task = Task { [weak self] in
            let result: Result<String, Error>
            do {
                result = .success(try await service.translate(request, apiKey: apiKey))
            } catch {
                result = .failure(error)
            }
            guard !Task.isCancelled, let self, self.generation == token else { return }
            self.isTranslating = false
            self.task = nil
            completion(result)
        }
    }

    func cancel() {
        generation = UUID()
        task?.cancel()
        task = nil
        isTranslating = false
    }

    deinit { task?.cancel() }
}
