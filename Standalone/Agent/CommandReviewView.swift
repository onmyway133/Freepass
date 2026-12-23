//
//  CommandReviewView.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import AppKit
import SFSafeSymbols
import SwiftUI

struct CommandReviewView: View {
    let approval: AgentApproval
    let onDecision: (Bool) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 12) {
                IconBadge(symbol: .terminalFill, color: .orange, size: 40)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Review this command")
                        .font(.headline)
                    Text("\(approval.client) wants to run it with \(approval.items.joined(separator: ", ")).")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
            }
            ScrollView {
                Text(AgentApproval.visible(approval.command ?? "", keepsNewlines: true))
                    .font(.callout.monospaced())
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(12)
            }
            .background(.quaternary.opacity(0.5), in: .rect(cornerRadius: 12))
            VStack(alignment: .leading, spacing: 6) {
                if let purpose = approval.purpose {
                    Label("Reason given: \(purpose)", systemSymbol: .textBubble)
                }
                if approval.request.masksOutput != true {
                    Label("Secrets in its output won't be hidden.", systemSymbol: .eye)
                }
                Label("The command can use the secrets in any way, including sending them somewhere.", systemSymbol: .exclamationmarkTriangle)
            }
            .font(.callout)
            .foregroundStyle(.secondary)
            HStack {
                Spacer()
                Button("Don't Allow") { onDecision(false) }
                    .buttonStyle(.glass)
                    .keyboardShortcut(.cancelAction)
                Button("Continue") { onDecision(true) }
                    .buttonStyle(.glassProminent)
            }
            .buttonBorderShape(.capsule)
            .controlSize(.large)
        }
        .padding(20)
        .frame(width: 540, height: 440)
    }
}

final class CommandReviewPanel: NSObject, NSWindowDelegate {
    private var continuation: CheckedContinuation<Bool, Never>?
    private var panel: NSPanel?

    static func review(_ approval: AgentApproval, timeout: Duration) async -> Bool {
        let controller = CommandReviewPanel()
        let expiry = Task {
            try await Task.sleep(for: timeout)
            controller.finish(false)
        }
        defer { expiry.cancel() }
        return await controller.show(approval)
    }

    private func show(_ approval: AgentApproval) async -> Bool {
        await withCheckedContinuation { continuation in
            self.continuation = continuation
            let panel = NSPanel(
                contentRect: NSRect(x: 0, y: 0, width: 540, height: 440),
                styleMask: [.titled, .closable, .fullSizeContentView],
                backing: .buffered,
                defer: false
            )
            panel.title = "Freepass"
            panel.titleVisibility = .hidden
            panel.titlebarAppearsTransparent = true
            panel.isReleasedWhenClosed = false
            panel.hidesOnDeactivate = false
            panel.level = .floating
            panel.sharingType = Settings.shared.hidesFromScreenCapture ? .none : .readOnly
            panel.contentView = NSHostingView(rootView: CommandReviewView(approval: approval) { [weak self] in self?.finish($0) })
            panel.delegate = self
            panel.center()
            self.panel = panel
            NSApp.activate()
            panel.makeKeyAndOrderFront(nil)
        }
    }

    private func finish(_ isAllowed: Bool) {
        guard let continuation else { return }
        self.continuation = nil
        panel?.delegate = nil
        panel?.close()
        panel = nil
        continuation.resume(returning: isAllowed)
    }

    func windowWillClose(_ notification: Notification) {
        finish(false)
    }
}
