//
//  PasskeyVault.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import AuthenticationServices
import Foundation

nonisolated struct PasskeyVault: Sendable {
    struct Registration: Sendable {
        let relyingParty: String
        let userName: String
        let userHandle: Data
        let excluded: [Data]
    }

    enum Failure: Error {
        case alreadyRegistered
    }

    private let keychain: KeychainService

    init(keychain: KeychainService = .shared) {
        self.keychain = keychain
    }

    func passkeys(for relyingParty: String, allowed: [Data]) async throws -> [Passkey] {
        let items = Set(try await items().map(\.id))
        return try await passkeys()
            .filter { $0.relyingParty == relyingParty && items.contains($0.itemID) }
            .filter { allowed.isEmpty || allowed.contains($0.credentialID) }
            .sorted { $0.userName.localizedStandardCompare($1.userName) == .orderedAscending }
    }

    func register(_ request: Registration) async throws -> Passkey {
        await keychain.restoreSyncChoice()
        let items = try await items()
        let known = Set(items.map(\.id))
        let stored = try await passkeys()
        guard !stored.contains(where: { request.excluded.contains($0.credentialID) && known.contains($0.itemID) }) else {
            throw Failure.alreadyRegistered
        }

        let match = Self.login(for: request.relyingParty, userName: request.userName, in: items)
        let item = match ?? Self.newLogin(request)
        let passkey = Passkey(
            relyingParty: request.relyingParty, userName: request.userName,
            userHandle: request.userHandle, itemID: item.id
        )
        try await keychain.save(VaultCoding.encoder.encode(passkey), id: passkey.id, record: .passkey)
        do {
            if match == nil {
                try await keychain.save(VaultCoding.encoder.encode(item), id: item.id, record: .item)
            }
        } catch {
            try? await keychain.delete(id: passkey.id, record: .passkey)
            throw error
        }

        let replaced = stored.filter {
            $0.relyingParty == request.relyingParty && $0.userHandle == request.userHandle
        }
        for old in replaced { try? await keychain.delete(id: old.id, record: .passkey) }
        let replacedIDs = Set(replaced.map(\.id))
        Self.suggest(stored.filter { known.contains($0.itemID) && !replacedIDs.contains($0.id) } + [passkey])
        return passkey
    }

    var isBackedUp: Bool {
        get async {
            await keychain.restoreSyncChoice()
            return await keychain.syncsWithICloud
        }
    }

    static func login(for relyingParty: String, userName: String, in items: [VaultItem]) -> VaultItem? {
        items.first { item in
            guard item.kind == .login, let host = item.websiteURL?.host()?.lowercased() else { return false }
            return (host == relyingParty || host.hasSuffix(".\(relyingParty)"))
                && item[.username].caseInsensitiveCompare(userName) == .orderedSame
        }
    }

    static func suggest(_ passkeys: [Passkey]) {
        Task {
            let store = ASCredentialIdentityStore.shared
            guard await store.state().isEnabled else { return }
            let identities = passkeys.map {
                ASPasskeyCredentialIdentity(
                    relyingPartyIdentifier: $0.relyingParty, userName: $0.userName,
                    credentialID: $0.credentialID, userHandle: $0.userHandle, recordIdentifier: $0.id.uuidString
                )
            }
            try? await store.replaceCredentialIdentities(identities)
        }
    }

    private static func newLogin(_ request: Registration) -> VaultItem {
        var item = VaultItem(kind: .login, title: request.relyingParty)
        item[.username] = request.userName
        item[.website] = request.relyingParty
        return item
    }

    private func items() async throws -> [VaultItem] {
        VaultCoding.decodeAll(VaultItem.self, from: try await keychain.loadAll(.item)).records
    }

    private func passkeys() async throws -> [Passkey] {
        VaultCoding.decodeAll(Passkey.self, from: try await keychain.loadAll(.passkey)).records
    }
}
