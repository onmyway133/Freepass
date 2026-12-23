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
      freepass run <name>... -- <command>    Run a command with credentials as env variables
      freepass get <name> [--field <field>]  Print one secret (name = title or env variable)
      freepass code <name>                   Print the current two-factor code
      freepass mcp                           Run as an MCP server over stdio
      freepass ping                          Check that Freepass is running

    Options:
      --purpose <text>   Why you need it; shown in the Touch ID prompt
      --no-masking       run: don't hide secrets in the output (for interactive programs)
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
var masksOutput = true
if let index = arguments.firstIndex(of: "--no-masking"),
   !(arguments.firstIndex(of: "--").map { $0 < index } ?? false) {
    masksOutput = false
    arguments.remove(at: index)
}

func attempt<Value>(_ work: () throws -> Value) -> Value {
    do {
        return try work()
    } catch {
        fail("\(error)")
    }
}

guard let command = arguments.first else {
    print(usage)
    exit(0)
}
let rest = Array(arguments.dropFirst())
let client = AgentClient(purpose: purpose)

switch command {
case "list":
    let items = attempt { try client.list() }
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
    let destination: AgentProtocol.Request.Destination = isatty(STDOUT_FILENO) == 1 ? .terminal : .program
    print(attempt { try client.read(name, field: field, to: destination) }.value)

case "code":
    guard let name = rest.first else { fail("code needs a name\n\n\(usage)", code: 64) }
    print(attempt { try client.code(name) })

case "run":
    guard let separator = rest.firstIndex(of: "--") else { fail("run needs -- before the command\n\n\(usage)", code: 64) }
    let names = Array(rest[..<separator])
    let commandLine = Array(rest[(separator + 1)...])
    guard !names.isEmpty, !commandLine.isEmpty else { fail("run needs names and a command", code: 64) }
    let secrets = attempt { try client.secrets(for: names, toRun: commandLine, masksOutput: masksOutput) }
    if masksOutput {
        do {
            let outcome = try CommandRunner(command: commandLine, secrets: secrets).run(.stream)
            exit(outcome.status)
        } catch {
            fail("\(error)", code: 127)
        }
    }
    for (variable, value) in secrets { setenv(variable, value, 1) }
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
