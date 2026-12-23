//
//  VaultImporterTests.swift
//  FreepassTests
//
//  Copyright © 2026 Khoa Pham.
//

import Foundation
import Testing
@testable import Freepass

struct VaultImporterTests {
    private static let onePassword = """
    {"accounts":[{"attrs":{"name":"Me"},"vaults":[
      {"attrs":{"name":"Private"},"items":[
        {"favIndex":1,"createdAt":1600000000,"updatedAt":1610000000,"state":"active","categoryUuid":"001",
         "overview":{"title":"Mail","url":"https://mail.example.com","urls":[{"label":"website","url":"https://mail.example.com"},{"label":"alt","url":"https://alt.example.com"}],"tags":["work"]},
         "details":{"notesPlain":"hello","loginFields":[
            {"value":"me","name":"user","fieldType":"T","designation":"username"},
            {"value":"pw","name":"pass","fieldType":"P","designation":"password"},
            {"value":"on","name":"remember","fieldType":"C"}],
          "sections":[{"title":"More","fields":[
            {"title":"code","id":"TOTP_1","value":{"totp":"JBSWY3DPEHPK3PXP"}},
            {"title":"backup","id":"x","value":{"concealed":"secret"}}]}]}},
        {"state":"archived","categoryUuid":"002","overview":{"title":"Card"},
         "details":{"sections":[{"title":"","fields":[
            {"title":"number","id":"ccnum","value":{"creditCardNumber":"4111111111111111"}},
            {"title":"expiry date","id":"expiry","value":{"monthYear":202908}}]}]}}]},
      {"attrs":{"name":"Shared"},"items":[
        {"state":"active","categoryUuid":"106","overview":{"title":"Passport"},
         "details":{"sections":[{"title":"","fields":[
            {"title":"number","id":"number","value":{"string":"X1"}},
            {"title":"issued on","id":"issue_date","value":{"date":1577880060}},
            {"title":"expiry date","id":"expiry_date","value":{"date":2524651260}}]}]}},
        {"state":"active","categoryUuid":"004","overview":{"title":"Me"},
         "details":{"sections":[{"title":"","fields":[
            {"title":"first name","id":"firstname","value":{"string":"Ada"}},
            {"title":"last name","id":"lastname","value":{"string":"Lovelace"}},
            {"title":"email","id":"email","value":{"email":{"email_address":"ada@example.com","provider":null}}}]}]}},
        {"state":"active","categoryUuid":"006","overview":{"title":"Scan"},
         "details":{"documentAttributes":{"fileName":"a.pdf","documentId":"d1"}}}]}]}]}
    """

    private func checkOnePassword(_ batch: ImportBatch) throws {
        #expect(batch.source == "1Password")
        #expect(batch.items.count == 5)
        #expect(batch.folders.map(\.name) == ["Private", "Shared"])
        #expect(batch.skippedAttachments == 1)

        let login = batch.items[0]
        #expect(login.kind == .login)
        #expect(login[.username] == "me")
        #expect(login[.password] == "pw")
        #expect(login[.website] == "https://mail.example.com")
        #expect(login.oneTimePassword != nil)
        #expect(login.isFavorite)
        #expect(login.notes == "hello")
        #expect(login.createdAt == Date(timeIntervalSince1970: 1_600_000_000))
        #expect(login.customFields.map(\.value) == ["secret", "https://alt.example.com"])
        #expect(login.customFields.map(\.isSecret) == [true, false])

        let card = batch.items[1]
        #expect(card[.cardExpiry] == "08/2029")
        #expect(card.expiresAt != nil)
        #expect(card.tags == ["Archived"])

        let passport = batch.items[2]
        #expect(passport.kind == .document)
        #expect(passport[.issueDate] == "2020-01-01")
        #expect(passport.expiresAt.map { VaultItem.fieldDateFormatter().string(from: $0) } == "2050-01-01")

        #expect(batch.items[3][.fullName] == "Ada Lovelace")
        #expect(batch.items[3][.email] == "ada@example.com")
    }

    @Test("Reads 1Password items into matching kinds and fields")
    func onePassword() throws {
        try checkOnePassword(VaultImporter.read(Data(Self.onePassword.utf8)))
    }

    @Test("Unpacks a deflated .1pux made by the system's zip tool")
    func zipped() throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        try Data(Self.onePassword.utf8).write(to: folder.appending(path: "export.data"))
        try Data("{}".utf8).write(to: folder.appending(path: "export.attributes"))
        let zip = Process()
        zip.executableURL = URL(filePath: "/usr/bin/zip")
        zip.currentDirectoryURL = folder
        zip.arguments = ["-q", "export.1pux", "export.attributes", "export.data"]
        try zip.run()
        zip.waitUntilExit()
        let data = try Data(contentsOf: folder.appending(path: "export.1pux"))
        try checkOnePassword(VaultImporter.read(data))
        #expect(throws: VaultImporter.Failure.self) {
            try VaultImporter.read(data.prefix(data.count / 2))
        }
    }

    @Test("Reads Bitwarden logins, cards, folders, and counts passkeys")
    func bitwarden() throws {
        let json = """
        {"encrypted":false,"folders":[{"id":"f1","name":"Work"}],"items":[
          {"type":1,"name":"Site","folderId":"f1","favorite":true,"notes":null,
           "creationDate":"2024-01-02T03:04:05.678Z","revisionDate":"2024-02-02T03:04:05Z",
           "fields":[{"name":"pin","value":"1234","type":1},{"name":"linked","value":null,"type":3}],
           "login":{"username":"me","password":"pw","totp":"steam://ABC",
             "uris":[{"match":null,"uri":"androidapp://com.example"},{"match":null,"uri":"https://example.com"}],
             "fido2Credentials":[{"credentialId":"c"}]}},
          {"type":3,"name":"Card","card":{"cardholderName":"Me","number":"4111","expMonth":"8","expYear":"2029","code":"123"}},
          {"type":5,"name":"Key","sshKey":{"privateKey":"PRIVATE","publicKey":"PUBLIC","keyFingerprint":"FP"}}]}
        """
        let batch = try VaultImporter.read(Data(json.utf8))
        let login = batch.items[0]
        #expect(batch.skippedPasskeys == 1)
        #expect(login.folderID == batch.folders.first?.id)
        #expect(login[.website] == "https://example.com")
        #expect(login[.oneTimeCode].isEmpty)
        #expect(login.customFields.map(\.value) == ["steam://ABC", "androidapp://com.example", "1234"])
        #expect(login.createdAt < login.updatedAt)
        #expect(batch.items[1][.cardExpiry] == "08/2029")
        #expect(batch.items[2][.sshKey] == "PRIVATE")
    }

    @Test("Explains an encrypted Bitwarden export")
    func encrypted() {
        let json = #"{"encrypted":true,"passwordProtected":true,"data":"2.abc"}"#
        #expect(throws: VaultImporter.Failure.encrypted) { try VaultImporter.read(Data(json.utf8)) }
    }

    @Test("Reads an Apple Passwords CSV with quotes, commas, and line breaks")
    func applePasswords() throws {
        let csv = "\u{FEFF}Title,URL,Username,Password,Notes,OTPAuth\r\n"
            + "Mail,https://mail.example.com/,me,\"a\"\"b,c\",\"one\r\ntwo\",otpauth://totp/x?secret=JBSWY3DPEHPK3PXP\r\n"
            + ",https://shop.example.com/,you,pw,,\r\n"
        let batch = try VaultImporter.read(Data(csv.utf8))
        #expect(batch.source == "Apple Passwords")
        #expect(batch.items.count == 2)
        #expect(batch.items[0][.password] == "a\"b,c")
        #expect(batch.items[0].notes == "one\r\ntwo")
        #expect(batch.items[0].oneTimePassword != nil)
        #expect(batch.items[1].title == "shop.example.com")
    }

    @Test("Refuses a file that isn't a password export")
    func unknown() {
        #expect(throws: VaultImporter.Failure.unknownFormat) { try VaultImporter.read(Data("a,b\n1,2".utf8)) }
        #expect(throws: VaultImporter.Failure.unknownFormat) { try VaultImporter.read(Data("{}".utf8)) }
    }

    @Test("Importing twice adds nothing, and folders are reused by name")
    func duplicates() throws {
        let batch = try VaultImporter.read(Data(Self.onePassword.utf8))
        let work = Vault(name: "Work", icon: .briefcase, tint: .green)
        let first = ImportPlan(batch, into: work.id, items: [], folders: [])
        #expect(first.items.count == 5)
        #expect(first.items.allSatisfy { $0.vaultID == work.id })
        #expect(first.folders.allSatisfy { $0.vaultID == work.id })

        let again = try VaultImporter.read(Data(Self.onePassword.utf8))
        let second = ImportPlan(again, into: work.id, items: Array(first.items.dropFirst()), folders: first.folders)
        #expect(second.duplicates == 4)
        #expect(second.items.count == 1)
        #expect(second.folders.isEmpty)
        #expect(second.items[0].folderID == first.items[0].folderID)
        #expect(ImportPlan(again, into: Vault.defaultID, items: first.items, folders: []).items.count == 5)
    }
}
