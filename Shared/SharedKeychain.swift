import Foundation
import Security

enum SharedKeychainError: LocalizedError {
    case missingAccessGroup
    case status(OSStatus)

    var errorDescription: String? {
        switch self {
        case .missingAccessGroup:
            return "Не удалось получить доступ к общей связке ключей."
        case .status(let status):
            return "Ошибка хранения ключа: \(status)."
        }
    }
}

enum SharedKeychain {
    static func saveAPIKey(_ apiKey: String, for provider: AIProvider) throws {
        try deleteAPIKey(for: provider)

        var query = try providerQuery(provider)
        query[kSecValueData] = Data(apiKey.utf8)
        query[kSecAttrAccessible] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly

        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else {
            throw SharedKeychainError.status(status)
        }
    }

    static func readAPIKey(for provider: AIProvider) throws -> String? {
        var query = try providerQuery(provider)
        return try readValue(using: &query)
    }

    static func deleteAPIKey(for provider: AIProvider) throws {
        try delete(using: providerQuery(provider))
    }

    static func migrateLegacyCredentials() throws {
        if try readAPIKey(for: .groq) == nil {
            var oldGroqQuery = try credentialQuery(
                service: "com.roman.LiveTranslateKeyboard.groq",
                account: "groq-api-key"
            )
            if let legacyKey = try readValue(using: &oldGroqQuery) {
                try saveAPIKey(legacyKey, for: .groq)
            }
        }

        if try readAPIKey(for: .openAI) == nil {
            var oldOpenAIQuery = try credentialQuery(
                service: "com.roman.LiveTranslateKeyboard.openai",
                account: "api-key"
            )
            if let legacyKey = try readValue(using: &oldOpenAIQuery) {
                try saveAPIKey(legacyKey, for: .openAI)
            }
        }

        try delete(using: credentialQuery(
            service: "com.roman.LiveTranslateKeyboard.groq",
            account: "groq-api-key"
        ))
        try delete(using: credentialQuery(
            service: "com.roman.LiveTranslateKeyboard.openai",
            account: "api-key"
        ))
    }

    private static func readValue(using query: inout [CFString: Any]) throws -> String? {
        query[kSecReturnData] = true
        query[kSecMatchLimit] = kSecMatchLimitOne

        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecItemNotFound {
            return nil
        }
        guard status == errSecSuccess, let data = result as? Data else {
            throw SharedKeychainError.status(status)
        }
        return String(data: data, encoding: .utf8)
    }

    private static func delete(using query: [CFString: Any]) throws {
        let status = SecItemDelete(query as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw SharedKeychainError.status(status)
        }
    }

    private static func providerQuery(_ provider: AIProvider) throws -> [CFString: Any] {
        try credentialQuery(
            service: AppConfiguration.keychainService(for: provider),
            account: AppConfiguration.keychainAccount
        )
    }

    private static func credentialQuery(service: String, account: String) throws -> [CFString: Any] {
        guard let prefix = Bundle.main.object(forInfoDictionaryKey: "AppIdentifierPrefix") as? String,
              !prefix.isEmpty,
              !prefix.contains("$") else {
            throw SharedKeychainError.missingAccessGroup
        }

        return [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: service,
            kSecAttrAccount: account,
            kSecAttrAccessGroup: prefix + AppConfiguration.keychainAccessGroupSuffix
        ]
    }
}
