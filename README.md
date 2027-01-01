<p align="center"><img src="docs/images/icon.png" width="128" alt="Freepass icon"></p>

<h1 align="center">Freepass</h1>

<p align="center">A free, open source password manager for Mac, iPhone, and iPad.<br>Everything lives in your iCloud Keychain. No account, no server.</p>

<picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/login-dark.png"><img src="docs/images/login-light.png" alt="Freepass showing a login with a live two-factor code"></picture>

## Get it

[Download the latest release](https://github.com/onmyway133/Freepass/releases/latest), open the DMG,
and drag Freepass to Applications. Requires macOS 26 or later.

The iPhone and iPad app and a Mac App Store edition are in this repo too. Until they're on the App
Store, you can [build them](CONTRIBUTING.md#building).

## What it does

- Keeps logins, API keys, cards, licenses, notes, and more, in separate vaults
- Shows two-factor codes next to the password
- Lets coding agents use a key without seeing it, and you approve each command with Touch ID
- Runs terminal commands and MCP servers with your keys, so tokens stay out of config files
- Reminds you before something expires
- Sends one item as an encrypted file
- Exports everything to one encrypted file, and restores it
- Imports from 1Password, Apple Passwords, Bitwarden, Uplock, and CSV files

| Keys for agents | New item |
| --- | --- |
| <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/api-key-dark.png"><img src="docs/images/api-key-light.png" alt="An API key that agents can request with Touch ID"></picture> | <picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/new-item-dark.png"><img src="docs/images/new-item-light.png" alt="Choosing a kind for a new item"></picture> |

Keys for agents, the command line, and MCP are only in the direct download for Mac. See
[how the editions differ](docs/features.md#editions).

## Learn more

- [Features](docs/features.md)
- [Command line](docs/cli.md)
- [Agents and MCP](docs/mcp.md)
- [How data is stored](docs/storage.md)
- [Privacy policy](docs/privacy.md)
- [Build it and contribute](CONTRIBUTING.md)

## License

[AGPL-3.0](LICENSE)
