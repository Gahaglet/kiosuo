//
//  KeychainStore.swift
//  Kiosuo
//
//  Secrets never go into UserDefaults or the repository. The OpenAI key
//  and the school diary session tokens live in the Keychain.
//

import Foundation
import Security

enum KeychainStore {
    private static let service = "com.gahaglet.kiosuo"
    private static let openAIAccount = "openai-api-key"

    static let schoolAccessAccount = "school-access-token"
    static let schoolRefreshAccount = "school-refresh-token"

    // MARK: - OpenAI key

    static func save(_ value: String) {
        save(value, account: openAIAccount)
    }

    static func read() -> String? {
        read(account: openAIAccount)
    }

    static func delete() {
        delete(account: openAIAccount)
    }

    static var hasKey: Bool {
        !(read() ?? "").isEmpty
    }

    // MARK: - Generic items

    static func save(_ value: String, account: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        SecItemDelete(query as CFDictionary)

        guard !value.isEmpty else { return }

        var add = query
        add[kSecValueData as String] = Data(value.utf8)
        add[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
        SecItemAdd(add as CFDictionary, nil)
    }

    static func read(account: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        guard status == errSecSuccess,
              let data = item as? Data,
              let string = String(data: data, encoding: .utf8) else {
            return nil
        }
        return string
    }

    static func delete(account: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        SecItemDelete(query as CFDictionary)
    }
}
