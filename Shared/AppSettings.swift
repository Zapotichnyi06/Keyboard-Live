import Foundation

/// Compatibility facade used by the app and keyboard. Storage is independently testable.
enum AppSettings {
    private static var store: SettingsStore {
        SettingsStore(defaults: UserDefaults(suiteName: AppConfiguration.appGroupIdentifier) ?? .standard)
    }
    static var interfaceLanguage: SupportedLanguage {
        get { store.interfaceLanguage }
        set { store.interfaceLanguage = newValue }
    }
    static var keyboardLanguage: SupportedLanguage {
        get { store.languages.source }
        set { store.saveLanguages(keyboard: newValue, target: store.languages.target) }
    }
    static var targetLanguage: SupportedLanguage {
        get { store.languages.target }
        set { store.saveLanguages(keyboard: store.languages.source, target: newValue) }
    }
    static var translationStyle: TranslationStyle {
        get { store.style }
        set { store.style = newValue }
    }
    static var provider: AIProvider {
        get { store.provider }
        set { store.provider = newValue }
    }
    static func saveLanguages(keyboard: SupportedLanguage, target: SupportedLanguage) {
        store.saveLanguages(keyboard: keyboard, target: target)
    }
    static func fallbackTarget(for source: SupportedLanguage) -> SupportedLanguage {
        source == .french ? .russian : .french
    }
    static func model(for provider: AIProvider) -> String { store.model(for: provider) }
    static func setModel(_ model: String, for provider: AIProvider) { store.setModel(model, for: provider) }
    static var previewTranslation: Bool {
        get { store.bool("previewTranslation", default: true) }
        set { store.set(newValue, for: "previewTranslation") }
    }
    static var doubleSpacePeriod: Bool {
        get { store.bool("doubleSpacePeriod", default: true) }
        set { store.set(newValue, for: "doubleSpacePeriod") }
    }
    static var autoCapitalization: Bool {
        get { store.bool("autoCapitalization", default: true) }
        set { store.set(newValue, for: "autoCapitalization") }
    }
    static var snapshot: TranslationPreferences { store.snapshot }
}
