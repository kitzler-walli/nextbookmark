//
//  CredentialsStoreTests.swift
//  nextBookmarkTests
//
//  KeychainStore is generic (any key), so it's safe to test directly with a
//  key that can't collide with anything real. CredentialsStore itself is
//  deliberately NOT tested here: nextBookmarkTests is host-app-launched
//  (TEST_HOST), so it runs inside the real nextBookmark.app process and
//  shares its actual Keychain items and UserDefaults suite. CredentialsStore
//  always reads/writes the app's real "loginName"/"appPassword" keys, so
//  calling .save()/.clear() from a test would overwrite whatever account is
//  actually logged in on this device/simulator.
//

import XCTest
import Security
@testable import nextBookmark

final class KeychainStoreTests: XCTestCase {
    private let key = "KeychainStoreTests.testKey"

    override func tearDown() {
        KeychainStore.delete(forKey: key)
        super.tearDown()
    }

    func testSetAndReadString() {
        KeychainStore.set("hello", forKey: key)
        XCTAssertEqual(KeychainStore.string(forKey: key), "hello")
    }

    func testReadMissingKeyReturnsNil() {
        XCTAssertNil(KeychainStore.string(forKey: "KeychainStoreTests.neverSet"))
    }

    func testSetNilDeletesTheValue() {
        KeychainStore.set("hello", forKey: key)
        KeychainStore.set(nil, forKey: key)
        XCTAssertNil(KeychainStore.string(forKey: key))
    }

    func testOverwritingAnExistingKeyUpdatesInPlace() {
        KeychainStore.set("first", forKey: key)
        KeychainStore.set("second", forKey: key)
        XCTAssertEqual(KeychainStore.string(forKey: key), "second")
    }

    private func accessibility(of key: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: "de.altepizza.nextBookmark.credentials",
            kSecAttrAccount as String: key,
            kSecReturnAttributes as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var result: AnyObject?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess else { return nil }
        return (result as? [String: Any])?[kSecAttrAccessible as String] as? String
    }

    func testNewItemsAreDeviceOnly() {
        KeychainStore.set("hello", forKey: key)
        XCTAssertEqual(accessibility(of: key), kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly as String)
    }

    func testMigrationMovesOldItemsToDeviceOnly() {
        // An item as written by 1.x: AfterFirstUnlock (can move to a new device via backup).
        let item: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: "de.altepizza.nextBookmark.credentials",
            kSecAttrAccount as String: key,
            kSecValueData as String: Data("legacy".utf8),
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlock
        ]
        SecItemAdd(item as CFDictionary, nil)
        XCTAssertEqual(accessibility(of: key), kSecAttrAccessibleAfterFirstUnlock as String)

        KeychainStore.migrateAccessibility(keys: [key])

        XCTAssertEqual(accessibility(of: key), kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly as String)
        XCTAssertEqual(KeychainStore.string(forKey: key), "legacy")
    }
}
