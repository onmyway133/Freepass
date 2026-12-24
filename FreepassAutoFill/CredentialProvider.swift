//
//  CredentialProvider.swift
//  FreepassAutoFill
//
//  Copyright © 2026 Khoa Pham.
//

import AuthenticationServices
import SwiftUI

final class CredentialProvider: ASCredentialProviderViewController {
    private lazy var model = ProviderModel(finish: { [weak self] in self?.finish($0) })

    #if os(macOS)
    override func loadView() {
        view = NSHostingView(rootView: ProviderView(model: model).frame(width: 440, height: 380))
        preferredContentSize = CGSize(width: 440, height: 380)
    }
    #else
    override func viewDidLoad() {
        super.viewDidLoad()
        let host = UIHostingController(rootView: ProviderView(model: model))
        addChild(host)
        host.view.frame = view.bounds
        host.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(host.view)
        host.didMove(toParent: self)
    }
    #endif

    #if os(macOS)
    override func viewDidAppear() {
        super.viewDidAppear()
        model.isVisible = true
    }
    #else
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        model.isVisible = true
    }
    #endif

    override func prepareInterface(forPasskeyRegistration registrationRequest: any ASCredentialRequest) {
        guard let request = registrationRequest as? ASPasskeyCredentialRequest,
              let identity = request.credentialIdentity as? ASPasskeyCredentialIdentity,
              request.supportedAlgorithms.contains(.ES256) else {
            return finish(.failure(.failed))
        }
        model.task = .register(
            .init(
                relyingParty: identity.relyingPartyIdentifier, userName: identity.userName,
                userHandle: identity.userHandle,
                excluded: request.excludedCredentials?.map(\.credentialID) ?? []
            ),
            clientDataHash: request.clientDataHash
        )
    }

    override func prepareCredentialList(
        for serviceIdentifiers: [ASCredentialServiceIdentifier],
        requestParameters: ASPasskeyCredentialRequestParameters
    ) {
        model.task = .signIn(
            relyingParty: requestParameters.relyingPartyIdentifier,
            clientDataHash: requestParameters.clientDataHash,
            allowed: requestParameters.allowedCredentials
        )
    }

    override func prepareCredentialList(for serviceIdentifiers: [ASCredentialServiceIdentifier]) {
        model.task = .unsupported
    }

    override func provideCredentialWithoutUserInteraction(for credentialRequest: any ASCredentialRequest) {
        finish(.failure(.userInteractionRequired))
    }

    override func prepareInterfaceToProvideCredential(for credentialRequest: any ASCredentialRequest) {
        guard let request = credentialRequest as? ASPasskeyCredentialRequest,
              let identity = request.credentialIdentity as? ASPasskeyCredentialIdentity else {
            return finish(.failure(.credentialIdentityNotFound))
        }
        model.task = .signIn(
            relyingParty: identity.relyingPartyIdentifier,
            clientDataHash: request.clientDataHash,
            allowed: [identity.credentialID]
        )
    }

    private func finish(_ outcome: ProviderModel.Outcome) {
        switch outcome {
        case .registered(let credential):
            extensionContext.completeRegistrationRequest(using: credential)
        case .signedIn(let credential):
            extensionContext.completeAssertionRequest(using: credential)
        case .failure(let code):
            extensionContext.cancelRequest(withError: ASExtensionError(code))
        }
    }
}
