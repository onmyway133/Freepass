# Agents and MCP

Freepass ships its MCP server inside the app, so there is nothing extra to install. Point your
agent at the bundled binary:

```sh
claude mcp add freepass -- /Applications/Freepass.app/Contents/Helpers/freepass mcp
```

Settings > Agents shows the same command with the right path for your copy of the app. For other
MCP clients, use `/Applications/Freepass.app/Contents/Helpers/freepass mcp` as the server command.

The server has these tools:

- `list_credentials` returns names, env variable names, and expiry dates. No secrets.
- `run_with_credentials` runs a command with secrets in its environment, after you approve it with
  Touch ID. The agent gets the exit code and output, with the secrets hidden.
- `get_credential` returns the secret itself. It's off by default. See
  [Letting agents read values](#letting-agents-read-values).

## How a request works

1. The agent calls `run_with_credentials` with the names, the command, and why it needs them.
2. The MCP server asks the running Freepass app over a local socket that only your user can open.
   Each side checks that the other is signed by the Freepass team. The server never reads the
   keychain itself.
3. Freepass shows who is asking, the command, which items, and why. You approve with Touch ID. A long
   command, or one with several lines, opens in a window first so you can read all of it.
4. The MCP server runs the command and hides the secrets in its output. Every request lands in the
   access log in Settings > Agents.

Only items with **Allow agent access** turned on are visible. Expired credentials are refused, and
Sandbox mode data is never shared. Freepass has to be running. It can stay locked, because every
request for a secret asks for Touch ID anyway. A request you don't answer in 2 minutes is refused.

The command doesn't use a shell, and stops after 120 seconds unless the agent asks for more, up to 10
minutes. The agent gets the last 64 KB of output.

## Letting agents read values

A secret that an agent reads becomes part of the conversation. It's sent to the model provider, and
the agent may save it on your Mac in plain text. Claude Code, for example, keeps its sessions in
`~/.claude/projects`.

If you need it anyway, turn on **Let agents read secret values** in Settings > Agents, then reconnect
the agent. You still approve each request.

## What this doesn't protect against

A command you approve can do anything with the secrets it gets, including sending them somewhere or
printing them in a form Freepass doesn't recognize. Hiding output prevents accidents, not a hostile
command. Read the command before you approve it, and give keys an expiry date and as few permissions
as you can.

`run_with_credentials` runs outside your agent's own shell sandbox and command rules, so the
Touch ID prompt is your check on it.

## Command line

The same binary works in a terminal, and can start other MCP servers with their tokens so you don't
keep them in `mcp.json`. See [Command line](cli.md).
