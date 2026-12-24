//
//  ProviderModel.swift
//  FreepassAutoFill
//
//  Copyright © 2026 Khoa Pham.
//

import AuthenticationServices
import LocalAuthentication
import Observation

@Observable
final class ProviderModel {
    enum Request {
        case register(PasskeyVault.Registration, clientDataHash: Data)
        case signIn(relyingParty: String, clientDataHash: Data, allowed: [Data])
        case unsupported
    }

    enum Outcome {
        case registered(ASPasskeyRegistrationCredential)
        case signedIn(ASPasskeyAssertionCredential)
        case failure(ASExtensionError.Code)
    }

    var task: Request?
    var isVisible = false
    private(set) var choices: [Passkey]?
    private(set) var isBusy = false
    private(set) var errorMessage: String?

    @ObservationIgnored private let finish: (Outcome) -> Void
    @ObservationIgnored private let vault = PasskeyVault()

    init(finish: @escaping (Outcome) -> Void) {
        self.finish = finish
    }

    func cancel() {
        finish(.failure(.userCanceled))
    }

    func start() {
        guard isVisible else { return }
        register()
        unlock()
    }

    func register() {
        guard case .register(let request, let clientDataHash) = task else { return }
        perform(reason: "save a passkey for \(request.relyingParty)") { [self] in
            do {
                let passkey = try await vault.register(request)
                finish(.registered(ASPasskeyRegistrationCredential(
                    relyingParty: passkey.relyingParty, clientDataHash: clientDataHash,
                    credentialID: passkey.credentialID,
                    attestationObject: try passkey.attestationObject(isBackedUp: await vault.isBackedUp)
                )))
            } catch PasskeyVault.Failure.alreadyRegistered {
                finish(.failure(.matchedExcludedCredential))
            }
        }
    }

    func unlock() {
        guard case .signIn(let relyingParty, _, let allowed) = task, choices == nil else { return }
        perform(reason: "sign in to \(relyingParty)") { [self] in
            let found = try await vault.passkeys(for: relyingParty, allowed: allowed)
            choices = found
            if found.count == 1 { try await signIn(with: found[0]) }
        }
    }

    func choose(_ passkey: Passkey) {
        guard !isBusy else { return }
        isBusy = true
        errorMessage = nil
        Task {
            defer { isBusy = false }
            do {
                try await signIn(with: passkey)
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    private func signIn(with passkey: Passkey) async throws {
        guard case .signIn(_, let clientDataHash, _) = task else { return }
        let result = try passkey.assertion(clientDataHash: clientDataHash, isBackedUp: await vault.isBackedUp)
        finish(.signedIn(ASPasskeyAssertionCredential(
            userHandle: passkey.userHandle, relyingParty: passkey.relyingParty,
            signature: result.signature, clientDataHash: clientDataHash,
            authenticatorData: result.authenticatorData, credentialID: passkey.credentialID
        )))
    }

    private func perform(reason: String, _ work: @escaping () async throws -> Void) {
        guard !isBusy else { return }
        isBusy = true
        errorMessage = nil
        Task {
            defer { isBusy = false }
            do {
                try await Self.authenticate(reason: reason)
                try await work()
            } catch let error as LAError where [.userCancel, .systemCancel, .appCancel, .notInteractive].contains(error.code) {
                errorMessage = nil
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    nonisolated private static func authenticate(reason: String) async throws {
        for _ in 0..<10 {
            do {
                try await LAContext().evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason)
                return
            } catch let error as LAError where error.code == .notInteractive {
                try await Task.sleep(for: .milliseconds(300))
            }
        }
        throw LAError(.notInteractive)
    }
}
