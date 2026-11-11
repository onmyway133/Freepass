<p align="center"><img src="docs/images/icon.png" width="128" alt="Freepass icon"></p>

# Freepass

An open-source password and credential manager for macOS. Everything lives in your iCloud Keychain:
no account, no server.

![Freepass showing a software license in the Work vault](docs/images/all-vaults.png)

## Features

- **Every kind of secret.** Logins, API keys, cards, software licenses, bank accounts, notes,
  identities, documents, memberships, servers, and Wi-Fi, plus your own fields.
- **Vaults.** Personal, Work, and Family on a rail.
- **Expiry reminders.** See what's expired or due soon, and get a notification before it lapses.
- **Two-factor codes.** Paste a setup key, an `otpauth://` link, or a QR code screenshot, and
  copy the current code from the item or the list.
- **Send one item.** Share a single item as a passphrase-encrypted file through AirDrop,
  Messages, or Mail. The other person opens it in Freepass.
- **Touch ID.** Unlock with Touch ID or your Mac password. Locks itself when idle or asleep.
- **Safe clipboard.** Copied secrets skip clipboard history and clear after 30 seconds.
- **Agents, with your OK.** Claude Code and other MCP clients can ask for the keys you share.
  Each request shows a Touch ID prompt.
- **Sandbox mode.** Switch to sample data from the vault rail, and back.

| Unlock | Credit card |
| --- | --- |
| ![Lock screen](docs/images/lock.png) | ![Credit card detail](docs/images/card.png) |

Requires macOS 26.

## Docs

- [Agents and MCP](docs/mcp.md)
- [Features in detail](docs/features.md)
- [How data is stored](docs/storage.md)
- [Building and contributing](CONTRIBUTING.md)

## License

[AGPL-3.0](LICENSE). By Khoa Pham.
