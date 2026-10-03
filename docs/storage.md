# How data is stored

Each item is a JSON payload in its own keychain entry (`kSecClassGenericPassword`) in the data
protection keychain:

- marked `kSecAttrSynchronizable`, so iCloud Keychain syncs it end to end encrypted
- marked `kSecAttrAccessibleWhenUnlocked`
- under the service `com.onmyway133.Freepass.item`

Folders and vaults are entries of their own (`com.onmyway133.Freepass.folder` and
`com.onmyway133.Freepass.vault`).

The app is sandboxed, uses the hardened runtime, and has no network entitlement.
