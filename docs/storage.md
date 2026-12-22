# How data is stored

Each item is a JSON payload in its own keychain entry (`kSecClassGenericPassword`) in the data
protection keychain:

- marked `kSecAttrSynchronizable`, so iCloud Keychain syncs it end to end encrypted
- marked `kSecAttrAccessibleWhenUnlocked`
- under the service `com.onmyway133.Freepass.item`

Folders and vaults are entries of their own (`com.onmyway133.Freepass.folder` and
`com.onmyway133.Freepass.vault`). Tags are strings on each item; a tag made from the New menu
before any item has it gets a small entry under `com.onmyway133.Freepass.tag` so it can show in
the sidebar.

The app is sandboxed, uses the hardened runtime, and has no network entitlement.

Updates use [Sparkle](https://sparkle-project.org), whose separate downloader service fetches the
list of versions and new versions from GitHub. It never gets anything from your vault, and every
update must carry a valid signature before it's opened. You can turn automatic checks off in
Settings > About.
