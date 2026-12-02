import Foundation

enum FeatureKey: Int, CaseIterable {
    case model, modelNote, style, preview, typing, doubleSpace, autoCapitalization
    case cancel, insert, undo, original, translation, inputTooLong, sameLanguage, invalidModel
    case incompleteResponse, blocked, unauthorized, forbidden, rateLimited, unavailable, network, timeout
    case tryTranslation, testText, testNote, translate, privacy, accessNote, limitation
}

extension AppCopy {
    func feature(_ key: FeatureKey) -> String {
        let values: [String]
        switch language {
        case .english:
            values = ["AI model", "Use a model ID available to your provider account. Leave empty for the default.",
                      "Communication style", "Preview before replacing", "Typing", "Double space for a period", "Automatic capitals",
                      "Cancel", "Insert", "Restore original", "Original", "Translation", "Select a shorter message (maximum 4,000 characters).",
                      "Choose different source and target languages.", "Check the model ID.", "The response is incomplete. Your original text was kept.",
                      "The provider did not return a translation.", "The API key is invalid or expired.", "This account cannot access the model.",
                      "Request limit reached. Try again later.", "The provider is unavailable. Try again later.", "Check your internet connection.",
                      "The request timed out. Try again.", "Try translation", "Enter sample text", "Sends this sample to the selected provider using your API key. Charges may apply.",
                      "Translate", "Text is sent only when you tap Translate, directly to your chosen provider. No translation history or clipboard copies are stored.",
                      "Full Access is required to contact your selected AI provider. Typing works without it.",
                      "Translates a selection or the visible paragraph before the cursor. iOS may provide only part of long text. Restore original is available only while the translated text and cursor remain unchanged."]
        case .french:
            values = ["Modèle d'IA", "Utilisez un identifiant de modèle accessible à votre compte. Laissez vide pour le modèle par défaut.",
                      "Ton des messages", "Aperçu avant remplacement", "Saisie", "Double espace pour un point", "Majuscules automatiques",
                      "Annuler", "Insérer", "Rétablir l'original", "Original", "Traduction", "Sélectionnez un texte plus court (4 000 caractères maximum).",
                      "Choisissez deux langues différentes.", "Vérifiez l'identifiant du modèle.", "Réponse incomplète. Le texte original est conservé.",
                      "Le fournisseur n'a pas renvoyé de traduction.", "La clé API est incorrecte ou a expiré.", "Ce compte n'a pas accès au modèle.",
                      "Limite de requêtes atteinte. Réessayez plus tard.", "Fournisseur indisponible. Réessayez plus tard.", "Vérifiez votre connexion Internet.",
                      "Le délai a expiré. Réessayez.", "Essayer la traduction", "Saisissez un exemple", "Envoie cet exemple au fournisseur choisi avec votre clé API. Des frais peuvent s'appliquer.",
                      "Traduire", "Le texte est envoyé uniquement quand vous touchez Traduire, directement au fournisseur choisi. Aucun historique ni copie dans le presse-papiers.",
                      "L'accès complet permet de contacter le fournisseur d'IA. La saisie fonctionne sans cet accès.",
                      "Traduit la sélection ou le paragraphe visible avant le curseur. iOS peut ne fournir qu'une partie d'un long texte. Le rétablissement fonctionne tant que le texte traduit et le curseur restent inchangés."]
        case .russian:
            values = ["Модель ИИ", "Укажи ID модели, доступной в твоём аккаунте провайдера. Пустое поле — модель по умолчанию.",
                      "Манера общения", "Предпросмотр перед заменой", "Набор текста", "Точка двойным пробелом", "Автоматический регистр",
                      "Отмена", "Вставить", "Вернуть оригинал", "Оригинал", "Перевод", "Выдели более короткий текст (до 4000 символов).",
                      "Выбери разные языки исходного текста и перевода.", "Проверь ID модели.", "Ответ не завершён. Исходный текст сохранён.",
                      "Провайдер не вернул перевод.", "API-ключ неверный или просрочен.", "У аккаунта нет доступа к модели.",
                      "Достигнут лимит запросов. Попробуй позже.", "Провайдер недоступен. Попробуй позже.", "Проверь подключение к интернету.",
                      "Время ожидания истекло. Попробуй ещё раз.", "Проверить перевод", "Введи пример текста", "Пример отправится выбранному провайдеру с твоим API-ключом. Возможна плата за запрос.",
                      "Перевести", "Текст отправляется только по нажатию кнопки перевода и напрямую выбранному провайдеру. История переводов и копии в буфере обмена не сохраняются.",
                      "Полный доступ нужен для обращения к выбранному ИИ. Набор текста работает и без него.",
                      "Переводится выделение или видимый абзац перед курсором. iOS может предоставить только часть длинного текста. Вернуть оригинал можно, пока переведённый текст и курсор не изменились."]
        case .ukrainian:
            values = ["Модель ШІ", "Вкажи ID моделі, доступної твоєму обліковому запису. Порожнє поле — модель за замовчуванням.",
                      "Манера спілкування", "Перегляд перед заміною", "Введення тексту", "Крапка подвійним пробілом", "Автоматичний регістр",
                      "Скасувати", "Вставити", "Повернути оригінал", "Оригінал", "Переклад", "Виділи коротший текст (до 4000 символів).",
                      "Обери різні мови оригіналу та перекладу.", "Перевір ID моделі.", "Відповідь не завершена. Оригінал збережено.",
                      "Провайдер не повернув переклад.", "API-ключ неправильний або прострочений.", "Обліковий запис не має доступу до моделі.",
                      "Досягнуто ліміту запитів. Спробуй пізніше.", "Провайдер недоступний. Спробуй пізніше.", "Перевір підключення до інтернету.",
                      "Час очікування минув. Спробуй ще раз.", "Перевірити переклад", "Введи приклад тексту", "Приклад буде надіслано обраному провайдеру з твоїм API-ключем. Можлива плата за запит.",
                      "Перекласти", "Текст надсилається лише після натискання кнопки перекладу, напряму обраному провайдеру. Історія перекладів і копії в буфері обміну не зберігаються.",
                      "Повний доступ потрібен для звернення до обраного ШІ. Введення тексту працює й без нього.",
                      "Перекладається виділений текст або видимий абзац перед курсором. iOS може надати лише частину довгого тексту. Оригінал можна повернути, доки перекладений текст і курсор не змінилися."]
        }
        return values[key.rawValue]
    }
}
