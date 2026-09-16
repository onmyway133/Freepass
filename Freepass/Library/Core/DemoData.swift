//
//  DemoData.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

#if DEBUG
import Foundation

enum DemoData {
    static func make() -> (items: [VaultItem], folders: [Folder]) {
        let work = Folder(name: "Work")
        let personal = Folder(name: "Personal")
        let day: TimeInterval = 86_400

        var mail = VaultItem(kind: .login, title: "Mail")
        mail[.username] = "khoa@example.com"
        mail[.password] = "correct-horse-battery-staple"
        mail[.website] = "mail.example.com"
        mail.folderID = personal.id
        mail.isFavorite = true
        mail.tags = ["personal"]

        var git = VaultItem(kind: .login, title: "Code Host")
        git[.username] = "onmyway133"
        git[.password] = "Xr7!pQ2m-Lk9#vW4"
        git[.website] = "code.example.com"
        git.folderID = work.id
        git.tags = ["dev"]

        var ai = VaultItem(kind: .apiCredential, title: "AI Provider")
        ai[.service] = "AI Provider"
        ai[.apiKey] = "sk-demo-0000000000000000"
        ai[.envVariable] = "AI_API_KEY"
        ai.allowsAgentAccess = true
        ai.expiresAt = Date.now.addingTimeInterval(9 * day)
        ai.folderID = work.id
        ai.tags = ["dev", "agents"]

        var cloud = VaultItem(kind: .apiCredential, title: "Cloud Deploy Token")
        cloud[.service] = "Cloud"
        cloud[.apiKey] = "tok-demo-1111111111"
        cloud[.envVariable] = "CLOUD_TOKEN"
        cloud.allowsAgentAccess = true
        cloud.expiresAt = Date.now.addingTimeInterval(-2 * day)
        cloud.tags = ["dev"]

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

        var me = VaultItem(kind: .identity, title: "Passport")
        me[.fullName] = "Khoa Pham"
        me[.idNumber] = "X0000000"
        me.expiresAt = Date.now.addingTimeInterval(400 * day)

        return ([mail, git, ai, cloud, card, note, wifi, me], [personal, work])
    }
}
#endif
