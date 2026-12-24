//
//  DemoData.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import Foundation

enum DemoData {
    static func history(for items: [VaultItem]) -> [VaultItem.ID: [ItemRevision]] {
        guard let mail = items.first(where: { $0.title == "Mail" }) else { return [:] }
        var password = mail
        password[.password] = "purple-otter-7431"
        var username = password
        username[.username] = "khoa.old@example.com"
        username.notes = "Recovery phone is the old number."
        return [mail.id: [
            ItemRevision(replacedAt: .now.addingTimeInterval(-2 * 3_600), item: password),
            ItemRevision(replacedAt: .now.addingTimeInterval(-40 * 86_400), item: username),
        ]]
    }

    static func passkeys(for items: [VaultItem]) -> [Passkey] {
        guard let mail = items.first(where: { $0.title == "Mail" }) else { return [] }
        var passkey = Passkey(
            relyingParty: "example.com", userName: mail[.username], userHandle: Data([1]), itemID: mail.id
        )
        passkey.createdAt = .now.addingTimeInterval(-12 * 86_400)
        return [passkey]
    }

    static func make() -> (items: [VaultItem], folders: [Folder], vaults: [Vault]) {
        let workVault = Vault(name: "Work", icon: .briefcase, tint: .green)
        let familyVault = Vault(name: "Family", icon: .family, tint: .pink)
        var work = Folder(name: "Projects")
        work.vaultID = workVault.id
        let personal = Folder(name: "Everyday")
        let day: TimeInterval = 86_400

        var mail = VaultItem(kind: .login, title: "Mail")
        mail[.username] = "khoa@example.com"
        mail[.password] = "correct-horse-battery-staple"
        mail[.website] = "mail.example.com"
        mail.folderID = personal.id
        mail.isFavorite = true
        mail.tags = ["email"]
        mail.notes = "Recovery phone is the old number.\nAsk for a human if the reset fails."
        mail[.oneTimeCode] = "otpauth://totp/Mail:khoa@example.com?secret=JBSWY3DPEHPK3PXP&issuer=Mail"

        var git = VaultItem(kind: .login, title: "Code Host")
        git[.username] = "onmyway133"
        git[.password] = "Xr7!pQ2m-Lk9#vW4"
        git[.oneTimeCode] = "GEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQ"
        git[.website] = "code.example.com"
        git.folderID = work.id
        git.vaultID = workVault.id
        git.tags = ["dev"]

        var ai = VaultItem(kind: .apiCredential, title: "AI Provider")
        ai[.service] = "AI Provider"
        ai[.apiKey] = "sk-demo-0000000000000000"
        ai[.envVariable] = "AI_API_KEY"
        ai.allowsAgentAccess = true
        ai.expiresAt = Date.now.addingTimeInterval(9 * day)
        ai.folderID = work.id
        ai.vaultID = workVault.id
        ai.tags = ["dev", "agents"]

        var cloud = VaultItem(kind: .apiCredential, title: "Cloud Deploy Token")
        cloud[.service] = "Cloud"
        cloud[.apiKey] = "tok-demo-1111111111"
        cloud[.envVariable] = "CLOUD_TOKEN"
        cloud.allowsAgentAccess = true
        cloud.expiresAt = Date.now.addingTimeInterval(-2 * day)
        cloud.tags = ["dev"]
        cloud.vaultID = workVault.id

        var card = VaultItem(kind: .card, title: "Travel Card")
        card[.cardholder] = "Khoa Pham"
        card[.cardNumber] = "4111111111111111"
        card[.cardExpiry] = "08/29"
        card[.cvv] = "123"
        card.folderID = personal.id
        card.expiresAt = Calendar.current.date(from: DateComponents(year: 2029, month: 8, day: 31))

        var note = VaultItem(kind: .note, title: "Recovery Codes")
        note.notes = "Backup codes for the code host.\nKeep offline copies too."
        note.tags = ["dev"]

        var wifi = VaultItem(kind: .wifi, title: "Home Wi-Fi")
        wifi[.networkName] = "Home"
        wifi[.password] = "lantern-maple-orbit"
        wifi[.wifiSecurity] = "WPA3"
        wifi.vaultID = familyVault.id

        var me = VaultItem(kind: .identity, title: "Passport")
        me[.fullName] = "Khoa Pham"
        me[.idNumber] = "X0000000"
        me.expiresAt = Date.now.addingTimeInterval(400 * day)
        me.kind = .document
        me[.documentType] = "Passport"
        me[.issuingCountry] = "Norway"

        var editor = VaultItem(kind: .license, title: "Photo Editor Pro")
        editor[.licenseKey] = "PEP-4F7K-92QX-LM3T"
        editor[.licenseType] = "Subscription"
        editor[.softwareVersion] = "5.2"
        editor[.publisher] = "Example Labs"
        editor[.email] = "khoa@example.com"
        editor[.orderNumber] = "EX-100245"
        editor[.price] = "€79 / year"
        editor[.seats] = "2 Macs"
        editor.setFieldDate(.purchaseDate, Date.now.addingTimeInterval(-355 * day))
        editor.expiresAt = Date.now.addingTimeInterval(10 * day)

        editor.vaultID = workVault.id

        var ide = VaultItem(kind: .license, title: "Code Editor Lifetime")
        ide[.licenseKey] = "CE-0000-1111-2222"
        ide[.licenseType] = "Lifetime"
        ide[.publisher] = "Sample Soft"
        ide[.softwareVersion] = "3"
        ide.setFieldDate(.updatesUntil, Date.now.addingTimeInterval(120 * day))
        ide.vaultID = workVault.id

        var bank = VaultItem(kind: .bankAccount, title: "Everyday Account")
        bank[.bankName] = "Example Bank"
        bank[.accountHolder] = "Khoa Pham"
        bank[.accountNumber] = "12345678901"
        bank[.iban] = "NO00 0000 0000 000"

        var gym = VaultItem(kind: .membership, title: "City Gym")
        gym[.organization] = "City Gym"
        gym[.memberID] = "G-55102"
        gym.expiresAt = Date.now.addingTimeInterval(25 * day)
        gym.vaultID = familyVault.id

        var server = VaultItem(kind: .server, title: "Build Server")
        server[.hostname] = "build.example.com"
        server[.username] = "deploy"
        server[.password] = "demo-server-pass"
        server.vaultID = workVault.id

        var kidsCard = VaultItem(kind: .card, title: "Family Card")
        kidsCard[.cardholder] = "Khoa Pham"
        kidsCard[.cardNumber] = "5555444433331111"
        kidsCard[.cardExpiry] = "01/27"
        kidsCard.fillExpiryFromFields()
        kidsCard.vaultID = familyVault.id

        return ([editor, ide, bank, gym, server, kidsCard, mail, git, ai, cloud, card, note, wifi, me], [personal, work], [workVault, familyVault])
    }
}
