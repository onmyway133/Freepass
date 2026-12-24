//
//  ProviderView.swift
//  FreepassAutoFill
//
//  Copyright © 2026 Khoa Pham.
//

import SFSafeSymbols
import SwiftUI

struct ProviderView: View {
    let model: ProviderModel

    var body: some View {
        VStack(spacing: 24) {
            Spacer(minLength: 0)
            content
            if let errorMessage = model.errorMessage {
                Label(errorMessage, systemSymbol: .exclamationmarkTriangleFill)
                    .font(.callout)
                    .foregroundStyle(.red)
            }
            Spacer(minLength: 0)
            actions
        }
        .padding(24)
        .frame(maxWidth: 480)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .task(id: model.isVisible) { model.start() }
    }

    @ViewBuilder
    private var content: some View {
        switch model.task {
        case .register(let request, _):
            hero(
                "Save to Freepass",
                "Unlock Freepass to keep the passkey for \(request.userName) on \(request.relyingParty)."
            )
        case .signIn(let relyingParty, _, _):
            if let choices = model.choices, choices.isEmpty {
                hero("No passkey here", "Freepass doesn't have a passkey for \(relyingParty).")
            } else if let choices = model.choices, choices.count > 1 {
                hero("Choose an account", "Sign in to \(relyingParty) with a passkey.")
                ScrollView {
                    VStack(spacing: 8) {
                        ForEach(choices) { passkey in
                            PasskeyChoice(passkey: passkey) { model.choose(passkey) }
                        }
                    }
                }
                .scrollBounceBehavior(.basedOnSize)
            } else {
                hero("Sign in to \(relyingParty)", "Unlock Freepass to use your passkey.")
            }
        case .unsupported:
            hero("Passkeys only", "Freepass fills passkeys here. To use a password, copy it from the app.")
        case nil:
            EmptyView()
        }
    }

    private func hero(_ title: String, _ detail: String) -> some View {
        VStack(spacing: 14) {
            Image(systemSymbol: .personBadgeKeyFill)
                .font(.system(size: 34, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 76, height: 76)
                .background(.blue, in: .rect(cornerRadius: 20, style: .continuous))
                .accessibilityHidden(true)
            VStack(spacing: 6) {
                Text(title)
                    .font(.title2.bold())
                Text(detail)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .multilineTextAlignment(.center)
        }
    }

    private var actions: some View {
        GlassEffectContainer(spacing: 12) {
            HStack(spacing: 12) {
                Button(role: .cancel) {
                    model.cancel()
                } label: {
                    Text(primary == nil ? "Close" : "Cancel").frame(maxWidth: .infinity)
                }
                .buttonStyle(.glass)
                .keyboardShortcut(.cancelAction)
                if let primary {
                    Button(action: primary.action) {
                        Group {
                            if model.isBusy {
                                ProgressView().controlSize(.small)
                            } else {
                                Text(primary.title)
                            }
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.glassProminent)
                    .keyboardShortcut(.defaultAction)
                    .disabled(model.isBusy)
                }
            }
        }
        .buttonBorderShape(.capsule)
        .controlSize(.large)
    }

    private var primary: (title: String, action: () -> Void)? {
        switch model.task {
        case .register: ("Save Passkey", model.register)
        case .signIn where model.choices == nil: ("Unlock", model.unlock)
        case .signIn, .unsupported, nil: nil
        }
    }
}
