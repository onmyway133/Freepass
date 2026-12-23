//
//  AgentApproval.swift
//  Freepass
//
//  Copyright © 2026 Khoa Pham.
//

import Foundation

nonisolated struct AgentApproval: Sendable {
    static let inlineCommandLimit = 140
    static let purposeLimit = 120

    var client: String
    var items: [String]
    var request: AgentProtocol.Request

    var command: String? {
        guard request.operation == .run, let command = request.command else { return nil }
        return command.map(Self.quoted).joined(separator: " ")
    }

    var needsReview: Bool {
        guard let command else { return false }
        return command.count > Self.inlineCommandLimit || command.contains(where: \.isNewline)
    }

    var purpose: String? {
        guard let purpose = request.purpose else { return nil }
        let text = Self.visible(purpose, keepsNewlines: false)
        return text.isEmpty ? nil : String(text.prefix(Self.purposeLimit))
    }

    var reason: String {
        let names = Self.visible(items.joined(separator: ", "), keepsNewlines: false)
        var text: String
        switch request.operation {
        case .run:
            let subject = needsReview ? "the command you reviewed" : "“\(Self.visible(command ?? "", keepsNewlines: false))”"
            text = "let \(client) run \(subject) with \(names)"
            if request.masksOutput != true { text += ". Secrets in its output won't be hidden" }
        case .code:
            text = "give \(client) the two-factor code for \(names)"
        default:
            let field = request.field.map { "“\(Self.visible($0, keepsNewlines: false))” of " } ?? "the secret value of "
            text = "show \(client) \(field)\(names)"
            if request.destination != .terminal { text += ". It may be saved in the conversation" }
        }
        if let purpose { text += ". Reason given: \(purpose)" }
        return text
    }

    static func quoted(_ argument: String) -> String {
        let safe = argument.unicodeScalars.allSatisfy {
            $0.isASCII && ($0.properties.isAlphabetic || $0.properties.numericType != nil || "-_./:=@%+,".unicodeScalars.contains($0))
        }
        if safe, !argument.isEmpty { return argument }
        return "'" + argument.replacing("'", with: "'\\''") + "'"
    }

    static func visible(_ text: String, keepsNewlines: Bool) -> String {
        var result = ""
        for scalar in text.unicodeScalars {
            switch scalar.properties.generalCategory {
            case .control where scalar == "\n":
                result += keepsNewlines ? "\n" : " ⏎ "
            case .control where scalar == "\t":
                result += " "
            case .control, .format, .lineSeparator, .paragraphSeparator, .privateUse, .unassigned:
                result += "\\u{\(String(scalar.value, radix: 16))}"
            default:
                result.unicodeScalars.append(scalar)
            }
        }
        return result
    }
}
