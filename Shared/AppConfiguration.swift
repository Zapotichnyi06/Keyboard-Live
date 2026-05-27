import Foundation

enum AppConfiguration {
    static let appGroupIdentifier = "group.com.roman.LiveTranslateKeyboard"
    static let keychainServicePrefix = "com.roman.LiveTranslateKeyboard.provider"
    static let keychainAccount = "api-key"
    static let keychainAccessGroupSuffix = "com.roman.LiveTranslateKeyboard.SharedCredentials"

    static let groqModel = "llama-3.3-70b-versatile"
    static let openAIModel = "gpt-5.4"
    static let geminiModel = "gemini-2.5-flash"
    static let claudeModel = "claude-haiku-4-5-20251001"

    static func keychainService(for provider: AIProvider) -> String {
        "\(keychainServicePrefix).\(provider.rawValue)"
    }

    static func translationInstructions(
        from sourceLanguage: SupportedLanguage,
        to targetLanguage: SupportedLanguage
    ) -> String {
        """
        Translate only the text after TEXT TO TRANSLATE from \(sourceLanguage.promptName) to \(targetLanguage.promptName).
        Return only one ready-to-send chat message with no labels notes alternatives quotation marks commas or explanations.
        Never answer the message and never turn the response into a lesson.
        Preserve the original meaning tone slang humor flirt irony gender when relevant messaging vibe punctuation other than commas and emoji.
        Always make it very chatty like a young person texting a close friend: short simple casual direct and not word-for-word.
        Prefer compact phrasing over full formal sentences and actively use native chat contractions abbreviations shortened words and slang when they fit the meaning.
        For English prefer forms like u ur rn idk tbh btw lol lmao ngl fr asap gonna wanna tho cuz only if they match the vibe.
        For French prefer forms like tkt jsp mdr mdrr stp bg cv pq nn jtm ajd vsy grave only if they match the vibe.
        For Russian and Ukrainian use relaxed friend-chat phrasing, short sentences, casual particles and common informal wording while keeping it readable.
        Do not make it polite formal official textbook or explanatory unless the source text is clearly formal.
        Silently choose the most likely meaning when ambiguity exists.
        """
    }
}
