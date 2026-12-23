# Command line

Freepass comes with a command line tool, `freepass`. Use it to run a command with your API keys, or
to print one secret, without saving secrets in `.env` files, shell profiles, or `mcp.json`.

## Set up

The tool is inside the app, so there is nothing to download. To type `freepass` in any terminal,
link it once:

```sh
sudo mkdir -p /usr/local/bin
sudo ln -sf /Applications/Freepass.app/Contents/Helpers/freepass /usr/local/bin/freepass
```

The link keeps working when Freepass updates. Then open Freepass and check that the tool can reach it:

```sh
freepass ping
# Freepass is running.
```

## Share an item

The tool only sees items you share:

1. Edit an item and turn on **Allow agent access**.
2. For an API Credential, fill in **Environment Variable**, for example `OPENAI_API_KEY`.
3. In Settings > Agents, keep **Allow agent access** on. It's on by default.

## Commands

| Command | What it does |
| --- | --- |
| `freepass list` | Lists shared items with their variable names and expiry dates. No secrets. |
| `freepass run <name>... -- <command>` | Runs a command with secrets in its environment, and hides them from its output |
| `freepass get <name>` | Prints the item's main secret |
| `freepass get <name> --field <field>` | Prints another field of the item |
| `freepass code <name>` | Prints the current two-factor code |
| `freepass mcp` | Runs the [MCP server](mcp.md) |
| `freepass ping` | Checks that Freepass is running |

`<name>` is the item's environment variable or its title. Upper and lower case don't matter. Put
quotes around a title with spaces.

`run`, `get`, and `code` ask you to approve with Touch ID or your Mac password every time. Add
`--purpose` before the command to show a reason in the prompt:

```sh
freepass run OPENAI_API_KEY --purpose "Run the evals" -- npm run eval
```

### Run a command with secrets

```sh
freepass run OPENAI_API_KEY -- npm run eval
freepass run OPENAI_API_KEY GITHUB_TOKEN -- ./deploy.sh
```

The Touch ID prompt shows the command. A long command, or one with several lines, opens in a window
first so you can read all of it.

You approve once for all the names, up to 20. Each secret goes into the item's **Environment
Variable**. If that's empty, the name you typed is used, so it has to be a valid variable name.

To use a variable in the command itself, let a shell inside `run` expand it. Your own shell doesn't
have the value:

```sh
freepass run API_TOKEN -- sh -c 'curl -H "Authorization: Bearer $API_TOKEN" https://api.example.com'
```

Secrets that show up in the output are replaced with `<concealed by Freepass>`. That includes base64,
hex, URL-encoded, and JSON-escaped copies. Secrets shorter than 4 characters aren't hidden.

To hide secrets, `run` reads the command's output before you see it, so the command isn't connected
to your terminal directly. For editors, colored output, and other interactive programs, turn that off:

```sh
freepass run DB_PASSWORD --no-masking -- ./console
```

### Print one value

```sh
freepass get "GitHub"
freepass get "GitHub" --field username
freepass code "GitHub"
```

The main secret is the password, API key, license key, card number, or similar. Notes and identities
don't have one, so they can't be shared this way. Common `--field` names:

| Item | Fields |
| --- | --- |
| Login | `username`, `website`, `oneTimeCode` |
| API Credential | `service`, `clientSecret`, `envVariable`, `website` |
| Server | `hostname`, `port`, `username`, `sshKey` |

For a custom field, use its label. Empty fields aren't returned. `get` prints the secret in your
terminal, so prefer `run` when a command needs it.

`get` only prints to a terminal. Piping it to another program, or using `$(freepass get ...)` in a
script, is refused, because that's also how a coding agent would read it. Use `run` instead, or turn on
**Let agents read secret values** in Settings > Agents. `code` works everywhere, since codes expire.

## Keep tokens out of mcp.json

Many MCP servers read a token from the environment. Start the server through `freepass run`, and the
config file holds only the variable's name:

```json
{
  "mcpServers": {
    "github": {
      "command": "/Applications/Freepass.app/Contents/Helpers/freepass",
      "args": [
        "run", "GITHUB_PERSONAL_ACCESS_TOKEN", "--",
        "npx", "-y", "@modelcontextprotocol/server-github"
      ]
    }
  }
}
```

Save the token as an API Credential with `GITHUB_PERSONAL_ACCESS_TOKEN` as its environment variable.
You approve each time the server starts. Freepass has to be open by then.

The server, and anything it starts, can read the token while it runs. This keeps the token out of
files. It doesn't protect you from an MCP server you don't trust.

## With coding agents

An agent that sees a secret sends it to its model provider, and may save it in a session file on your
Mac. Let it use `freepass run`, or the [MCP server](mcp.md), so it only sees the command's output.

## When something doesn't work

| Message | What to do |
| --- | --- |
| `Freepass is not running` | Open Freepass, and check that Settings > Agents says Listening |
| `No credentials are shared with agents` | Turn on **Allow agent access** on an item |
| `Freepass doesn't hand secret values to agents or other programs` | Use `run`. See [Print one value](#print-one-value). |
| `Freepass only answers its own command line tool` | Restart your agent or MCP server. It still runs the tool from before an update. |
| `isn't a genuine copy of Freepass` | Something else is answering in place of Freepass. Quit it, and open the official app. |
| `No credential named "..." is shared with agents` | Check the name, and turn on **Allow agent access** for the item |
| `"..." has expired` | Renew the item in Freepass. Expired items are refused. |
| `Request was not approved` | The Touch ID prompt was cancelled or failed. Run the command again. |
| `is not a valid environment variable name` | Fill in **Environment Variable** on the item |

Settings > Agents also has a log of every request. The tool needs the official build: agent access
doesn't work in a build signed without the Freepass team.
