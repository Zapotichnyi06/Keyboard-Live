import Foundation
import Security

protocol CredentialStore {
    func read(for provider: AIProvider) throws -> String?
    func save(_ value: String, for provider: AIProvider) throws
    func delete(for provider: AIProvider) throws
}

struct KeychainCredentialStore: CredentialStore {
    func read(for provider: AIProvider) throws -> String? { try SharedKeychain.readAPIKey(for: provider) }
    func save(_ value: String, for provider: AIProvider) throws { try SharedKeychain.saveAPIKey(value, for: provider) }
    func delete(for provider: AIProvider) throws { try SharedKeychain.deleteAPIKey(for: provider) }
}

protocol KeychainWriting {
    func update(_ query: [CFString: Any], attributes: [CFString: Any]) -> OSStatus
    func add(_ query: [CFString: Any]) -> OSStatus
}

struct SystemKeychainWriter: KeychainWriting {
    func update(_ query: [CFString: Any], attributes: [CFString: Any]) -> OSStatus {
        SecItemUpdate(query as CFDictionary, attributes as CFDictionary)
    }
    func add(_ query: [CFString: Any]) -> OSStatus { SecItemAdd(query as CFDictionary, nil) }
}

enum KeychainWrite {
    static func save(_ data: Data, query: [CFString: Any], writer: KeychainWriting = SystemKeychainWriter()) throws {
        let attributes: [CFString: Any] = [kSecValueData: data]
        let updated = writer.update(query, attributes: attributes)
        if updated == errSecSuccess { return }
        guard updated == errSecItemNotFound else { throw SharedKeychainError.status(updated) }
        var item = query
        item[kSecValueData] = data
        item[kSecAttrAccessible] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        let added = writer.add(item)
        // Another process may have added this provider's key between update and add.
        if added == errSecDuplicateItem {
            let retried = writer.update(query, attributes: attributes)
            guard retried == errSecSuccess else { throw SharedKeychainError.status(retried) }
        } else if added != errSecSuccess {
            throw SharedKeychainError.status(added)
        }
    }
}
