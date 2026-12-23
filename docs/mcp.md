# Agents and MCP

Freepass ships its MCP server inside the app, so there is nothing extra to install. Point your
agent at the bundled binary:

```sh
claude mcp add freepass -- /Applications/Freepass.app/Contents/Helpers/freepass mcp
```

Settings > Agents shows the same command with the right path for your copy of the app. For other
MCP clients, use `/Applications/Freepass.app/Contents/Helpers/freepass mcp` as the server command.

The server has two tools:

- `list_credentials` returns names, env variable names, and expiry dates. No secrets.
- `get_credential` returns one secret, after you approve it with Touch ID. If the item has
  two-factor set up, `fields.oneTimeCode` holds the current code. The setup key never leaves the app.

## How a request works

1. The agent calls `get_credential` and says why it needs the key.
2. The MCP server asks the running Freepass app over a local socket that only your user can open.
   It never reads the keychain itself.
3. Freepass shows a Touch ID prompt with who is asking, for which item, and why.
4. If you approve, the secret goes back to the agent. Every request lands in the access log in
   Settings > Agents.

Only items with **Allow agent access** turned on are visible. Expired credentials are refused,
and Sandbox mode data is never shared. Freepass has to be running. It can stay locked, because every
`get_credential` asks for Touch ID anyway.

## Command line

The same binary works in a terminal, and can start other MCP servers with their tokens so you don't
keep them in `mcp.json`. See [Command line](cli.md).
