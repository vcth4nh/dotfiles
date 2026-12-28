# dotfiles

My macOS, Linux and Windows config, managed with [chezmoi](https://www.chezmoi.io/).

| Target | Source | Managed |
|---|---|---|
| `~/.config/tmux/tmux.conf` | `dot_config/tmux/tmux.conf` | whole file, macOS + Linux |
| `~/.config/ccstatusline/settings.json` | `dot_config/ccstatusline/settings.json` | whole file |
| `~/.claude/settings.json` | `.chezmoitemplates/claude/` | only the keys listed there |
| `~/.codex/config.toml` | `.chezmoitemplates/codex/` | only the keys listed there |
| `~/.gemini/antigravity-cli/settings.json` | `.chezmoitemplates/agy/` | only the keys listed there |
| `~/.config/kitty/` | `dot_config/kitty/` | whole files, macOS only |
| `~/.ssh/config` | `private_dot_ssh/private_config.tmpl` | whole file, macOS + Linux/Windows with the key |
| `~/.ssh/config.d/hosts` | `private_dot_ssh/private_config.d/encrypted_private_hosts.age` | whole file, encrypted, macOS + Linux/Windows with the key |

## Install

```sh
mise use -g chezmoi
chezmoi init --apply vcth4nh
```

Without mise, on macOS or Linux: `sh -c "$(curl -fsLS get.chezmoi.io)" -- -b ~/.local/bin init --apply vcth4nh`

`chezmoi init` asks which [profile](#profiles) this machine gets for Claude Code, Codex and Antigravity CLI (`agy`). To skip the questions, add `--promptChoice "Claude Code profile=bypass" --promptChoice "Codex profile=bypass" --promptChoice "Antigravity CLI profile=bypass"` (or `=hardened`). To switch later, run `chezmoi init --prompt` (the current answers are the defaults), then `chezmoi apply`.

tmux.conf is tested on tmux 3.4 (Ubuntu 24.04), 3.5a (Debian 13) and 3.6a (macOS).

## Profiles

The hardened profiles keep an agent from breaking something by accident; they aren't meant to stop an attacker. Each app has a shared `base` file plus one file per profile, added on top.

Claude Code:

- **hardened** (the default): sessions start in auto mode and shell commands run in the sandbox. A command that has to leave the sandbox goes through auto mode's checks like any other action. On Linux the sandbox needs `bubblewrap` and `socat` (`sudo apt-get install bubblewrap socat`), plus an AppArmor profile for `bwrap` on Ubuntu 24.04 and later ([steps](https://code.claude.com/docs/en/sandboxing#set-up-linux-and-wsl2)). Without them, commands run outside the sandbox, still checked by auto mode. The same happens on native Windows, where Claude Code has no sandbox; WSL2 is set up like Linux.
- **bypass**: sessions start in bypassPermissions mode, without the confirmation dialog, and the sandbox is off. Claude Code refuses this mode when it runs as root or under sudo.

Codex:

- **hardened** (the default): commands run in the `workspace-write` sandbox with no network access. When a command needs more, a reviewer model checks it instead of asking you (`approvals_reviewer = "auto_review"`). If the reviewer refuses, Codex looks for a safer way or asks you.
- **bypass**: no sandbox (`danger-full-access`) and no approval prompts (`approval_policy = "never"`).

Antigravity CLI (`agy`):

- **hardened** (the default): sessions start in `auto` mode (the CLI's default where the OS sandbox is available) with the terminal sandbox on (`enableTerminalSandbox = true`) and `toolPermission = "proceed-in-sandbox"`. Commands run in the sandbox with no network access; commands that need to leave the sandbox are evaluated automatically so safe, reversible ones proceed while irreversible actions ask. Outside `auto` mode (or on accounts where `auto` isn't available), sandboxed commands still proceed and unsandboxed ones ask; on hosts without an OS sandbox (on Windows it needs [11 24H2 with the August 2026 update](https://antigravity.google/docs/cli/sandbox) or later), `agy` falls back to asking before commands without changing the saved settings. Outside-workspace writes and artifact reviews stay at their defaults.
- **bypass**: no sandbox, workspace edits auto-approved (`agentMode = "accept-edits"`), no tool approval prompts (`toolPermission = "always-proceed"`), outside-workspace file access on (`allowNonWorkspaceAccess = true`), and artifact/plan reviews skipped (`artifactReviewPolicy = "always-proceed"`).

## Claude Code, Codex and Antigravity CLI settings

Each app stores machine-local state in its settings file. For Codex, that includes the model, reasoning effort and per-project trust list. Claude keeps its hooks and auto-mode environment there, and Antigravity CLI keeps its model and trusted workspaces. This repo manages only the keys in each app's base and profile files under `.chezmoitemplates/`. `dot_claude/modify_settings.json`, `dot_codex/modify_private_config.toml` and `dot_gemini/antigravity-cli/modify_private_settings.json` merge those keys into the live files and keep everything else.

- A key that holds an object (`env`, `permissions`, `sandbox`, a TOML table) is merged one level deep: the repo sets the entries it lists, and the machine keeps its other entries. Lists and single values are replaced.
- Nothing is removed unless a template explicitly unsets it. For Claude Code and Codex, an entry deleted from the repo or set only by the profile a machine switched away from stays on that machine until you delete it there. Antigravity CLI strips keys that match its system defaults when it normalizes `settings.json` at startup, so `.chezmoitemplates/agy/` uses `null` to unset a key back to `agy`'s default—keeping profile switches clean without fighting startup normalization.
- When the owned entries already match, the file is left byte-for-byte as it is. When one differs, the file is rewritten with its keys sorted.
- To change an owned entry, edit it in `.chezmoitemplates/` and run `chezmoi apply`. A change to it made from inside Claude, Codex or `agy` is reverted at the next apply, and `chezmoi re-add` doesn't work on these three files.
- The [agy terminal title](https://antigravity.google/docs/cli/title/) uses `jq` to show the conversation title, falling back to `Antigravity` when the title is missing or null.

### Plugins

Claude Code and Codex register [agent-plugin-marketplace](https://github.com/vcth4nh/agent-plugin-marketplace) as `vct-agent-plugins`. Claude Code refreshes it automatically. Run `codex plugin marketplace upgrade vct-agent-plugins` after the first apply and whenever you want updates. Until the first fetch, `codex plugin list` reports the marketplace as missing.

[Antigravity CLI](https://antigravity.google/docs/marketplace/) 1.6.0 has no command to register a custom marketplace. Install the plugins you want directly from GitHub on each machine.

```sh
agy plugin install https://github.com/vcth4nh/agent-plugin-marketplace/tree/main/plugins/anti-slop
agy plugin install https://github.com/vcth4nh/agent-plugin-marketplace/tree/main/plugins/public-hygiene
```

## kitty and ssh

kitty is managed on macOS only. ssh is managed on macOS, and on Linux (Ubuntu, Debian, Kali) and Windows once the key below is in place; a machine without the key keeps its own ssh config. The ssh config points at Bitwarden's ssh agent on macOS only; elsewhere ssh uses its default agent and keys (on Windows, the OpenSSH agent service, which Bitwarden's desktop app can also provide).

`~/.ssh/config` holds only the defaults for every host and pulls in `~/.ssh/config.d/*`. The host list itself, `~/.ssh/config.d/hosts`, names internal machines, so the repo stores it encrypted with [age](https://age-encryption.org) through chezmoi's built-in age. The key is `~/.config/chezmoi/key.txt`, which is not in this repo:

- Keep a copy of the key in a password manager. Without it the host list can't be decrypted.
- On a new machine, put the key in `~/.config/chezmoi/key.txt` (mode 600) before `chezmoi init --apply`. The key is three lines of text, so the machine doesn't need the password manager installed: paste it with `mkdir -p ~/.config/chezmoi && cat > ~/.config/chezmoi/key.txt`, or send it from a machine that has it with `ssh newbox 'mkdir -p ~/.config/chezmoi && umask 077 && cat > ~/.config/chezmoi/key.txt' < ~/.config/chezmoi/key.txt`.
- On Windows the key goes in `%USERPROFILE%\.config\chezmoi\key.txt`. After copying it from the password manager, PowerShell can write it: `mkdir -Force $HOME\.config\chezmoi; Get-Clipboard | Set-Content $HOME\.config\chezmoi\key.txt`.
- A machine without the key skips the host list instead of failing to decrypt it.
- To change the hosts, edit `~/.ssh/config.d/hosts` and run `chezmoi add --encrypt ~/.ssh/config.d/hosts`. Keep backups outside `~/.ssh/config.d/`: ssh reads every file in it.

## Day to day

- `chezmoi diff` shows what `chezmoi apply` would change.
- `chezmoi re-add` copies tmux.conf, the ccstatusline settings, kitty.conf or `~/.ssh/config` back into the repo after you change them in place (ccstatusline's TUI rewrites its file).
- `chezmoi update` pulls and applies on the other machines.
