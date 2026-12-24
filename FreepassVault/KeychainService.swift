//
//  KeychainService.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import Foundation
import Security

actor KeychainService {
    enum Record: String, Sendable {
        case item = "com.onmyway133.Freepass.item"
        case folder = "com.onmyway133.Freepass.folder"
        case vault = "com.onmyway133.Freepass.vault"
        case tag = "com.onmyway133.Freepass.tag"
        case history = "com.onmyway133.Freepass.history"
        case passkey = "com.onmyway133.Freepass.passkey"
        case preference = "com.onmyway133.Freepass.preference"

        var label: String {
            switch self {
            case .item: "Freepass item"
            case .folder: "Freepass folder"
            case .vault: "Freepass vault"
            case .tag: "Freepass tag"
            case .history: "Freepass item history"
            case .passkey: "Freepass passkey"
            case .preference: "Freepass preference"
            }
        }
    }

    enum Failure: LocalizedError {
        case status(OSStatus)

        var errorDescription: String? {
            switch self {
            case .status(let status):
                let message = SecCopyErrorMessageString(status, nil) as String? ?? "Unknown error"
                return "Keychain error \(status): \(message)"
            }
        }
    }

    static let shared = KeychainService()

    private(set) var syncsWithICloud = true
    private(set) var usesDataProtectionKeychain = true

    func setSyncsWithICloud(_ value: Bool) {
        syncsWithICloud = value
    }

    func rememberSyncChoice() throws {
        guard usesDataProtectionKeychain, storedSyncChoice() != syncsWithICloud else { return }
        var query = baseQuery(.preference)
        query[kSecAttrAccount] = "sync"
        query[kSecAttrSynchronizable] = false
        SecItemDelete(query as CFDictionary)
        query[kSecValueData] = Data([syncsWithICloud ? 1 : 0])
        query[kSecAttrAccessible] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        query[kSecAttrLabel] = Record.preference.label
        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else { throw Failure.status(status) }
    }

    func restoreSyncChoice() {
        syncsWithICloud = storedSyncChoice() ?? true
    }

    private func storedSyncChoice() -> Bool? {
        var query = baseQuery(.preference)
        query[kSecAttrAccount] = "sync"
        query[kSecAttrSynchronizable] = false
        query[kSecReturnData] = true
        var result: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let value = (result as? Data)?.first else { return nil }
        return value == 1
    }

    func loadAll(_ record: Record) throws -> [Data] {
        var accounts: [String] = []
        var records: [Data] = []
        let status = run {
            var query = self.baseQuery(record)
            query[kSecAttrSynchronizable] = kSecAttrSynchronizableAny
            query[kSecMatchLimit] = kSecMatchLimitAll
            query[self.usesDataProtectionKeychain ? kSecReturnData : kSecReturnAttributes] = true
            var result: CFTypeRef?
            let status = SecItemCopyMatching(query as CFDictionary, &result)
            records = (result as? [Data]) ?? []
            accounts = (result as? [[CFString: Any]])?.compactMap { $0[kSecAttrAccount] as? String } ?? []
            return status
        }
        switch status {
        case errSecSuccess:
            return try records + accounts.compactMap { try load(account: $0, record: record) }
        case errSecItemNotFound:
            return []
        default:
            throw Failure.status(status)
        }
    }

    func load(id: UUID, record: Record) throws -> Data? {
        try load(account: id.uuidString, record: record)
    }

    func update(id: UUID, record: Record, _ change: @Sendable (Data?) throws -> Data) throws {
        try save(change(load(id: id, record: record)), id: id, record: record)
    }

    private func load(account: String, record: Record) throws -> Data? {
        var data: Data?
        let status = run {
            var query = self.baseQuery(record)
            query[kSecAttrAccount] = account
            query[kSecAttrSynchronizable] = kSecAttrSynchronizableAny
            query[kSecReturnData] = true
            var result: CFTypeRef?
            let status = SecItemCopyMatching(query as CFDictionary, &result)
            data = result as? Data
            return status
        }
        switch status {
        case errSecSuccess: return data
        case errSecItemNotFound: return nil
        default: throw Failure.status(status)
        }
    }

    func save(_ data: Data, id: UUID, record: Record) throws {
        let status = run {
            var match = self.baseQuery(record)
            match[kSecAttrAccount] = id.uuidString
            match[kSecAttrSynchronizable] = kSecAttrSynchronizableAny
            let update: [CFString: Any] = [
                kSecValueData: data,
                kSecAttrSynchronizable: self.syncsWithICloud,
            ]
            return SecItemUpdate(match as CFDictionary, update as CFDictionary)
        }
        switch status {
        case errSecSuccess:
            return
        case errSecItemNotFound:
            let addStatus = run {
                var add = self.baseQuery(record)
                add[kSecAttrAccount] = id.uuidString
                add[kSecValueData] = data
                add[kSecAttrSynchronizable] = self.syncsWithICloud
                add[kSecAttrAccessible] = kSecAttrAccessibleWhenUnlocked
                add[kSecAttrLabel] = record.label
                return SecItemAdd(add as CFDictionary, nil)
            }
            guard addStatus == errSecSuccess else { throw Failure.status(addStatus) }
        default:
            throw Failure.status(status)
        }
    }

    func delete(id: UUID, record: Record) throws {
        let status = run {
            var query = self.baseQuery(record)
            query[kSecAttrAccount] = id.uuidString
            query[kSecAttrSynchronizable] = kSecAttrSynchronizableAny
            return SecItemDelete(query as CFDictionary)
        }
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw Failure.status(status)
        }
    }

    private func baseQuery(_ record: Record) -> [CFString: Any] {
        var query: [CFString: Any] = [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: record.rawValue,
        ]
        if usesDataProtectionKeychain {
            query[kSecUseDataProtectionKeychain] = true
        }
        return query
    }

    private func run(_ call: () -> OSStatus) -> OSStatus {
        let status = call()
        guard status == errSecMissingEntitlement, usesDataProtectionKeychain else { return status }
        usesDataProtectionKeychain = false
        syncsWithICloud = false
        return call()
    }
}
