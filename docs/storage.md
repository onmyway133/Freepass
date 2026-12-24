# How data is stored

Each item is a JSON payload in its own keychain entry (`kSecClassGenericPassword`) in the data
protection keychain:

- marked `kSecAttrSynchronizable`, so iCloud Keychain syncs it end to end encrypted
- marked `kSecAttrAccessibleWhenUnlocked`
- under the service `com.onmyway133.Freepass.item`

Folders and vaults are entries of their own (`com.onmyway133.Freepass.folder` and
`com.onmyway133.Freepass.vault`). Tags are strings on each item; a tag made from the New menu
or given a color gets a small entry under `com.onmyway133.Freepass.tag` with its name and color.

Earlier versions of an item are one entry per item under `com.onmyway133.Freepass.history`, with the
item's ID as the account. They're separate so that an older app, which doesn't know about them, can't
drop them when it saves the item. They sync and are encrypted like the item itself.

A backup from File > Export All Data is one JSON envelope with the format name, the PBKDF2 round count, a
random salt, and the AES-256-GCM sealed data. Everything else, including counts and the export date,
is inside the sealed part. The unencrypted data never touches the disk.

The Mac apps are sandboxed, can only read or write files you pick, use the hardened runtime, and have
no network entitlement. Every edition uses the same keychain group, so they share one vault.

On iPhone and iPad, a copied secret is marked as local to the device and expires after the time you
choose in Settings.

Updates in the direct download use [Sparkle](https://sparkle-project.org), whose separate downloader service fetches the
list of versions and new versions from GitHub. It never gets anything from your vault, and every
update must carry a valid signature before it's opened. You can turn automatic checks off in
Settings > About.
