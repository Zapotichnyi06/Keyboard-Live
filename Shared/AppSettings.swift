import Foundation

enum SupportedLanguage: String, CaseIterable, Identifiable {
    case english
    case french
    case russian
    case ukrainian

    var id: String { rawValue }

    var nativeName: String {
        switch self {
        case .english: return "English"
        case .french: return "Français"
        case .russian: return "Русский"
        case .ukrainian: return "Українська"
        }
    }

    var shortName: String {
        switch self {
        case .english: return "EN"
        case .french: return "FR"
        case .russian: return "RU"
        case .ukrainian: return "UK"
        }
    }

    var promptName: String {
        switch self {
        case .english: return "English"
        case .french: return "French"
        case .russian: return "Russian"
        case .ukrainian: return "Ukrainian"
        }
    }
}

enum AIProvider: String, CaseIterable, Identifiable {
    case groq
    case openAI
    case gemini
    case claude

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .groq: return "Groq"
        case .openAI: return "OpenAI"
        case .gemini: return "Gemini"
        case .claude: return "Claude"
        }
    }

    var keyPlaceholder: String {
        switch self {
        case .groq: return "gsk_..."
        case .openAI: return "sk-..."
        case .gemini: return "AIza..."
        case .claude: return "sk-ant-..."
        }
    }
}

enum AppSettings {
    private enum Key {
        static let interfaceLanguage = "interfaceLanguage"
        static let keyboardLanguage = "keyboardLanguage"
        static let targetLanguage = "targetLanguage"
        static let provider = "provider"
    }

    private static var defaults: UserDefaults {
        UserDefaults(suiteName: AppConfiguration.appGroupIdentifier) ?? .standard
    }

    static var interfaceLanguage: SupportedLanguage {
        get { language(forKey: Key.interfaceLanguage, fallback: .russian) }
        set { defaults.set(newValue.rawValue, forKey: Key.interfaceLanguage) }
    }

    static var keyboardLanguage: SupportedLanguage {
        get { language(forKey: Key.keyboardLanguage, fallback: .russian) }
        set { defaults.set(newValue.rawValue, forKey: Key.keyboardLanguage) }
    }

    static var targetLanguage: SupportedLanguage {
        get {
            let stored = language(forKey: Key.targetLanguage, fallback: .french)
            return stored == keyboardLanguage ? fallbackTarget(for: keyboardLanguage) : stored
        }
        set {
            let value = newValue == keyboardLanguage ? fallbackTarget(for: keyboardLanguage) : newValue
            defaults.set(value.rawValue, forKey: Key.targetLanguage)
        }
    }

    static var provider: AIProvider {
        get {
            guard let value = defaults.string(forKey: Key.provider),
                  let provider = AIProvider(rawValue: value) else {
                return .groq
            }
            return provider
        }
        set { defaults.set(newValue.rawValue, forKey: Key.provider) }
    }

    static func saveLanguages(keyboard: SupportedLanguage, target: SupportedLanguage) {
        keyboardLanguage = keyboard
        targetLanguage = target
    }

    static func fallbackTarget(for source: SupportedLanguage) -> SupportedLanguage {
        source == .french ? .russian : .french
    }

    private static func language(forKey key: String, fallback: SupportedLanguage) -> SupportedLanguage {
        guard let value = defaults.string(forKey: key),
              let language = SupportedLanguage(rawValue: value) else {
            return fallback
        }
        return language
    }
}

enum CopyKey {
    case heroTitle
    case heroSubtitle
    case settingsTitle
    case settingsSubtitle
    case interfaceLanguage
    case keyboardLanguage
    case translateTo
    case provider
    case keySubtitle
    case ready
    case notConfigured
    case replaceKey
    case enterKey
    case saveKey
    case updateKey
    case deleteKey
    case secureKeyNote
    case keySaved
    case keyDeleted
    case keyEmpty
    case sharedKeychainUnavailable
    case keychainOperationFailed
    case setupTitle
    case setupSubtitle
    case setupStepOne
    case setupStepTwo
    case setupStepThree
    case openSettings
    case accessNote
    case usefulToKnow
    case limitation
    case translateAccessibility
    case shiftAccessibility
    case deleteAccessibility
    case spaceKey
    case returnKey
    case fullAccessRequired
    case noText
    case saveProviderKey
    case textChanged
    case invalidResponse
    case emptyTranslation
    case translationFailed
}

struct AppCopy {
    let language: SupportedLanguage

    func text(_ key: CopyKey) -> String {
        switch (language, key) {
        case (.english, .heroTitle): return "Translate directly\nin your chats"
        case (.english, .heroSubtitle): return "Type a message and tap the translation button on the keyboard."
        case (.english, .settingsTitle): return "Translation settings"
        case (.english, .settingsSubtitle): return "Applies to the keyboard instantly"
        case (.english, .interfaceLanguage): return "App language"
        case (.english, .keyboardLanguage): return "Keyboard language"
        case (.english, .translateTo): return "Translate to"
        case (.english, .provider): return "AI provider"
        case (.english, .keySubtitle): return "Used for instant translation"
        case (.english, .ready): return "Ready"
        case (.english, .notConfigured): return "Not configured"
        case (.english, .replaceKey): return "Enter a new key to replace it"
        case (.english, .enterKey): return "Enter API key"
        case (.english, .saveKey): return "Save key"
        case (.english, .updateKey): return "Update key"
        case (.english, .deleteKey): return "Delete saved key"
        case (.english, .secureKeyNote): return "The key is securely stored in iPhone Keychain and shared only with this keyboard."
        case (.english, .keySaved): return "Key saved successfully."
        case (.english, .keyDeleted): return "Key deleted."
        case (.english, .keyEmpty): return "Enter an API key."
        case (.english, .sharedKeychainUnavailable): return "Could not access the shared Keychain."
        case (.english, .keychainOperationFailed): return "Could not update the API key."
        case (.english, .setupTitle): return "Enable the keyboard"
        case (.english, .setupSubtitle): return "Only needed once"
        case (.english, .setupStepOne): return "Open iPhone keyboard settings."
        case (.english, .setupStepTwo): return "Add the “Keyboard - Live” keyboard."
        case (.english, .setupStepThree): return "Turn on “Allow Full Access” for it."
        case (.english, .openSettings): return "Open settings"
        case (.english, .accessNote): return "Full Access is needed to contact AI and copy the original text."
        case (.english, .usefulToKnow): return "Good to know"
        case (.english, .limitation): return "The keyboard replaces text before the cursor. For very long messages, iOS may expose only part of the text."
        case (.english, .translateAccessibility): return "Translate"
        case (.english, .shiftAccessibility): return "Shift"
        case (.english, .deleteAccessibility): return "Delete"
        case (.english, .spaceKey): return "space"
        case (.english, .returnKey): return "return"
        case (.english, .fullAccessRequired): return "Enable Full Access in Settings"
        case (.english, .noText): return "No text before the cursor"
        case (.english, .saveProviderKey): return "Save your %@ API key in the app"
        case (.english, .textChanged): return "Text changed - translation cancelled"
        case (.english, .invalidResponse): return "Invalid server response."
        case (.english, .emptyTranslation): return "No translation received."
        case (.english, .translationFailed): return "Translation failed."

        case (.french, .heroTitle): return "Traduisez directement\ndans vos messages"
        case (.french, .heroSubtitle): return "Saisissez un message puis touchez le bouton de traduction du clavier."
        case (.french, .settingsTitle): return "Réglages de traduction"
        case (.french, .settingsSubtitle): return "Appliqués immédiatement au clavier"
        case (.french, .interfaceLanguage): return "Langue de l'app"
        case (.french, .keyboardLanguage): return "Langue du clavier"
        case (.french, .translateTo): return "Traduire vers"
        case (.french, .provider): return "Fournisseur d'IA"
        case (.french, .keySubtitle): return "Utilisée pour la traduction instantanée"
        case (.french, .ready): return "Prêt"
        case (.french, .notConfigured): return "Non configuré"
        case (.french, .replaceKey): return "Saisissez une nouvelle clé pour la remplacer"
        case (.french, .enterKey): return "Saisissez la clé API"
        case (.french, .saveKey): return "Enregistrer la clé"
        case (.french, .updateKey): return "Mettre à jour la clé"
        case (.french, .deleteKey): return "Supprimer la clé enregistrée"
        case (.french, .secureKeyNote): return "La clé est conservée de manière sécurisée dans le trousseau iPhone et partagée uniquement avec ce clavier."
        case (.french, .keySaved): return "Clé enregistrée."
        case (.french, .keyDeleted): return "Clé supprimée."
        case (.french, .keyEmpty): return "Saisissez une clé API."
        case (.french, .sharedKeychainUnavailable): return "Impossible d'accéder au trousseau partagé."
        case (.french, .keychainOperationFailed): return "Impossible de mettre à jour la clé."
        case (.french, .setupTitle): return "Activer le clavier"
        case (.french, .setupSubtitle): return "Une seule configuration"
        case (.french, .setupStepOne): return "Ouvrez les réglages de clavier de l'iPhone."
        case (.french, .setupStepTwo): return "Ajoutez le clavier « Keyboard - Live »."
        case (.french, .setupStepThree): return "Activez « Autoriser l'accès complet »."
        case (.french, .openSettings): return "Ouvrir les réglages"
        case (.french, .accessNote): return "L'accès complet est nécessaire pour contacter l'IA et copier le texte original."
        case (.french, .usefulToKnow): return "Bon à savoir"
        case (.french, .limitation): return "Le clavier remplace le texte avant le curseur. Pour un très long message, iOS peut ne fournir qu'une partie du texte."
        case (.french, .translateAccessibility): return "Traduire"
        case (.french, .shiftAccessibility): return "Majuscule"
        case (.french, .deleteAccessibility): return "Supprimer"
        case (.french, .spaceKey): return "espace"
        case (.french, .returnKey): return "retour"
        case (.french, .fullAccessRequired): return "Activez l'accès complet dans les réglages"
        case (.french, .noText): return "Aucun texte avant le curseur"
        case (.french, .saveProviderKey): return "Enregistrez votre clé API %@ dans l'app"
        case (.french, .textChanged): return "Texte modifié - traduction annulée"
        case (.french, .invalidResponse): return "Réponse du serveur incorrecte."
        case (.french, .emptyTranslation): return "Aucune traduction reçue."
        case (.french, .translationFailed): return "Échec de la traduction."

        case (.russian, .heroTitle): return "Переводите прямо\nв переписке"
        case (.russian, .heroSubtitle): return "Наберите сообщение и нажмите кнопку перевода на клавиатуре."
        case (.russian, .settingsTitle): return "Настройки перевода"
        case (.russian, .settingsSubtitle): return "Сразу применяются в клавиатуре"
        case (.russian, .interfaceLanguage): return "Язык приложения"
        case (.russian, .keyboardLanguage): return "Язык клавиатуры"
        case (.russian, .translateTo): return "Переводить на"
        case (.russian, .provider): return "Провайдер ИИ"
        case (.russian, .keySubtitle): return "Нужен для мгновенного перевода"
        case (.russian, .ready): return "Готово"
        case (.russian, .notConfigured): return "Не подключено"
        case (.russian, .replaceKey): return "Введите новый ключ для замены"
        case (.russian, .enterKey): return "Введите API-ключ"
        case (.russian, .saveKey): return "Сохранить ключ"
        case (.russian, .updateKey): return "Обновить ключ"
        case (.russian, .deleteKey): return "Удалить сохраненный ключ"
        case (.russian, .secureKeyNote): return "Ключ безопасно хранится в связке ключей iPhone и доступен только приложению и клавиатуре."
        case (.russian, .keySaved): return "Ключ успешно сохранен."
        case (.russian, .keyDeleted): return "Ключ удален."
        case (.russian, .keyEmpty): return "Введите API-ключ."
        case (.russian, .sharedKeychainUnavailable): return "Не удалось получить доступ к общей связке ключей."
        case (.russian, .keychainOperationFailed): return "Не удалось обновить API-ключ."
        case (.russian, .setupTitle): return "Подключение клавиатуры"
        case (.russian, .setupSubtitle): return "Настраивается один раз"
        case (.russian, .setupStepOne): return "Откройте настройки клавиатур iPhone."
        case (.russian, .setupStepTwo): return "Добавьте клавиатуру «Keyboard - Live»."
        case (.russian, .setupStepThree): return "Включите для нее «Полный доступ»."
        case (.russian, .openSettings): return "Открыть настройки"
        case (.russian, .accessNote): return "Полный доступ необходим для обращения к ИИ и копирования исходного текста."
        case (.russian, .usefulToKnow): return "Полезно знать"
        case (.russian, .limitation): return "Клавиатура заменяет текст перед курсором. Для очень длинных сообщений iOS может передать только часть введенного текста."
        case (.russian, .translateAccessibility): return "Перевести"
        case (.russian, .shiftAccessibility): return "Регистр"
        case (.russian, .deleteAccessibility): return "Удалить"
        case (.russian, .spaceKey): return "пробел"
        case (.russian, .returnKey): return "ввод"
        case (.russian, .fullAccessRequired): return "Включите Полный доступ в настройках"
        case (.russian, .noText): return "Нет текста перед курсором"
        case (.russian, .saveProviderKey): return "Сохраните API-ключ %@ в приложении"
        case (.russian, .textChanged): return "Текст изменен - перевод отменен"
        case (.russian, .invalidResponse): return "Некорректный ответ сервера."
        case (.russian, .emptyTranslation): return "Перевод не получен."
        case (.russian, .translationFailed): return "Ошибка перевода."

        case (.ukrainian, .heroTitle): return "Перекладайте прямо\nу листуванні"
        case (.ukrainian, .heroSubtitle): return "Введіть повідомлення і натисніть кнопку перекладу на клавіатурі."
        case (.ukrainian, .settingsTitle): return "Налаштування перекладу"
        case (.ukrainian, .settingsSubtitle): return "Одразу застосовуються у клавіатурі"
        case (.ukrainian, .interfaceLanguage): return "Мова застосунку"
        case (.ukrainian, .keyboardLanguage): return "Мова клавіатури"
        case (.ukrainian, .translateTo): return "Перекладати на"
        case (.ukrainian, .provider): return "Провайдер ШІ"
        case (.ukrainian, .keySubtitle): return "Потрібен для миттєвого перекладу"
        case (.ukrainian, .ready): return "Готово"
        case (.ukrainian, .notConfigured): return "Не налаштовано"
        case (.ukrainian, .replaceKey): return "Введіть новий ключ для заміни"
        case (.ukrainian, .enterKey): return "Введіть API-ключ"
        case (.ukrainian, .saveKey): return "Зберегти ключ"
        case (.ukrainian, .updateKey): return "Оновити ключ"
        case (.ukrainian, .deleteKey): return "Видалити збережений ключ"
        case (.ukrainian, .secureKeyNote): return "Ключ безпечно зберігається у Keychain iPhone і доступний лише застосунку та клавіатурі."
        case (.ukrainian, .keySaved): return "Ключ успішно збережено."
        case (.ukrainian, .keyDeleted): return "Ключ видалено."
        case (.ukrainian, .keyEmpty): return "Введіть API-ключ."
        case (.ukrainian, .sharedKeychainUnavailable): return "Не вдалося отримати доступ до спільного Keychain."
        case (.ukrainian, .keychainOperationFailed): return "Не вдалося оновити API-ключ."
        case (.ukrainian, .setupTitle): return "Підключення клавіатури"
        case (.ukrainian, .setupSubtitle): return "Налаштовується один раз"
        case (.ukrainian, .setupStepOne): return "Відкрийте налаштування клавіатур iPhone."
        case (.ukrainian, .setupStepTwo): return "Додайте клавіатуру «Keyboard - Live»."
        case (.ukrainian, .setupStepThree): return "Увімкніть для неї «Повний доступ»."
        case (.ukrainian, .openSettings): return "Відкрити налаштування"
        case (.ukrainian, .accessNote): return "Повний доступ потрібен для звернення до ШІ та копіювання початкового тексту."
        case (.ukrainian, .usefulToKnow): return "Корисно знати"
        case (.ukrainian, .limitation): return "Клавіатура замінює текст перед курсором. Для дуже довгих повідомлень iOS може передати лише частину введеного тексту."
        case (.ukrainian, .translateAccessibility): return "Перекласти"
        case (.ukrainian, .shiftAccessibility): return "Регістр"
        case (.ukrainian, .deleteAccessibility): return "Видалити"
        case (.ukrainian, .spaceKey): return "пробіл"
        case (.ukrainian, .returnKey): return "ввід"
        case (.ukrainian, .fullAccessRequired): return "Увімкніть Повний доступ у налаштуваннях"
        case (.ukrainian, .noText): return "Немає тексту перед курсором"
        case (.ukrainian, .saveProviderKey): return "Збережіть API-ключ %@ у застосунку"
        case (.ukrainian, .textChanged): return "Текст змінено - переклад скасовано"
        case (.ukrainian, .invalidResponse): return "Некоректна відповідь сервера."
        case (.ukrainian, .emptyTranslation): return "Переклад не отримано."
        case (.ukrainian, .translationFailed): return "Помилка перекладу."
        }
    }

    func missingKeyMessage(for provider: AIProvider) -> String {
        String(format: text(.saveProviderKey), provider.displayName)
    }

    func storageMessage(for error: Error) -> String {
        guard let keychainError = error as? SharedKeychainError else {
            return error.localizedDescription
        }

        switch keychainError {
        case .missingAccessGroup:
            return text(.sharedKeychainUnavailable)
        case .status:
            return text(.keychainOperationFailed)
        }
    }
}
