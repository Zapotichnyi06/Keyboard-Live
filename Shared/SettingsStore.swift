import Foundation

struct TranslationPreferences: Equatable {
    var interfaceLanguage: SupportedLanguage
    var keyboardLanguage: SupportedLanguage
    var targetLanguage: SupportedLanguage
    var style: TranslationStyle
    var provider: AIProvider
    var model: String
    var preview: Bool
    var doubleSpacePeriod: Bool
    var autoCapitalization: Bool
}

/// Shared App Group preferences. Existing keys retain their original meaning.
final class SettingsStore {
    private let defaults: UserDefaults
    init(defaults: UserDefaults) { self.defaults = defaults }

    var interfaceLanguage: SupportedLanguage {
        get { defaults.string(forKey: "interfaceLanguage").flatMap(SupportedLanguage.init(rawValue:)) ?? .russian }
        set { defaults.set(newValue.rawValue, forKey: "interfaceLanguage") }
    }
    var style: TranslationStyle {
        get { defaults.string(forKey: "translationStyle").flatMap(TranslationStyle.init(rawValue:)) ?? .casual }
        set { defaults.set(newValue.rawValue, forKey: "translationStyle") }
    }
    var provider: AIProvider {
        get { defaults.string(forKey: "provider").flatMap(AIProvider.init(rawValue:)) ?? .groq }
        set { defaults.set(newValue.rawValue, forKey: "provider") }
    }
    var languages: (source: SupportedLanguage, target: SupportedLanguage) {
        // Read old keys until a pair has been saved by the new app. No legacy values are deleted.
        let pair = defaults.dictionary(forKey: "languagePair") as? [String: String]
        let source = (pair?["source"] ?? defaults.string(forKey: "keyboardLanguage"))
            .flatMap(SupportedLanguage.init(rawValue:)) ?? .russian
        let target = (pair?["target"] ?? defaults.string(forKey: "targetLanguage"))
            .flatMap(SupportedLanguage.init(rawValue:)) ?? .french
        return (source, target == source ? AppSettings.fallbackTarget(for: source) : target)
    }
    func saveLanguages(keyboard: SupportedLanguage, target: SupportedLanguage) {
        let target = target == keyboard ? AppSettings.fallbackTarget(for: keyboard) : target
        defaults.set(["source": keyboard.rawValue, "target": target.rawValue], forKey: "languagePair")
    }
    var snapshot: TranslationPreferences {
        let pair = languages
        let provider = self.provider
        return TranslationPreferences(interfaceLanguage: interfaceLanguage, keyboardLanguage: pair.source,
                                      targetLanguage: pair.target, style: style, provider: provider,
                                      model: model(for: provider), preview: bool("previewTranslation", default: true),
                                      doubleSpacePeriod: bool("doubleSpacePeriod", default: true),
                                      autoCapitalization: bool("autoCapitalization", default: true))
    }

    func model(for provider: AIProvider) -> String {
        let saved = defaults.string(forKey: "model.\(provider.rawValue)")?.trimmingCharacters(in: .whitespacesAndNewlines)
        return saved.flatMap { $0.isEmpty ? nil : $0 } ?? provider.defaultModel
    }

    func setModel(_ model: String, for provider: AIProvider) {
        defaults.set(model.trimmingCharacters(in: .whitespacesAndNewlines), forKey: "model.\(provider.rawValue)")
    }

    func bool(_ key: String, default fallback: Bool) -> Bool {
        defaults.object(forKey: key) == nil ? fallback : defaults.bool(forKey: key)
    }

    func set(_ value: Bool, for key: String) { defaults.set(value, forKey: key) }
}
