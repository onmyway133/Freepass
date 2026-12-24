//
//  DemoScene.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

#if DEBUG
import Foundation

enum DemoScene {
    static func apply(to nav: MobileNavigation, store: VaultStore) {
        guard store.isDemo, let scene = UserDefaults.standard.string(forKey: "FreepassScene") else { return }
        nav.vm.vaultID = nil
        switch scene {
        case "login": show(.login, nav, store)
        case "card": show(.card, nav, store)
        case "license": show(.license, nav, store)
        case "note": show(.note, nav, store)
        case "list": nav.show(.all)
        case "codes": nav.section = .codes
        case "generator": nav.section = .generator
        case "settings": nav.section = .settings
        case "search":
            nav.vm.searchText = "dev"
            nav.section = .search
        case "new": nav.sheet = .newItem
        case "edit": store.items.first { $0.oneTimePassword != nil }.map(nav.vm.startEdit)
        case "vault": nav.sheet = .vault(Vault(name: "Family", icon: .family, tint: .pink), isNew: false)
        case "folder": nav.vm.groupEditor = .newFolder
        case "tag": nav.vm.groupEditor = .tag("dev")
        case "share": nav.vm.sharing = store.items.first { $0.oneTimePassword != nil }
        case "history": nav.vm.history = store.items.first { $0.title == "Mail" }
        case "import": nav.vm.startImport()
        case "import-review":
            nav.vm.startImport()
            let csv = "Title,URL,Username,Password\nMail,https://mail.example.com,khoa,demo\nShop,https://shop.example.com,khoa,demo\n"
            nav.vm.importer?.read(Data(csv.utf8), name: "Passwords.csv")
        case "export": nav.vm.startExport()
        case "restore": nav.vm.startRestore()
        case "empty":
            store.loadForTesting(items: [])
        default: break
        }
    }

    private static func show(_ kind: VaultItem.Kind, _ nav: MobileNavigation, _ store: VaultStore) {
        guard let item = store.items.first(where: { $0.kind == kind && (kind != .login || $0.isFavorite) }) else { return }
        nav.show(.all)
        nav.open(item.id)
    }
}
#endif
