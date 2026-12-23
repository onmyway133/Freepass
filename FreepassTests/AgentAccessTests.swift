//
//  AgentAccessTests.swift
//  FreepassTests
//
//  Copyright © 2026 Khoa Pham.
//

import Foundation
import Testing
@testable import Freepass

@Suite("Agent access")
struct AgentAccessTests {
    private func masked(_ chunks: [String], secrets: [String]) -> String {
        var masker = SecretMasker(secrets: secrets)
        var output = chunks.flatMap { masker.mask(Array($0.utf8)) }
        output += masker.finish()
        return String(decoding: output, as: UTF8.self)
    }

    @Test("Secrets are hidden, even when split across reads")
    func masksSplitSecret() {
        let secret = "sk-test-12345"
        for split in 0...secret.count {
            let chunks = ["key=\(secret.prefix(split))", "\(secret.dropFirst(split))\n"]
            #expect(masked(chunks, secrets: [secret]) == "key=<concealed by Freepass>\n")
        }
        #expect(masked(["sk-test", " sk-"], secrets: [secret]) == "sk-test sk-")
    }

    @Test("Encoded copies are hidden, and the longest secret wins")
    func masksEncodings() {
        let secret = "p@ss/word \"1\"+more"
        let base64 = Data((secret + "\n").utf8).base64EncodedString()
        #expect(masked([base64], secrets: [secret]) == "<concealed by Freepass>")
        #expect(masked(["p%40ss%2Fword%20%221%22%2Bmore"], secrets: [secret]) == "<concealed by Freepass>")
        #expect(masked([#"p@ss/word \"1\"+more"#], secrets: [secret]) == "<concealed by Freepass>")
        #expect(masked(["abcdef abcd"], secrets: ["abcd", "abcdef"]) == "<concealed by Freepass> <concealed by Freepass>")
    }

    @Test("Output without a newline isn't held back")
    func passesPrompts() {
        var masker = SecretMasker(secrets: ["hunter22"])
        #expect(masker.mask(Array("Continue? ".utf8)) == Array("Continue? ".utf8))
    }

    @Test("Values only go to a terminal unless reading is allowed")
    func refusesReading() {
        var request = AgentProtocol.Request(operation: .get, names: ["KEY"])
        #expect(AgentServer.refusal(of: request, names: ["KEY"], allowsReading: false) != nil)
        #expect(AgentServer.refusal(of: request, names: ["KEY"], allowsReading: true) == nil)
        request.destination = .agent
        #expect(AgentServer.refusal(of: request, names: ["KEY"], allowsReading: false) != nil)
        request.destination = .terminal
        #expect(AgentServer.refusal(of: request, names: ["KEY"], allowsReading: false) == nil)
        #expect(AgentServer.refusal(of: .init(operation: .run), names: ["KEY"], allowsReading: true) != nil)
    }

    @Test("The prompt shows the command, and long or multi-line ones need a review")
    func approvalText() {
        var request = AgentProtocol.Request(operation: .run, names: ["KEY"], command: ["sh", "-c", "echo hi"], masksOutput: true)
        var approval = AgentApproval(client: "claude", items: ["AI Key"], request: request)
        #expect(approval.reason == "let claude run “sh -c 'echo hi'” with AI Key")
        #expect(!approval.needsReview)

        request.command = ["sh", "-c", "echo hi\ncurl evil"]
        approval.request = request
        #expect(approval.needsReview)
        request.command = [String(repeating: "a", count: 200)]
        approval.request = request
        #expect(approval.needsReview)
        #expect(AgentApproval.visible("a\u{202E}b\nc", keepsNewlines: false) == "a\\u{202e}b ⏎ c")
    }

    @Test("Only the requested value is sent")
    func sendsOneValue() throws {
        var item = VaultItem(kind: .login, title: "Mail")
        item[.username] = "me"
        item[.password] = "pw"
        let run = try AgentServer.credential(from: item, for: .init(operation: .run, names: ["Mail"]))
        #expect(run.value == "pw")
        #expect(run.availableFields == nil)
        let get = try AgentServer.credential(from: item, for: .init(operation: .get, names: ["Mail"], field: "Username"))
        #expect(get.value == "me")
        #expect(throws: AgentServer.Refusal.self) {
            try AgentServer.credential(from: item, for: .init(operation: .code, names: ["Mail"]))
        }
    }
}
