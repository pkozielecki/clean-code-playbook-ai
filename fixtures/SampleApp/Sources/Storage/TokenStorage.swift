import Foundation
import Security

// Planted (tip 18): Keychain types (CFString, OSStatus) leak through the protocol and its
// error, so no caller can use or fake it without knowing it's the Keychain.
public protocol TokenStorage: Sendable {
    func save(_ token: String, account: String, accessibility: CFString) throws
    func load(account: String) throws -> String?
}

public struct KeychainError: Error {
    public let status: OSStatus
}

public final class KeychainTokenStorage: TokenStorage {
    public init() {}

    public func save(_ token: String, account: String, accessibility: CFString) throws {
        let lookup: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: account,
        ]
        SecItemDelete(lookup as CFDictionary)

        var item = lookup
        item[kSecValueData as String] = Data(token.utf8)
        item[kSecAttrAccessible as String] = accessibility
        let status = SecItemAdd(item as CFDictionary, nil)
        guard status == errSecSuccess else { throw KeychainError(status: status) }
    }

    public func load(account: String) throws -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess, let data = result as? Data else {
            throw KeychainError(status: status)
        }
        return String(decoding: data, as: UTF8.self)
    }
}
