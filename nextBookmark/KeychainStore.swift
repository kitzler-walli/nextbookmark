//
//  KeychainStore.swift
//  nextBookmark
//
//  Minimal Keychain-backed key/value storage for credentials. Shared by the
//  main app and the Share Extension via the keychain-access-groups
//  entitlement (both targets list the same single group, so it's also each
//  target's default access group and doesn't need to be specified per-call).
//

import Foundation
import Security

enum KeychainStore {
    private static let service = "de.altepizza.nextBookmark.credentials"

    static func set(_ value: String?, forKey key: String) {
        guard let value = value, let data = value.data(using: .utf8) else {
            delete(forKey: key)
            return
        }

        let query = baseQuery(forKey: key)

        if SecItemCopyMatching(query as CFDictionary, nil) == errSecSuccess {
            SecItemUpdate(query as CFDictionary, [
                kSecValueData as String: data,
                kSecAttrAccessible as String: accessibility
            ] as CFDictionary)
        } else {
            var newItem = query
            newItem[kSecValueData as String] = data
            newItem[kSecAttrAccessible as String] = accessibility
            SecItemAdd(newItem as CFDictionary, nil)
        }
    }

    /// Readable by the Share Extension after the first unlock, but never
    /// restored onto another device from a backup and never synced.
    private static let accessibility = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly

    /// Items written by earlier versions used `kSecAttrAccessibleAfterFirstUnlock`
    /// (could move to a new device via an encrypted backup). Moves them to the
    /// device-only class. Safe to call on every launch.
    static func migrateAccessibility(keys: [String]) {
        for key in keys {
            var query = baseQuery(forKey: key)
            query[kSecReturnAttributes as String] = true
            query[kSecMatchLimit as String] = kSecMatchLimitOne
            var result: AnyObject?
            guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
                  let attributes = result as? [String: Any],
                  (attributes[kSecAttrAccessible as String] as? String) != (accessibility as String)
            else { continue }
            SecItemUpdate(baseQuery(forKey: key) as CFDictionary,
                          [kSecAttrAccessible as String: accessibility] as CFDictionary)
        }
    }

    static func string(forKey key: String) -> String? {
        var query = baseQuery(forKey: key)
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        guard status == errSecSuccess, let data = result as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    static func delete(forKey key: String) {
        SecItemDelete(baseQuery(forKey: key) as CFDictionary)
    }

    private static func baseQuery(forKey key: String) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key
        ]
    }
}
