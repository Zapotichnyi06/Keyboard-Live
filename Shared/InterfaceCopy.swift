import Foundation

enum InterfaceKey: Int, CaseIterable {
    case translateTab, keyboardTab, settingsTab, translateTitle, inputLanguage, swapLanguages
    case inputPlaceholder, resultPlaceholder, connectTitle, connectMessage, configure
    case keyboardTitle, keyboardSubtitle, setupHeading, setupOne, setupTwo, setupThree
    case typingHeading, translationHeading, connectionHeading, providerHeading, apiKey, savedLocally
    case modelHeading, advanced, appearanceHeading, appLanguage, aboutHeading, project, license
    case removeKeyTitle, removeKeyMessage, removeKey, done, resultTitle, setupOpen, sharedSettings
}

extension AppCopy {
    func ui(_ key: InterfaceKey) -> String {
        let values: [String]
        switch language {
        case .english:
            values = ["Translate", "Keyboard", "Settings", "Make yourself understood.", "Write in", "Swap languages",
                      "Write a message to translate…", "Your translation will appear here.", "Connect an AI provider", "Save your API key in Settings to start translating.", "Open settings",
                      "Your chats. Your keyboard.", "Translate where the conversation happens.", "Get started", "Add Keyboard Live in iPhone keyboard settings.", "Allow Full Access for AI translation.", "Switch keyboards with the globe button in a chat.",
                      "Typing", "Translation", "Connection", "AI provider", "API key", "Saved on this device",
                      "Model ID", "Advanced", "Application", "App language", "About", "GitHub project", "License",
                      "Remove saved key?", "Translation with this provider will stop until you save a key again.", "Remove key", "Done", "Translation", "Open iPhone settings", "Language and style also apply to your keyboard."]
        case .french:
            values = ["Traduire", "Clavier", "Réglages", "Faites-vous comprendre.", "Écrire en", "Inverser les langues",
                      "Écrivez un message à traduire…", "Votre traduction apparaîtra ici.", "Connecter un fournisseur d'IA", "Enregistrez votre clé API dans les réglages pour commencer.", "Ouvrir les réglages",
                      "Vos messages. Votre clavier.", "Traduisez au cœur de la conversation.", "Premiers pas", "Ajoutez Keyboard Live dans les réglages de clavier de l'iPhone.", "Autorisez l'accès complet pour la traduction par IA.", "Dans une conversation, changez de clavier avec le bouton globe.",
                      "Saisie", "Traduction", "Connexion", "Fournisseur d'IA", "Clé API", "Enregistrée sur cet appareil",
                      "Identifiant du modèle", "Avancé", "Application", "Langue de l'app", "À propos", "Projet GitHub", "Licence",
                      "Supprimer la clé enregistrée ?", "La traduction avec ce fournisseur sera indisponible jusqu'à l'enregistrement d'une nouvelle clé.", "Supprimer la clé", "Terminé", "Traduction", "Ouvrir les réglages iPhone", "La langue et le ton s'appliquent aussi au clavier."]
        case .russian:
            values = ["Перевод", "Клавиатура", "Настройки", "Говори на одном языке.", "Язык ввода", "Поменять языки местами",
                      "Напиши сообщение для перевода…", "Здесь появится перевод.", "Подключи ИИ-провайдера", "Сохрани API-ключ в настройках, чтобы начать переводить.", "Открыть настройки",
                      "Твои чаты. Твоя клавиатура.", "Переводи там, где идёт разговор.", "Подключение", "Добавь Keyboard Live в настройках клавиатур iPhone.", "Разреши полный доступ для перевода через ИИ.", "Переключись на клавиатуру кнопкой глобуса в чате.",
                      "Набор текста", "Перевод", "Подключение", "ИИ-провайдер", "API-ключ", "Сохранён на этом устройстве",
                      "ID модели", "Дополнительно", "Приложение", "Язык приложения", "О приложении", "Проект на GitHub", "Лицензия",
                      "Удалить сохранённый ключ?", "Перевод через этого провайдера станет недоступен, пока ты не сохранишь ключ снова.", "Удалить ключ", "Готово", "Перевод", "Открыть настройки iPhone", "Язык и манера общения применяются и в клавиатуре."]
        case .ukrainian:
            values = ["Переклад", "Клавіатура", "Налаштування", "Говори однією мовою.", "Мова введення", "Поміняти мови місцями",
                      "Напиши повідомлення для перекладу…", "Тут з'явиться переклад.", "Підключи ШІ-провайдера", "Збережи API-ключ у налаштуваннях, щоб почати перекладати.", "Відкрити налаштування",
                      "Твої чати. Твоя клавіатура.", "Перекладай там, де відбувається розмова.", "Підключення", "Додай Keyboard Live у налаштуваннях клавіатур iPhone.", "Дозволь повний доступ для перекладу через ШІ.", "Перемкни клавіатуру кнопкою глобуса в чаті.",
                      "Введення тексту", "Переклад", "Підключення", "ШІ-провайдер", "API-ключ", "Збережений на цьому пристрої",
                      "ID моделі", "Додатково", "Застосунок", "Мова застосунку", "Про застосунок", "Проєкт на GitHub", "Ліцензія",
                      "Видалити збережений ключ?", "Переклад через цього провайдера буде недоступний, доки ти знову не збережеш ключ.", "Видалити ключ", "Готово", "Переклад", "Відкрити налаштування iPhone", "Мова та манера спілкування застосовуються і в клавіатурі."]
        }
        return values[key.rawValue]
    }
}
