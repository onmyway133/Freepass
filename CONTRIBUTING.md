# Contributing to Freepass

Thanks for helping. Freepass holds people's passwords, so changes are reviewed with security first.

## Reporting a bug

Open an [issue](https://github.com/onmyway133/Freepass/issues) with:

- your macOS or iOS version and Freepass version (Settings > About)
- the steps to reproduce it
- what you expected, and what happened

Leave real passwords, keys, and names out of the report. If you need a screenshot, switch to
Sandbox mode first (the theater masks in the vault rail), so it only shows sample data. Freepass
hides its windows from screenshots by default; you can turn that off in Settings > Security.

## Reporting a security problem

Please don't open a public issue. Use
[Report a vulnerability](https://github.com/onmyway133/Freepass/security/advisories/new) so only
the maintainer sees it.

## Proposing changes

- Small fixes: open a pull request.
- Bigger changes (new item kinds, storage format, agent protocol): open an issue first so we can
  agree on the approach.

## Building

You need Xcode 27.2 or later on macOS 26 or later. Xcode fetches the one dependency,
[SFSafeSymbols](https://github.com/SFSafeSymbols/SFSafeSymbols).

```sh
git clone https://github.com/onmyway133/Freepass
cd Freepass
```

You don't need an Apple developer account. Build with ad hoc signing and the local entitlements:

```sh
xcodebuild -project Freepass.xcodeproj -scheme Freepass -derivedDataPath build \
  CODE_SIGN_IDENTITY=- CODE_SIGN_STYLE=Manual DEVELOPMENT_TEAM= \
  CODE_SIGN_ENTITLEMENTS=Support/FreepassLocal.entitlements build
```

That build keeps the vault in your local login keychain. iCloud Keychain sync, passkeys,
and agent access don't work in it, because they need the entitlements of the official signing team.

The project has three apps:

| Scheme | What it builds |
| --- | --- |
| `Freepass` | The direct download for Mac, with updates, the command line tool, and agent access |
| `FreepassAppStore` | The Mac App Store edition, without those three |
| `FreepassMobile` | The iPhone and iPad app |

Each app also embeds `FreepassAutoFill`, the extension that creates and uses passkeys. Keep its build
number the same as the App Store editions.

All three products are named Freepass, so give each scheme its own `-derivedDataPath`. The iOS app
builds for the simulator without signing:

```sh
xcodebuild -project Freepass.xcodeproj -scheme FreepassMobile -derivedDataPath build/ios \
  -destination 'generic/platform=iOS Simulator' build
```

To try the Mac app with sample data and no unlock prompt:

```sh
build/Build/Products/Debug/Freepass.app/Contents/MacOS/Freepass -FreepassDemo YES
```

## Testing

```sh
xcodebuild -project Freepass.xcodeproj -scheme Freepass -derivedDataPath build \
  CODE_SIGNING_ALLOWED=NO test
```

Tests use Swift Testing and cover logic, not views.

For UI changes, `tools/snap.sh` renders every page in light and dark mode into
`/tmp/Freepass-shots`. It needs the build above and no extra permission, but leaves out Liquid
Glass. `tools/screenshots.sh` photographs the real window instead, and is how the README images are
made. It needs Screen Recording permission for your terminal.

## Where things are

| Path | What's there |
| --- | --- |
| `FreepassVault/` | Items, passkeys, and the keychain, shared by every app and the AutoFill extension |
| `FreepassAutoFill/` | The extension that creates and uses passkeys |
| `FreepassCore/Models/` | Item history, vaults, folders, one-time codes, shared by every app |
| `FreepassCore/Services/` | The vault store, locking, sharing, import, backup, reminders, shared by every app |
| `Freepass/` | The Mac interface, used by both Mac apps |
| `FreepassMobile/` | The iPhone and iPad interface |
| `Standalone/` | Updates and agent requests, only in the direct download |
| `freepass-cli/` | The bundled command line tool and MCP server |
| `Shared/` | The protocol between the app and the command line tool |
| `FreepassTests/` | Tests |

The emoji in the iOS app are Microsoft's Fluent Emoji (MIT). To add one, put its name in
`tools/fluent-emoji.txt` and run `node tools/fluent-emoji.mjs`.

[How data is stored](docs/storage.md) and [Agents and MCP](docs/mcp.md) explain the parts that
matter most for security.

Working with a coding agent? Point it at this file and the `docs` folder. They have the build and
test commands and the rules it should follow. Read what it wrote before you open a pull request.

## Pull requests

- One change per pull request.
- Follow the style of the surrounding code: Swift 6, SwiftUI, 4 spaces.
- Start every Swift file with the copyright header the others have, and add no other comments. Put
  what people need to know in `docs`.
- Build all three apps when you change `FreepassCore` or `FreepassVault`.
- Add a test for any logic you add (parsing, expiry rules, generators).
- Include light and dark screenshots for UI changes.
- Never log, print, or send secret values. The app has no network access, and it stays that way.
  In the direct download, only Sparkle's separate
  downloader service goes online, to fetch updates.
- Don't change the storage format without a way to read existing items.

## License

By sending a pull request, you agree that your contribution is licensed under the
[AGPL-3.0](LICENSE), the same license as the rest of Freepass.
