//
//  main.swift
//  freepass
//
//  Copyright © 2026 Khoa Pham.
//

import Darwin
import Foundation

let usage = """
    Usage:
      freepass list                          List credentials shared with agents (no secrets)
      freepass get <name> [--field <field>]  Print one secret (name = title or env variable)
      freepass code <name>                   Print the current two-factor code
      freepass run <name>... -- <command>    Run a command with credentials as env variables
      freepass mcp                           Run as an MCP server over stdio
      freepass ping                          Check that Freepass is running

    Options:
      --purpose <text>   Why you need it; shown in the Touch ID prompt
    """

func fail(_ message: String, code: Int32 = 1) -> Never {
    FileHandle.standardError.write(Data("freepass: \(message)\n".utf8))
    exit(code)
}

var arguments = Array(CommandLine.arguments.dropFirst())
var purpose: String?
if let index = arguments.firstIndex(of: "--purpose"), index + 1 < arguments.count,
   !(arguments.firstIndex(of: "--").map { $0 < index } ?? false) {
    purpose = arguments[index + 1]
    arguments.removeSubrange(index...index + 1)
}

guard let command = arguments.first else {
    print(usage)
    exit(0)
}
let rest = Array(arguments.dropFirst())
let client = AgentClient(purpose: purpose)

switch command {
case "list":
    let items = (try? client.list()) ?? []
    if items.isEmpty {
        print("No credentials are shared with agents. Turn on “Allow agent access” on an item in Freepass.")
    }
    for item in items {
        var line = item.title
        if let env = item.envVariable { line += "  (\(env))" }
        if item.isExpired { line += "  [expired]" }
        else if let date = item.expiresAt { line += "  expires \(date.formatted(date: .abbreviated, time: .omitted))" }
        print(line)
    }

case "get":
    guard let name = rest.first else { fail("get needs a name\n\n\(usage)", code: 64) }
    var field: String?
    if let index = rest.firstIndex(of: "--field"), index + 1 < rest.count {
        field = rest[index + 1]
    }
    let credential = client.get([name])[0]
    if let field {
        guard let value = credential.fields[field] else { fail("\"\(credential.title)\" has no field \"\(field)\"") }
        print(value)
    } else {
        print(credential.value)
    }

case "code":
    guard let name = rest.first else { fail("code needs a name\n\n\(usage)", code: 64) }
    let credential = client.get([name])[0]
    guard let code = credential.fields["oneTimeCode"] else {
        fail("\"\(credential.title)\" has no two-factor code set up")
    }
    print(code)

case "run":
    guard let separator = rest.firstIndex(of: "--") else { fail("run needs -- before the command\n\n\(usage)", code: 64) }
    let names = Array(rest[..<separator])
    let commandLine = Array(rest[(separator + 1)...])
    guard !names.isEmpty, !commandLine.isEmpty else { fail("run needs names and a command", code: 64) }
    let credentials = client.get(names)
    for (name, credential) in zip(names, credentials) {
        let variable = credential.envVariable ?? name
        guard variable.range(of: #"^[A-Za-z_][A-Za-z0-9_]*$"#, options: .regularExpression) != nil else {
            fail("\"\(variable)\" is not a valid environment variable name")
        }
        setenv(variable, credential.value, 1)
    }
    var argv = commandLine.map { strdup($0) } + [nil]
    execvp(commandLine[0], &argv)
    fail("could not run \(commandLine[0]): \(String(cString: strerror(errno)))", code: 127)

case "mcp":
    MCPServer(client: client).run()

case "ping":
    print(client.ping() ? "Freepass is running." : "Freepass is not running.")

case "-h", "--help", "help":
    print(usage)

default:
    fail("unknown command \"\(command)\"\n\n\(usage)", code: 64)
}
