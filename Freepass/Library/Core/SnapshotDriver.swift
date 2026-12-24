//
//  SnapshotDriver.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

#if DEBUG
import AppKit
import SwiftUI

enum SnapshotDriver {
    static var directory: URL? {
        UserDefaults.standard.string(forKey: "FreepassSnapshotDir").map { URL(filePath: $0) }
    }

    static func run(vm: MainViewModel) {
        if UserDefaults.standard.string(forKey: "FreepassScenes") != nil {
            runScenes(vm: vm)
            return
        }
        guard let directory else { return }
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let mode = UserDefaults.standard.string(forKey: "FreepassAppearance") ?? "light"
        NSApp.appearance = NSAppearance(named: mode == "dark" ? .darkAqua : .aqua)
        let store = VaultStore.shared

        let steps: [(String, () -> Void)] = [
            ("all", { vm.sidebar = .all; vm.selectedItemID = nil }),
            ("all-vaults", { vm.vaultID = nil }),
            ("work-vault", { vm.vaultID = store.vaults.first { $0.name == "Work" }?.id }),
            ("personal", { vm.vaultID = Vault.defaultID }),
            ("note", {
                vm.selectedItemID = store.items.first { $0.kind == .note }?.id
            }),
            ("login", { vm.selectedItemID = store.items.first { $0.kind == .login }?.id }),
            ("passkey", {
                vm.vaultID = nil
                vm.selectedItemID = store.items.first { !store.passkeys(for: $0).isEmpty }?.id
            }),
            ("api", {
                vm.vaultID = nil
                vm.sidebar = .kind(.apiCredential)
                vm.selectedItemID = store.items.first { $0.kind == .apiCredential }?.id
            }),
            ("api-narrow", {
                NSApp.windows.max(by: { $0.frame.width < $1.frame.width })?.setContentSize(CGSize(width: 820, height: 640))
            }),
            ("api-wide", {
                NSApp.windows.max(by: { $0.frame.width < $1.frame.width })?.setContentSize(CGSize(width: 1000, height: 640))
            }),
            ("expiring", { vm.sidebar = .expiry(.soon); vm.selectedItemID = nil }),
            ("card", { vm.sidebar = .kind(.card); vm.selectedItemID = store.items.first { $0.kind == .card }?.id }),
            ("license", { vm.sidebar = .kind(.license); vm.selectedItemID = store.items.first { $0.kind == .license }?.id }),
            ("document", {
                vm.vaultID = nil
                vm.sidebar = .kind(.document)
                vm.selectedItemID = store.items.first { $0.kind == .document }?.id
            }),
            ("license-editor", {
                if let item = store.items.first(where: { $0.kind == .license }) { vm.startEdit(item) }
            }),
            ("search", {
                vm.editor = nil; vm.sidebar = .all; vm.searchText = "dev"; vm.selectedItemID = nil
            }),
            ("editor", {
                vm.searchText = ""
                if let item = store.items.first(where: { $0.kind == .apiCredential }) { vm.startEdit(item) }
            }),
            ("close-editor", { vm.editor = nil }),
            ("share", {
                if let item = store.items.first(where: { $0.oneTimePassword != nil }) { vm.sharing = item }
            }),
            ("close-share", { vm.sharing = nil }),
            ("history", { vm.history = store.items.first { $0.title == "Mail" } }),
            ("close-history", { vm.history = nil }),
            ("open-shared", {
                if let item = store.items.first,
                   let data = try? ItemSharing.seal(item, passphrase: "snapshot-passphrase", iterations: 1_000) {
                    SharedItemInbox.shared.pending = .init(name: ItemSharing.fileName(for: item), data: data)
                }
            }),
            ("close-shared", { SharedItemInbox.shared.pending = nil }),
            ("import", { vm.startImport() }),
            ("import-review", {
                let csv = """
                Title,URL,Username,Password,Notes,OTPAuth
                Mail,https://mail.example.com,khoa@example.com,demo-password,,
                Shop,https://shop.example.com,khoa,demo-password,,
                """
                vm.importer?.read(Data(csv.utf8), name: "Passwords.csv")
            }),
            ("import-done", { vm.importer?.start(in: store) }),
            ("close-import", { vm.importer = nil }),
            ("export", { vm.startExport() }),
            ("export-done", { vm.exporter?.finish(URL(filePath: "/tmp/\(VaultBackup.fileName())"), itemCount: store.items.count) }),
            ("close-export", { vm.exporter = nil }),
            ("restore", { vm.startRestore() }),
            ("restore-passphrase", {
                guard var backup = store.backup() else { return }
                backup.items[0].notes += " (older)"
                backup.items.append(VaultItem(kind: .login, title: "Restored"))
                let data = (try? backup.seal(passphrase: "snapshot-passphrase", iterations: 1_000)) ?? Data()
                vm.startRestore(.init(name: VaultBackup.fileName(), data: data))
            }),
            ("restore-review", { vm.restorer?.passphrase = "snapshot-passphrase"; vm.restorer?.open() }),
            ("restore-done", { vm.restorer?.start(in: store) }),
            ("close-restore", { vm.restorer = nil }),
            ("new-folder", { vm.groupEditor = .newFolder }),
            ("close-new-folder", { vm.groupEditor = nil }),
            ("new-tag", { vm.groupEditor = .newTag }),
            ("close-new-tag", { vm.groupEditor = nil }),
            ("edit-folder", { vm.groupEditor = store.folders.first.map { .folder($0) } }),
            ("close-edit-folder", { vm.groupEditor = nil }),
            ("edit-tag", { vm.groupEditor = .tag("dev") }),
            ("close-edit-tag", { vm.groupEditor = nil }),
            ("login-editor", {
                if let item = store.items.first(where: { $0.oneTimePassword != nil }) { vm.startEdit(item) }
            }),
            ("new", { vm.editor = nil; vm.startNew(kind: .license) }),
            ("generator", { vm.editor = nil }),
        ]

        Task {
            try? await Task.sleep(for: .seconds(2))
            for (name, step) in steps {
                step()
                try? await Task.sleep(for: .milliseconds(900))
                if name == "generator" {
                    save(view: GeneratorView { _ in }.environment(ClipboardService.shared), size: CGSize(width: 340, height: 330),
                         to: directory.appending(path: "generator-\(mode).png"))
                    continue
                }
                saveWindows(named: name, mode: mode, in: directory)
            }
            let vaults: [(String, VaultEditorView.Request)] = [
                ("new-vault", .init(vault: Vault(name: "", icon: .briefcase, tint: .teal), isNew: true)),
                ("edit-vault", .init(vault: Vault(name: "Family", icon: .family, tint: .pink), isNew: false)),
            ]
            for (name, request) in vaults {
                save(view: VaultEditorView(request: request) { _ in }.environment(store), size: CGSize(width: 440, height: 640),
                     to: directory.appending(path: "\(name)-\(mode).png"))
            }
            for pane in SettingsView.Pane.allCases {
                save(view: SettingsSnapshot(pane: pane), size: CGSize(width: 680, height: 480),
                     to: directory.appending(path: "settings-\(pane.rawValue)-\(mode).png"))
            }
            #if STANDALONE
            save(view: CommandReviewView(approval: AgentApproval(
                client: "claude",
                items: ["AI API Key"],
                request: .init(
                    operation: .run, names: ["AI_API_KEY"], purpose: "Check which models the key can use",
                    command: ["sh", "-c", "curl -s https://api.example.com/v1/models \\\n  -H \"Authorization: Bearer $AI_API_KEY\" \\\n  | jq -r '.data[].id' | sort"],
                    masksOutput: true
                )
            )) { _ in }, size: CGSize(width: 540, height: 440), to: directory.appending(path: "command-review-\(mode).png"))
            #endif
            LockService.shared.lock()
            try? await Task.sleep(for: .milliseconds(900))
            saveWindows(named: "lock", mode: mode, in: directory)
            print("SNAPSHOT done \(directory.path)")
            NSApp.terminate(nil)
        }
    }

    private static var hasRunScenes = false

    static func runScenes(vm: MainViewModel) {
        guard !hasRunScenes else { return }
        hasRunScenes = true
        let mode = UserDefaults.standard.string(forKey: "FreepassAppearance") ?? "light"
        NSApp.appearance = NSAppearance(named: mode == "dark" ? .darkAqua : .aqua)
        let store = VaultStore.shared

        func show(_ sidebar: MainViewModel.SidebarSelection, _ title: String?) {
            vm.editor = nil
            vm.sharing = nil
            vm.vaultID = nil
            vm.sidebar = sidebar
            vm.selectedItemID = store.items.first { $0.title == title }?.id
        }

        let scenes: [(String, () -> Void)] = [
            ("overview", { show(.all, nil) }),
            ("login", { show(.all, "Mail") }),
            ("api-key", { show(.agentAccess, "AI Provider") }),
            ("license", { show(.kind(.license), "Photo Editor Pro") }),
            ("card", { show(.kind(.card), "Travel Card") }),
            ("editor", {
                show(.all, "Mail")
                if let item = store.items.first(where: { $0.title == "Mail" }) { vm.startEdit(item) }
            }),
            ("new-item", { show(.all, "Mail"); vm.startNew(kind: .login) }),
            ("send", { show(.all, "Mail"); vm.sharing = store.items.first { $0.title == "Mail" } }),
            ("lock", { show(.all, nil); LockService.shared.lock() }),
        ]

        Task {
            while LockService.shared.phase != .unlocked {
                try? await Task.sleep(for: .milliseconds(100))
            }
            guard let window = NSApp.windows.filter(\.isVisible).max(by: { $0.frame.width < $1.frame.width }) else { return }
            window.setContentSize(CGSize(width: 1180, height: 760))
            window.center()
            window.ignoresMouseEvents = true
            NSApp.activate()
            let backing = makeBacking(behind: window, isDark: mode == "dark")
            defer { backing.close() }

            signal(SIGUSR1, SIG_IGN)
            let source = DispatchSource.makeSignalSource(signal: SIGUSR1, queue: .main)
            let (captured, continuation) = AsyncStream.makeStream(of: Void.self)
            source.setEventHandler { continuation.yield() }
            source.resume()
            var next = captured.makeAsyncIterator()

            if UserDefaults.standard.string(forKey: "FreepassScenes") == "door" {
                LockService.shared.lock()
                try? await Task.sleep(for: .seconds(1))
                FileHandle.standardOutput.write(Data("SCENE door \(window.windowNumber) \(getpid())\n".utf8))
                await next.next()
                LockService.shared.openSandbox()
                try? await Task.sleep(for: .seconds(5))
                NSApp.terminate(nil)
                return
            }

            try? await Task.sleep(for: .seconds(1))
            for (name, step) in scenes {
                if window.attachedSheet != nil {
                    vm.editor = nil
                    vm.sharing = nil
                    try? await Task.sleep(for: .milliseconds(500))
                }
                step()
                try? await Task.sleep(for: .milliseconds(900))
                repeat {
                    if !NSApp.isActive {
                        while !NSApp.isActive { try? await Task.sleep(for: .milliseconds(50)) }
                        try? await Task.sleep(for: .milliseconds(500))
                    }
                    FileHandle.standardOutput.write(Data("SCENE \(name) \(window.windowNumber) \(getpid())\n".utf8))
                    await next.next()
                } while !NSApp.isActive
            }
            NSApp.terminate(nil)
        }
    }

    private static func makeBacking(behind window: NSWindow, isDark: Bool) -> NSWindow {
        let frame = (window.screen ?? NSScreen.main)?.frame ?? window.frame
        let backing = NSWindow(contentRect: frame, styleMask: [.borderless], backing: .buffered, defer: false)
        backing.isReleasedWhenClosed = false
        backing.backgroundColor = isDark ? NSColor(white: 0.16, alpha: 1) : NSColor(white: 0.97, alpha: 1)
        backing.order(.below, relativeTo: window.windowNumber)
        return backing
    }

    private static func saveWindows(named name: String, mode: String, in directory: URL) {
        let windows = NSApp.windows.filter { $0.isVisible && $0.contentView != nil && $0.frame.width > 200 }
        guard let main = windows.max(by: { $0.frame.width < $1.frame.width }) else { return }
        let window = main.attachedSheet ?? main
        guard let view = window.contentView?.superview ?? window.contentView else { return }
        write(view: view, to: directory.appending(path: "\(name)-\(mode).png"))
    }

    private static func save(view: some View, size: CGSize, to url: URL) {
        let hosting = NSHostingView(rootView: view.frame(width: size.width, height: size.height))
        hosting.frame = CGRect(origin: .zero, size: size)
        hosting.appearance = NSApp.effectiveAppearance
        let window = NSWindow(contentRect: hosting.frame, styleMask: [.borderless], backing: .buffered, defer: false)
        window.contentView = hosting
        hosting.layoutSubtreeIfNeeded()
        write(view: hosting, to: url)
    }

    private static let onlyPages = UserDefaults.standard.string(forKey: "FreepassSnapshotOnly")?.split(separator: ",")

    private static func write(view: NSView, to url: URL) {
        if let onlyPages, !onlyPages.contains(where: { url.lastPathComponent.hasPrefix("\($0)-") }) { return }
        view.layoutSubtreeIfNeeded()
        guard let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { return }
        view.cacheDisplay(in: view.bounds, to: rep)
        try? flattened(rep, size: view.bounds.size).representation(using: .png, properties: [:])?.write(to: url)
        print("SNAPSHOT \(url.path)")
    }

    private static func flattened(_ rep: NSBitmapImageRep, size: CGSize) -> NSBitmapImageRep {
        let out = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: rep.pixelsWide, pixelsHigh: rep.pixelsHigh,
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
        )!
        out.size = size
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: out)
        NSApp.effectiveAppearance.performAsCurrentDrawingAppearance {
            NSColor.windowBackgroundColor.setFill()
            NSRect(origin: .zero, size: size).fill()
        }
        rep.draw(in: NSRect(origin: .zero, size: size))
        NSGraphicsContext.restoreGraphicsState()
        return out
    }
}

private struct SettingsSnapshot: View {
    let pane: SettingsView.Pane

    var body: some View {
        SettingsView(initialPane: pane)
            .environment(LockService.shared)
            .environment(VaultStore.shared)
            .environment(ClipboardService.shared)
            #if STANDALONE
            .environment(AgentServer.shared)
            #endif
    }
}
#endif
