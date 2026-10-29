//
//  OneTimePasswordTests.swift
//  FreepassTests
//
//  Copyright © 2026 Khoa Pham.
//

import Foundation
import Testing
@testable import Freepass

struct OneTimePasswordTests {
    private static let sha1Seed = Data("12345678901234567890".utf8)
    private static let sha256Seed = Data("12345678901234567890123456789012".utf8)
    private static let sha512Seed = Data("1234567890123456789012345678901234567890123456789012345678901234".utf8)

    @Test("Matches the RFC 6238 test vectors", arguments: [
        (59.0, "94287082", "46119246", "90693936"),
        (1_111_111_109.0, "07081804", "68084774", "25091201"),
        (1_234_567_890.0, "89005924", "91819424", "93441116"),
        (20_000_000_000.0, "65353130", "77737706", "47863826"),
    ])
    func rfcVectors(time: Double, sha1: String, sha256: String, sha512: String) {
        let date = Date(timeIntervalSince1970: time)
        #expect(OneTimePassword(secret: Self.sha1Seed, algorithm: .sha1, digits: 8).code(at: date) == sha1)
        #expect(OneTimePassword(secret: Self.sha256Seed, algorithm: .sha256, digits: 8).code(at: date) == sha256)
        #expect(OneTimePassword(secret: Self.sha512Seed, algorithm: .sha512, digits: 8).code(at: date) == sha512)
    }

    @Test("Reads an otpauth link with every parameter")
    func parsesLink() throws {
        let otp = try #require(OneTimePassword(
            "otpauth://totp/Example:alice@example.com?secret=JBSWY3DPEHPK3PXP&issuer=Example&algorithm=SHA256&digits=8&period=60"
        ))
        #expect(otp.issuer == "Example")
        #expect(otp.account == "alice@example.com")
        #expect(otp.algorithm == .sha256)
        #expect(otp.digits == 8)
        #expect(otp.period == 60)
        #expect(otp.secret == Base32.decode("JBSWY3DPEHPK3PXP"))
    }

    @Test("Reads a bare base32 secret with spaces and lowercase")
    func parsesBareSecret() throws {
        let otp = try #require(OneTimePassword("jbsw y3dp ehpk 3pxp"))
        #expect(otp.digits == 6)
        #expect(otp.period == 30)
        #expect(otp.code().count == 6)
    }

    @Test("Rejects HOTP links, bad base32, and odd digit counts", arguments: [
        "otpauth://hotp/Example?secret=JBSWY3DPEHPK3PXP&counter=1",
        "not a secret!",
        "otpauth://totp/Example?secret=JBSWY3DPEHPK3PXP&digits=4",
        "otpauth://totp/Example?issuer=Example",
        "",
    ])
    func rejects(input: String) {
        #expect(OneTimePassword(input) == nil)
    }

    @Test("Base32 round-trips")
    func base32RoundTrip() {
        let data = Data((0..<40).map { UInt8($0 * 7 % 256) })
        #expect(Base32.decode(Base32.encode(data)) == data)
    }

    @Test("Seconds remaining counts down within the period")
    func secondsRemaining() {
        let otp = OneTimePassword(secret: Self.sha1Seed)
        #expect(otp.secondsRemaining(at: Date(timeIntervalSince1970: 60)) == 30)
        #expect(otp.secondsRemaining(at: Date(timeIntervalSince1970: 89)) == 1)
    }

    @Test("Agents get the current code, not the setup secret")
    func agentCredentialHidesSecret() {
        var item = VaultItem(kind: .login, title: "Mail")
        item[.password] = "pw"
        item[.oneTimeCode] = "JBSWY3DPEHPK3PXP"
        let credential = AgentServer.credential(from: item, secret: "pw")
        let code = credential.fields["oneTimeCode"]
        #expect(code?.count == 6)
        #expect(code?.allSatisfy(\.isNumber) == true)
        #expect(code != "JBSWY3DPEHPK3PXP")
    }
}
