//
//  UplockImportTests.swift
//  FreepassTests
//
//  Copyright © 2026 Khoa Pham.
//

import Foundation
import Testing
@testable import Freepass

struct UplockImportTests {
    private static let export = """
    [{"label":"Visa","type":"creditCard","note":"one\\ntwo","isArchived":false,"creationDate":621692801,"modifiedDate":631692801.5,
      "folder":{"title":"Private"},"attachments":[],"fields":[
        {"title":"Name on Card","type":"cardName","guarded":false,"value":"Ada"},
        {"title":"Card Number","type":"cardNumber","guarded":true,"value":"4111 1111 1111 1111"},
        {"title":"Card Expiration","type":"cardExpirationDate","guarded":true,"value":"08/30"},
        {"title":"CVV","type":"cvv","guarded":true,"value":"123"},
        {"title":"PIN","type":"pin","guarded":true,"value":"9876"},
        {"title":"Shown","type":"custom","guarded":false,"value":"a"},
        {"title":"Hidden","type":"custom","guarded":true,"value":"b"}]},
     {"label":"Passport","type":"passport","note":"","isArchived":true,
      "attachments":[{"index":0,"fileName":"scan.pdf","guarded":false}],"fields":[
        {"title":"Issuing Country","type":"country","guarded":false,"value":"Norway"},
        {"title":"Number","type":"number","guarded":false,"value":"P1"},
        {"title":"Full Name","type":"fullName","guarded":false,"value":"Ada"},
        {"title":"Gender","type":"gender","guarded":false,"value":""},
        {"title":"Date of Birth","type":"dateOfBirth","guarded":false,"value":"1980-07-02","date":-646920000},
        {"title":"Issued On","type":"issuedOn","guarded":false,"value":"2020-01-01","date":599572800},
        {"title":"Expiration","type":"expirationDate","guarded":false,"value":"2030-05-20","date":927201600}]},
     {"label":"Gym","type":"membership","note":"","isArchived":false,"attachments":[],"fields":[
        {"title":"Organization","type":"organization","guarded":false,"value":"Gym"},
        {"title":"Membership ID","type":"membershipID","guarded":false,"value":"M7"},
        {"title":"Expiry Date","type":"cardExpirationDate","guarded":true,"value":"08/2030"}]},
     {"label":"Key","type":"secret","note":"","isArchived":false,"attachments":[],"fields":[
        {"title":"Credential","type":"credential","guarded":true,"value":"sk"},
        {"title":"Expires","type":"date","guarded":false,"value":"","date":915192060},
        {"title":"Valid From","type":"date","guarded":false,"value":"","date":599572860}]},
     {"label":"Router","type":"secret","note":"","isArchived":false,"attachments":[],"fields":[
        {"title":"Network Name","type":"networkName","guarded":false,"value":"Home"},
        {"title":"Network Password","type":"networkPassword","guarded":true,"value":"wifi"}]},
     {"label":"App","type":"software","note":"","isArchived":false,"attachments":[],"fields":[
        {"title":"License Key","type":"licenseKey","guarded":true,"value":"AAAA"},
        {"title":"Website","type":"website","guarded":false,"value":"https://a.example.com"},
        {"title":"Website","type":"website","guarded":false,"value":"https://b.example.com"}]},
     {"label":"New","type":"somethingNew","note":"","isArchived":false,"attachments":[],"fields":[
        {"title":"Field","type":"fresh","guarded":true,"value":"kept"}]}]
    """

    private func day(_ date: Date?) -> String? {
        date.map { VaultItem.fieldDateFormatter().string(from: $0) }
    }

    private func check(_ batch: ImportBatch) throws {
        #expect(batch.source == "Uplock")
        #expect(batch.items.map(\.kind) == [.card, .document, .membership, .apiCredential, .wifi, .license, .note])
        #expect(batch.folders.map(\.name) == ["Private"])
        #expect(batch.skippedAttachments == 1)

        let card = batch.items[0]
        #expect(card.folderID == batch.folders.first?.id)
        #expect(card.notes == "one\ntwo")
        #expect(card[.cardholder] == "Ada")
        #expect(card[.cardNumber] == "4111 1111 1111 1111")
        #expect(card[.cardExpiry] == "08/30")
        #expect(card[.cvv] == "123")
        #expect(card[.pin] == "9876")
        #expect(day(card.expiresAt) == "2030-08-31")
        #expect(card.customFields.map(\.isSecret) == [false, true])
        #expect(card.createdAt == Date(timeIntervalSinceReferenceDate: 621_692_801))
        #expect(card.updatedAt == Date(timeIntervalSinceReferenceDate: 631_692_801.5))

        let passport = batch.items[1]
        #expect(passport.tags == ["Archived"])
        #expect(passport[.documentType] == "Passport")
        #expect(passport[.idNumber] == "P1")
        #expect(passport[.fullName] == "Ada")
        #expect(passport[.issuingCountry] == "Norway")
        #expect(passport[.issueDate] == "2020-01-01")
        #expect(day(passport.expiresAt) == "2030-05-20")
        #expect(passport.customFields.map(\.value) == ["1980-07-02"])

        #expect(batch.items[2][.memberID] == "M7")
        #expect(day(batch.items[2].expiresAt) == "2030-08-31")
        #expect(batch.items[3][.apiKey] == "sk")
        #expect(day(batch.items[3].expiresAt) == "2030-01-01")
        #expect(batch.items[3].customFields.map(\.value) == ["2020-01-01"])
        #expect(batch.items[4][.networkName] == "Home")
        #expect(batch.items[4][.password] == "wifi")
        #expect(batch.items[5][.licenseKey] == "AAAA")
        #expect(batch.items[5][.website] == "https://a.example.com")
        #expect(batch.items[5].customFields.map(\.value) == ["https://b.example.com"])
        #expect(batch.items[6].customFields.map(\.value) == ["kept"])
        #expect(batch.items[6].customFields.map(\.isSecret) == [true])
    }

    @Test("Reads every item type, dates, folders, and archived items")
    func json() throws {
        try check(VaultImporter.read(Data(Self.export.utf8)))
    }

    @Test("Finds the data inside the dated folder of the ZIP")
    func zipped() throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        let export = folder.appending(path: "UplockExport_2027-01-01")
        let attachments = export.appending(path: "attachments/1")
        try FileManager.default.createDirectory(at: attachments, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        try Data("{}".utf8).write(to: attachments.appending(path: "data.json"))
        try Data(Self.export.utf8).write(to: export.appending(path: "data.json"))
        let zip = Process()
        zip.executableURL = URL(filePath: "/usr/bin/zip")
        zip.currentDirectoryURL = folder
        zip.arguments = ["-qr", "export.zip", "UplockExport_2027-01-01"]
        try zip.run()
        zip.waitUntilExit()
        try check(VaultImporter.read(Data(contentsOf: folder.appending(path: "export.zip"))))
    }

    @Test("Reads the CSV, where all fields share one cell")
    func csv() throws {
        let csv = #"""
        label,type,note,fields,folder,uuid,creationDate,modifiedDate
        "Visa, ""Gold""",creditCard,"one
        two","[Name on Card]  Ada
        [Card Number]  4111 1111 1111 1111
        [Card Expiration]  08/30
        [Extra]  x
        ",Private,1,2020-09-13 14:26:48 GMT+02:00,2021-01-07 07:13:28 GMT
        Passport,passport,,"[Issuing Country]\#u{20}\#u{20}
        [Number]  P1
        [Date of Birth]  1980-07-02 14:00:00 GMT+02:00
        [Issued On]  2020-01-02 01:00:00 GMT+13:00
        [Expiration]  2030-05-20 14:00:00 GMT+02:00
        ",,2,,
        Ada,identity,,"[Address]  1 Street
        Oslo

        [Email]  ada@example.com
        ",,3,,
        """#
        let batch = try VaultImporter.read(Data(csv.utf8))
        #expect(batch.source == "Uplock")
        #expect(batch.items.map(\.kind) == [.card, .document, .identity])

        let card = batch.items[0]
        #expect(card.title == "Visa, \"Gold\"")
        #expect(card.notes == "one\ntwo")
        #expect(card[.cardholder] == "Ada")
        #expect(card[.cardNumber] == "4111 1111 1111 1111")
        #expect(day(card.expiresAt) == "2030-08-31")
        #expect(card.customFields.map(\.value) == ["x"])
        #expect(card.customFields.map(\.isSecret) == [true])
        #expect(card.folderID == batch.folders.first?.id)
        #expect(card.createdAt == Date(timeIntervalSince1970: 1_600_000_008))
        #expect(card.updatedAt == Date(timeIntervalSince1970: 1_610_003_608))

        let passport = batch.items[1]
        #expect(passport[.issuingCountry].isEmpty)
        #expect(passport[.idNumber] == "P1")
        #expect(passport[.issueDate] == "2020-01-01")
        #expect(day(passport.expiresAt) == "2030-05-20")
        #expect(passport.customFields.map(\.value) == ["1980-07-02"])

        #expect(batch.items[2][.address] == "1 Street\nOslo")
        #expect(batch.items[2][.email] == "ada@example.com")
    }

    @Test("Recognizes fields Uplock kept from a 1Password import")
    func fromOnePassword() throws {
        let json = """
        [{"label":"Card","type":"creditCard","fields":[
            {"title":"Cardholder Name","type":"custom","guarded":false,"value":"Ada"},
            {"title":"Number","type":"number","guarded":true,"value":"4111"},
            {"title":"Verification Number","type":"custom","guarded":true,"value":"123"}]},
         {"label":"Router","type":"secret","fields":[
            {"title":"Network Name","type":"networkName","guarded":false,"value":"Home"},
            {"title":"Wireless Network Password","type":"custom","guarded":true,"value":"wifi"}]}]
        """
        let items = try VaultImporter.read(Data(json.utf8)).items
        #expect(items[0][.cardholder] == "Ada")
        #expect(items[0][.cardNumber] == "4111")
        #expect(items[0][.cvv] == "123")
        #expect(items[1].kind == .wifi)
        #expect(items[1][.password] == "wifi")
        #expect(items.allSatisfy { $0.customFields.isEmpty })
    }

    @Test("Keeps a field that Uplock guards hidden")
    func guarded() throws {
        let json = """
        [{"label":"Gym","type":"membership","fields":[
            {"title":"Member ID","type":"custom","guarded":true,"value":"M7"},
            {"title":"Phone Number","type":"phone","guarded":true,"value":"555"},
            {"title":"Full Name","type":"fullName","guarded":false,"value":"Ada"}]}]
        """
        let item = try #require(VaultImporter.read(Data(json.utf8)).items.first)
        #expect(item[.memberID].isEmpty)
        #expect(item[.phone].isEmpty)
        #expect(item[.fullName] == "Ada")
        #expect(item.customFields.map(\.value) == ["M7", "555"])
        #expect(item.customFields.map(\.isSecret) == [true, true])
    }

    @Test("Keeps CSV text that isn't a titled field or a date")
    func csvKeepsText() throws {
        let csv = """
        label,type,note,fields,folder
        Key,secret,,"loose
        [Credential]  sk
        []  untitled
        [Expires]  12 months, 30 days",
        Pass,secret,,"[Credential]  sk
        [Expiration Date]  2030-05-20 14:00:00 GMT+02:00",
        """
        let items = try VaultImporter.read(Data(csv.utf8)).items
        #expect(items[0][.apiKey] == "sk")
        #expect(items[0].expiresAt == nil)
        #expect(items[0].customFields.map(\.value) == ["loose", "untitled", "12 months, 30 days"])
        #expect(items[0].customFields.map(\.isSecret) == [true, true, true])
        #expect(day(items[1].expiresAt) == "2030-05-20")
        #expect(items[1].customFields.isEmpty)
    }

    @Test("Importing the same export twice adds nothing")
    func duplicates() throws {
        let first = try ImportPlan(VaultImporter.read(Data(Self.export.utf8)), into: Vault.defaultID, items: [], folders: [])
        let again = try ImportPlan(
            VaultImporter.read(Data(Self.export.utf8)), into: Vault.defaultID, items: first.items, folders: first.folders
        )
        #expect(first.items.count == 7)
        #expect(again.items.isEmpty)
        #expect(again.duplicates == 7)
    }

    @Test("Refuses a JSON list from another app")
    func unknown() {
        #expect(throws: VaultImporter.Failure.unknownFormat) {
            try VaultImporter.read(Data(#"[{"name":"x"}]"#.utf8))
        }
    }
}
