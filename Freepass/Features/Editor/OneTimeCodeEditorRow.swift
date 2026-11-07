//
//  OneTimeCodeEditorRow.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import SFSafeSymbols
import SwiftUI
import UniformTypeIdentifiers

struct OneTimeCodeEditorRow: View {
    let label: String
    @Binding var value: String
    @State private var isRevealed = false
    @State private var isDropTargeted = false
    @State private var message: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            LabeledContent(label) {
                HStack(spacing: 6) {
                    Group {
                        if isRevealed {
                            TextField(label, text: $value, prompt: Text("Secret or otpauth:// link"))
                                .font(.body.monospaced())
                        } else {
                            SecureField(label, text: $value, prompt: Text("Secret or otpauth:// link"))
                        }
                    }
                    .labelsHidden()
                    .autocorrectionDisabled()

                    Button {
                        isRevealed.toggle()
                    } label: {
                        Image(systemSymbol: isRevealed ? .eyeSlash : .eye)
                    }
                    .buttonStyle(.borderless)
                    .help(isRevealed ? "Hide" : "Reveal")
                    .accessibilityLabel(isRevealed ? "Hide \(label)" : "Reveal \(label)")

                    Button {
                        pasteFromClipboard()
                    } label: {
                        Image(systemSymbol: .qrcodeViewfinder)
                    }
                    .buttonStyle(.borderless)
                    .help("Paste a QR code image or setup link from the clipboard")
                    .accessibilityLabel("Paste setup code")
                }
            }
            status
        }
        .padding(4)
        .background(
            isDropTargeted ? AnyShapeStyle(Color.accentColor.opacity(0.12)) : AnyShapeStyle(.clear),
            in: .rect(cornerRadius: 8)
        )
        .onDrop(of: [.image, .fileURL], isTargeted: $isDropTargeted) { providers in
            loadDroppedImage(providers)
            return true
        }
    }

    @ViewBuilder
    private var status: some View {
        if let message {
            Text(message)
                .font(.caption)
                .foregroundStyle(.red)
        } else if value.isEmpty {
            Text("Paste the setup key, or copy the site's QR code and click \(Image(systemSymbol: .qrcodeViewfinder)). You can also drop a QR image here.")
                .font(.caption)
                .foregroundStyle(.secondary)
        } else if let otp = OneTimePassword(value) {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                HStack(spacing: 8) {
                    Image(systemSymbol: .checkmarkCircleFill)
                        .foregroundStyle(.green)
                    Text(summary(of: otp))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text(OneTimePassword.formatted(otp.code(at: context.date)))
                        .font(.body.monospacedDigit().weight(.medium))
                    CountdownRing(remaining: otp.secondsRemaining(at: context.date), period: otp.period, size: 20)
                }
                .font(.caption)
            }
        } else {
            Label("This isn't a valid setup key or otpauth:// link.", systemSymbol: .exclamationmarkTriangleFill)
                .font(.caption)
                .foregroundStyle(.orange)
        }
    }

    private func summary(of otp: OneTimePassword) -> String {
        let name = [otp.issuer, otp.account].compactMap { $0?.isEmpty == false ? $0 : nil }.joined(separator: " · ")
        return name.isEmpty ? "Ready. Enter this code on the site to confirm." : name
    }

    private func pasteFromClipboard() {
        if let link = QRCodeReader.oneTimePasswordFromPasteboard() {
            value = link
            message = nil
        } else {
            message = "No QR code or setup link on the clipboard."
        }
    }

    private func loadDroppedImage(_ providers: [NSItemProvider]) {
        guard let provider = providers.first else { return }
        if provider.canLoadObject(ofClass: NSImage.self) {
            _ = provider.loadObject(ofClass: NSImage.self) { object, _ in
                let link = (object as? NSImage).flatMap(QRCodeReader.oneTimePasswordLink(in:))
                Task { @MainActor in apply(link) }
            }
        } else {
            _ = provider.loadObject(ofClass: URL.self) { url, _ in
                let link = url.flatMap { NSImage(contentsOf: $0) }.flatMap(QRCodeReader.oneTimePasswordLink(in:))
                Task { @MainActor in apply(link) }
            }
        }
    }

    private func apply(_ link: String?) {
        if let link {
            value = link
            message = nil
        } else {
            message = "No two-factor QR code found in that image."
        }
    }
}
