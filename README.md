# intossh-marketplace

A personal [Claude Code](https://www.claude.com/product/claude-code) plugin
marketplace — a place to collect and share plugins and skills. New plugins get
added under `plugins/` and listed in `.claude-plugin/marketplace.json`.

## Plugins

### codex-oppose

Gets an adversarial second opinion from OpenAI Codex on your work. Claude
implements, and a second, independent engineer — OpenAI Codex, running locally —
critiques the result and proposes its own alternative for discussion. Two models
with different blind spots catch more than one. It is built to slot into Claude
Code [Agent Teams](https://code.claude.com/docs/en/agent-teams), where one
teammate owns the "opponent" role. See
[`plugins/codex-oppose/README.md`](plugins/codex-oppose/README.md).

## What's in here

```
.
├── .claude-plugin/
│   └── marketplace.json         # marketplace catalog (lists every plugin)
├── plugins/
│   └── codex-oppose/            # one folder per plugin; add more here
│       ├── .claude-plugin/
│       │   └── plugin.json      # plugin manifest
│       ├── skills/
│       │   └── codex-oppose/
│       │       ├── SKILL.md     # instructions Claude reads
│       │       └── scripts/
│       │           └── codex-oppose.sh
│       └── README.md            # plugin-specific docs
└── README.md                    # this file
```

## Install

In a Claude Code session:

```
/plugin marketplace add intossh/cc-marketplace
/plugin install codex-oppose@intossh-marketplace
```

The first command registers this marketplace; the second installs a plugin from
it. The marketplace name (`intossh-marketplace`) comes from the `name` field in
`marketplace.json`; each plugin is installed as `<plugin-name>@intossh-marketplace`.

To update later, push changes here and have users run:

```
/plugin marketplace update intossh-marketplace
```

## Prerequisites

The plugin drives the **Codex CLI**, which must be installed and authenticated
on each user's machine. On Arch Linux:

```bash
sudo pacman -S openai-codex ripgrep git
codex          # first run: sign in with a ChatGPT account
codex --version
```

On other systems, install Codex via your package manager or `npm install -g @openai/codex`,
then run `codex` once to authenticate. See the
[Codex CLI docs](https://developers.openai.com/codex/cli).

## How it's used

Once installed, the skill is available as `/codex-oppose:codex-oppose` and, more
usefully, Claude invokes it on its own when a non-trivial piece of work is
finished and an independent review would help. See
[`plugins/codex-oppose/README.md`](plugins/codex-oppose/README.md) for details on
the `--context` / `--spec` flags, the Agent Teams wiring, and how the opponent's
output is structured.

## Adding another plugin

1. Create `plugins/<new-plugin>/.claude-plugin/plugin.json` (name, version,
   description, author).
2. Put its components under `plugins/<new-plugin>/` — `skills/`, `commands/`,
   `agents/`, `hooks/` as needed (all at the plugin root, never inside
   `.claude-plugin/`).
3. Add an entry to the `plugins` array in `.claude-plugin/marketplace.json`
   pointing at `./plugins/<new-plugin>`.
4. Commit and push. Users pick it up with
   `/plugin marketplace update intossh-marketplace` and install it via
   `/plugin install <new-plugin>@intossh-marketplace`.

## Security note

Only install plugins from sources you trust — and that includes a plugin shared
by a colleague. Before enabling, read the bundled files, especially
`scripts/codex-oppose.sh`, and confirm they do what they claim. This plugin's
script is plain, auditable Bash; it invokes `codex exec` in read-only sandbox
mode and makes no other network calls of its own.

## License

MIT. See individual plugin directories for their `LICENSE` if present.
