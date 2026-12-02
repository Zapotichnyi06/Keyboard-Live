import Foundation
import Combine

@MainActor
final class SettingsViewModel: ObservableObject {
    @Published var interfaceLanguage = AppSettings.interfaceLanguage {
        didSet { guard !isRefreshing else { return }; AppSettings.interfaceLanguage = interfaceLanguage; message = nil }
    }
    @Published var keyboardLanguage = AppSettings.keyboardLanguage {
        didSet {
            guard !isRefreshing else { return }
            AppSettings.saveLanguages(keyboard: keyboardLanguage, target: targetLanguage)
            if targetLanguage == keyboardLanguage { targetLanguage = AppSettings.targetLanguage }
            cancelTest()
        }
    }
    @Published var targetLanguage = AppSettings.targetLanguage {
        didSet { guard !isRefreshing else { return }; AppSettings.saveLanguages(keyboard: keyboardLanguage, target: targetLanguage); cancelTest() }
    }
    @Published var selectedProvider = AppSettings.provider {
        didSet {
            guard !isRefreshing, selectedProvider != oldValue else { return }
            cancelTest()
            AppSettings.provider = selectedProvider
            message = nil
            isError = false
            apiKey = ""
            modelID = AppSettings.model(for: selectedProvider)
            refreshKeyStatus()
        }
    }
    @Published var style = AppSettings.translationStyle {
        didSet { guard !isRefreshing else { return }; AppSettings.translationStyle = style; cancelTest() }
    }
    @Published var preview = AppSettings.previewTranslation {
        didSet { guard !isRefreshing else { return }; AppSettings.previewTranslation = preview }
    }
    @Published var doubleSpace = AppSettings.doubleSpacePeriod {
        didSet { guard !isRefreshing else { return }; AppSettings.doubleSpacePeriod = doubleSpace }
    }
    @Published var autoCapitalization = AppSettings.autoCapitalization {
        didSet { guard !isRefreshing else { return }; AppSettings.autoCapitalization = autoCapitalization }
    }
    @Published var modelID = AppSettings.model(for: AppSettings.provider) {
        didSet { guard !isRefreshing else { return }; AppSettings.setModel(modelID, for: selectedProvider); cancelTest() }
    }
    @Published var apiKey = ""
    @Published private(set) var hasSavedKey = false
    @Published private(set) var message: String?
    @Published private(set) var isError = false
    @Published var sampleText = "" { didSet { cancelTest() } }
    @Published private(set) var sampleTranslation: String?
    @Published private(set) var isTesting = false
    private var isRefreshing = false
    @Published private(set) var testError: String?
    private let credentials: CredentialStore
    private let coordinator: TranslationCoordinator

    var copy: AppCopy { AppCopy(language: interfaceLanguage) }

    init(credentials: CredentialStore = KeychainCredentialStore(), service: TranslationServing = TranslationService()) {
        self.credentials = credentials
        coordinator = TranslationCoordinator(service: service)
    }

    func swapLanguages() {
        let source = keyboardLanguage
        let target = targetLanguage
        isRefreshing = true
        AppSettings.saveLanguages(keyboard: target, target: source)
        keyboardLanguage = target
        targetLanguage = source
        isRefreshing = false
        cancelTest()
    }

    func refresh() {
        cancelTest()
        let previousProvider = selectedProvider
        isRefreshing = true
        defer { isRefreshing = false }
        let preferences = AppSettings.snapshot
        interfaceLanguage = preferences.interfaceLanguage
        keyboardLanguage = preferences.keyboardLanguage
        targetLanguage = preferences.targetLanguage
        selectedProvider = preferences.provider
        if selectedProvider != previousProvider { apiKey = "" }
        style = preferences.style
        modelID = preferences.model
        preview = preferences.preview
        doubleSpace = preferences.doubleSpacePeriod
        autoCapitalization = preferences.autoCapitalization
        do { try SharedKeychain.migrateLegacyCredentials() }
        catch { show(copy.storageMessage(for: error), error: true) }
        refreshKeyStatus()
    }

    func refreshKeyStatus() {
        do { hasSavedKey = !(try credentials.read(for: selectedProvider) ?? "").isEmpty }
        catch { hasSavedKey = false; show(copy.storageMessage(for: error), error: true) }
    }

    func saveKey() {
        let value = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { show(copy.text(.keyEmpty), error: true); return }
        do {
            try credentials.save(value, for: selectedProvider)
            apiKey = ""
            hasSavedKey = true
            cancelTest()
            show(copy.text(.keySaved), error: false)
        } catch { show(copy.storageMessage(for: error), error: true) }
    }

    func deleteKey() {
        do {
            try credentials.delete(for: selectedProvider)
            apiKey = ""
            hasSavedKey = false
            cancelTest()
            show(copy.text(.keyDeleted), error: false)
        } catch { show(copy.storageMessage(for: error), error: true) }
    }

    func testTranslation() {
        cancelTest()
        do {
            guard let key = try credentials.read(for: selectedProvider), !key.isEmpty else {
                testError = copy.missingKeyMessage(for: selectedProvider); return
            }
            let request = TranslationRequest(text: sampleText, provider: selectedProvider,
                                             model: AppSettings.model(for: selectedProvider), source: keyboardLanguage,
                                             target: targetLanguage, style: style)
            try request.validate()
            message = nil
            isTesting = true
            coordinator.start(request, apiKey: key) { [weak self] result in
                guard let self else { return }
                self.isTesting = false
                switch result {
                case .success(let output): self.sampleTranslation = output
                case .failure(let error):
                    let text = (error as? TranslationServiceError)?.localizedDescription(using: self.copy)
                        ?? self.copy.text(.translationFailed)
                    self.testError = text
                }
            }
        } catch {
            testError = (error as? TranslationServiceError)?.localizedDescription(using: copy)
                ?? copy.storageMessage(for: error)
        }
    }

    func cancelTest() {
        coordinator.cancel()
        isTesting = false
        sampleTranslation = nil
        testError = nil
    }

    private func show(_ text: String, error: Bool) { message = text; isError = error }
}
