# Features

## Editions

| | Direct download | Mac App Store | iPhone and iPad |
| --- | --- | --- | --- |
| Items, vaults, two-factor codes, generator | Yes | Yes | Yes |
| Import, export, restore, sending an item | Yes | Yes | Yes |
| iCloud Keychain sync between them | Yes | Yes | Yes |
| Passkeys for apps and websites | Yes | Yes | Yes |
| Agents, command line, MCP | Yes | No | No |
| Updates | In the app | App Store | App Store |

The App Store doesn't allow the bundled command line tool, because it runs other programs. Items
that allow agent access keep that setting when you edit them in another edition.

The rest of this page describes the Mac app. On iPhone, the tabs are Vault, Codes, Generator,
Settings, and Search. On iPad, the same places are in a sidebar. To add a two-factor code there,
scan the QR code with the camera or pick a photo of it. The iOS app locks after you leave it for
the time you choose, and covers its content in the app switcher.

## Item kinds

Logins, API credentials, credit cards, software licenses, bank accounts, secure notes,
identities, documents (passports, IDs), memberships, servers, and Wi-Fi. Long forms are grouped
into sections, and any item can have custom fields.

Every item also has a **Secure Note**. It stays hidden like a password until you reveal it, and
copying it follows the same clipboard rules as any other secret.

A software license holds the key plus extra keys, license type, version, publisher, registered
email, order number, purchase date, price, seats, and when updates end.

## Passkeys

Freepass can create passkeys and sign in with them, in any app or browser that uses the system's
AutoFill. Turn it on in Settings (under Security on the Mac). When a site offers to save a
passkey, choose Freepass. It asks for Face ID, Touch ID, or your passcode every time.

A new passkey joins the login that has the same site and username. If there isn't one, Freepass
makes a new login for it. The login's page lists its passkeys, and you can delete them there.
Deleting a login deletes its passkeys too.

Passkeys sync like your items and are part of encrypted backups. They aren't part of an item you
send to someone. AutoFill covers passkeys only: copy passwords and two-factor codes from the app.

## Vaults

Keep Personal, Work, and Family apart. Switch vaults from the rail on the left (⌘1 to ⌘9, ⌘0 for
all). Drag an item onto a vault to move it. One unlock opens every vault.

## Folders, tags, favorites, search

Make a folder or a tag from the toolbar's New menu. In the item editor, **Add Tag** lists every
tag: click to turn them on or off, or type a new name and press Return. Drag items onto a folder,
a tag, or Favorites in the sidebar.

Right-click a folder or tag in the sidebar to edit or delete it. Editing changes its name and color.
Renaming or deleting a tag changes every item that has it.

Search covers titles, usernames, websites, tags, and notes, including the Secure Note on any
item. It never searches passwords, keys, or other secret fields.

## Expiry and reminders

Put an expiry date on any item; a card's MM/YY fills it in. The sidebar's **Expiry** section
lists what has expired, what's due in the next 30 days, and what comes later. Freepass sends a
notification a week before (change it in Settings > Reminders) and on the day. Notifications show
the item name and kind, never a secret.

## History

When you change an item's title, fields, notes, or expiry date, Freepass keeps the version before it,
up to the last 20. Choose History in the item's toolbar (on iPhone and iPad, in its More menu) to see
what was different, copy an old value, or restore a version. A restore can be undone the same way,
because the version it replaces goes into the history. Folder, vault, tags, and favorite aren't part
of it.

Old passwords stay in the history until you clear it or delete the item. Backups and sent items don't
include it. Versions 1.0.4 and earlier don't record history, and deleting an item there leaves its
history in the keychain.

## Two-factor codes

Add a **Verification Code** to a login and paste the setup key, an `otpauth://totp` link, or a
screenshot of the QR code (the QR button reads it from the clipboard; you can also drop an image
on the field). The item then shows the current code with a countdown, and the list's quick
actions can copy it. The sidebar's **Two-Factor** row lists every item with a code. Codes follow
RFC 6238: SHA-1, SHA-256, or SHA-512, 6 to 8 digits, any period. Counter-based (HOTP) codes
aren't supported.

## Sending an item

Freepass can't share a live item the way the Passwords app shares groups, because Apple has no
public API for that. Instead, **Send Encrypted Copy** (in the detail toolbar and the item's context
menu) seals one item into a `.freepass` file with a passphrase. Freepass suggests a five-word
passphrase; tell it to the other person in person or by phone, not in the same message as the
file. Then share the file through AirDrop, Messages, Mail, or anything else in the share menu.

The other person double-clicks the file, or uses File > Open Shared Item (⌘O), enters the
passphrase, and checks the item in the editor before saving it. It arrives as a new item in their
current vault. Folders, favorites, and agent access stay behind.

The file is AES-256-GCM, with the key derived from the passphrase by PBKDF2-SHA256 (600,000
rounds, random salt). A wrong passphrase or a changed file won't open. The copy you sent doesn't
change when you edit the original, and there's no way to take it back, so change the password if
it went to the wrong person.

## Importing

Choose File > Import from Another App (⇧⌘I) and pick a file you exported from:

| App | Format | What comes over |
| --- | --- | --- |
| 1Password | `.1pux` | Every item kind, custom fields, tags, favorites, two-factor codes |
| Bitwarden | `.json` or `.zip`, not encrypted | Every item kind, custom fields, folders, favorites, two-factor codes |
| Uplock | `.zip`, or `.csv` | Every item type, custom fields, folders |
| Apple Passwords | `.csv` | Logins, notes, two-factor codes |
| Other apps and browsers | `.csv` with a header row and a password column | Logins. Unknown columns become hidden custom fields |

You see what will be added, and choose the vault, before anything is saved. Several 1Password
vaults become folders. Archived items get an "Archived" tag. Items already in the vault are skipped,
so importing the same file twice is safe.

From Uplock, pick ZIP if you can. Its CSV doesn't say which items are archived, how many files are
attached, or which custom fields are secret, so Freepass hides the ones it doesn't recognize. It also names fields in the
language Uplock runs in, and Freepass only knows the English names, so others become hidden custom
fields. Neither format says which items are favorites.

Passkeys, attached files, and old passwords aren't imported. The file is read in memory and never
copied, but the export itself isn't encrypted, so delete it when you're done.

## Exporting everything

Choose File > Export All Data to save every vault, item, folder, and tag to one encrypted
`.freepassbackup` file. Freepass asks for Touch ID or your Mac password each time, then where to
save it. Favorites, agent access, colors, and dates are included. App settings and item history aren't.

Freepass suggests a five-word passphrase, and you can type your own. Keep it somewhere other than
Freepass: without it nobody can open the file, and Freepass can't recover it. The file uses the same
encryption as a sent item.

If something in the keychain can't be read, the export screen says how many entries are left out.
Export is off in Sandbox mode, and agents and the command line tool can't start one.

## Restoring a backup

Choose File > Restore from Backup, or double-click a `.freepassbackup` file, and enter its passphrase.
You see what will be added before anything is saved.

Restoring only adds what's missing. An item that's already in Freepass stays as it is, even if the
backup has a different version, and the review shows how many were kept. A folder with the same name
in the same vault is reused. Restoring the same file twice adds nothing new.

An item you deleted after the backup comes back. Restore is off in Sandbox mode.

## Clipboard

Copied secrets are marked `org.nspasteboard.ConcealedType` and `TransientType` (plus
`AutoGeneratedType` for generated passwords), so clipboard history apps skip them. They stay off
Universal Clipboard and are cleared after 30 seconds by default.

## Locking

Unlock with Touch ID or your Mac password. Freepass locks after a few idle minutes, when the Mac
sleeps, and when the screen locks. Locking drops every decrypted value from memory. Windows are
left out of screenshots, recordings, and screen sharing by default.

## Password generator

Random, passphrase, or PIN, from the system's secure random source.

## Sandbox mode

Click the theater masks at the bottom of the vault rail to swap in made-up data, and click it
again to go back to your vaults. Sandbox mode saves nothing, schedules no reminders, and agents never
see it.
