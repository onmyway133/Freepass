# Contributing to Freepass

Thanks for helping. Freepass holds people's passwords, so changes are reviewed with security first.

## Reporting a bug

Open an issue with:

- your macOS version and Freepass version (Settings > About)
- the steps to reproduce it
- what you expected, and what happened

**Security issues:** please don't open a public issue. Contact the author privately first.

## Proposing changes

- Small fixes: open a pull request.
- Bigger changes (new item kinds, storage format, agent protocol): open an issue first so we can
  agree on the approach.

Pull request rules:

- One change per pull request.
- Follow the style of the surrounding code: Swift 6, SwiftUI, `Features/<Feature>/` and
  `Library/<Kind>/`, a file header on every Swift file.
- Add a Swift Testing test for any logic you add (parsing, expiry rules, generators).
- Never log, print, or send secret values anywhere. Freepass has no network access, and it stays that way.

## License

By sending a pull request, you agree that your contribution is licensed under the
[AGPL-3.0](LICENSE), the same license as the rest of Freepass.

## Building

Requirements: Xcode 27.2 or later on macOS 26 or later.

```sh
git clone https://github.com/onmyway133/Freepass
cd Freepass
open Freepass.xcodeproj
```

iCloud Keychain sync and agent access need the app to be signed with a team that owns the
`com.onmyway133.Freepass` keychain group and app group. To build without that team, sign ad hoc
with the local entitlements:

```sh
xcodebuild -project Freepass.xcodeproj -scheme Freepass -derivedDataPath build \
  CODE_SIGN_IDENTITY=- CODE_SIGN_STYLE=Manual DEVELOPMENT_TEAM= \
  CODE_SIGN_ENTITLEMENTS=Support/FreepassLocal.entitlements build
```

That build keeps the vault in your local login keychain without sync. Agent access is not
available in it.

Tests:

```sh
xcodebuild -project Freepass.xcodeproj -scheme FreepassTests -derivedDataPath build \
  CODE_SIGNING_ALLOWED=NO test
```

Any build can switch to Sandbox mode (sample data) from the vault rail. Debug builds can also open it at launch:
`Freepass.app/Contents/MacOS/Freepass -FreepassDemo YES`. `tools/snap.sh` renders every page in
light and dark mode from that sample vault.
