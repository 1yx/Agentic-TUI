# Agentic-TUI

Agent-native dotfiles for a high-performance TUI development OS on macOS.

## Purpose

This repo manages config for:

- `rex` (terminal + multiplexer; keybindings in `rex/.config/rex/init.lua`)
- `fish`
- `zsh`
- `helix`
- `yazi`
- `lazygit`
- `git`
- `starship`
- `worktrunk`
- `uv`
- `claude` / `codex` / `gemini` / `pi`
- `npm-guard`
- `bash` / `shell` (login-shell PATH policy for Codex and Claude Code; see [AGENT-SHELLS.md](./AGENT-SHELLS.md))

It uses GNU Stow. Each top-level directory is one stow package; `packages.manifest` is the list.

Rex replaces Ghostty, cmux and tmux. Those three are no longer managed here: their configs are
plain files in `~` owned by the user (`~/.config/ghostty`, `~/.config/cmux`, `~/.tmux.conf`).

## Agent Setup Instructions

> **Fast Track**: If you want to skip all interactive choices and apply the **Recommended Defaults** (SpecKit, Sibling Worktrees, cld.fish), refer the Agent to [**ONESHOT.md**](./ONESHOT.md) instead.

When an AI Agent is invoked to set up this environment, it MUST execute the following steps strictly:

### 1. Pre-flight Checks
- **OS Requirement**: Verify the OS is macOS (`uname -s` == `Darwin`). If not, halt and inform the user.
- **Homebrew**: Verify `brew` is installed (`command -v brew`). If missing, halt and ask the user to install it.
- **Current Shell**: Check the current shell (`echo $SHELL`). If it is not `fish`, inspect and record the user's current shell configuration (e.g., `.zshrc`, `.bashrc` aliases, exports, and paths). The agent must then adapt and recreate these configurations in `fish` syntax during the setup.

### 2. Dependencies Installation
#### Install the required toolchain using Homebrew:
```bash
# Core TUI tools
brew install stow helix yazi lazygit fish starship fd uv

# GNU toolchain (macOS built-ins are BSD; use g-prefixed binaries: gsed, gawk, gdate,
# ggrep, gfind, gxargs, gtar, gwhich, gindent, gtimeout, getopt, etc.)
brew install coreutils gnu-sed gawk findutils gnu-tar grep gnu-which gnu-indent gnu-getopt
```
The `g`-prefixed binaries land in `/opt/homebrew/bin` (already on `PATH` via `config.fish`), so they're available to fish and to any process launched from it (including pi's bash tool, which inherits the exported `PATH`). Bare names (`sed`, `awk`, `date`, ...) intentionally stay the BSD system defaults — no `gnubin` PATH override.

#### Switch to Fish and fix PATH
If the pre-flight check (§1) determined the current shell is **not** fish, the agent **MUST**:
1. Add fish to `/etc/shells`: `echo (brew --prefix)/bin/fish | sudo tee -a /etc/shells`
2. Set fish as default shell: `chsh -s (brew --prefix)/bin/fish`
3. Ensure Homebrew paths are correct in fish. Add to the repo's `fish/.config/fish/config.fish` (not `~/.config/fish/` — Stow will symlink it later):
   ```fish
   # Homebrew
   /opt/homebrew/bin/brew shellenv | source
   ```
   This step is critical because Homebrew-installed tools (helix, yazi, starship, etc.) will not be found in PATH without it.

#### Install spec-driven development tool (choose one)
The agent **MUST** ask the user which spec tool they prefer:

- **OpenSpec** (requires Node.js — ask user for npm/pnpm/yarn):
  ```bash
  <npm|pnpm|yarn> install -g @fission-ai/openspec@latest
  ```
- **SpecKit** (requires Python/uv):
  ```bash
  uv tool install specify-cli --from git+https://github.com/github/spec-kit.git
  ```

#### Install Rex
Rex is the terminal and the multiplexer. Install **Rex for Mac** from https://www.superlogical.com/rex/docs/installation (the app bundles the Rex Server and the `rex` CLI), then:
```bash
rex skill setup    # installs the Rex agent skill and session hooks for Claude Code, Codex, Pi, ...
```
Inside Rex terminals `rex` is on `PATH` through `REX_BIN_DIR`. To reach it from other shells, link it once: `sudo ln -s "$REX_BIN_DIR/rex" /usr/local/bin/rex` (when `REX_BIN_DIR` is unset, the binary is at `~/Library/Application Support/com.superlogical.rex/RexServer/Versions/Current/Rex Server.app/Contents/MacOS/rex`). Without `rex` on `PATH`, `install.sh` skips the `rex` package.

Rex keeps its app settings (font, padding, Option key, theme) in its own preferences, not in `init.lua`. The repo carries them as a list, `rex/.config/rex/app-settings.conf`, applied by `scripts/rex-settings.sh` through Rex's Remote Control (Settings → General → Client Info); see §4. A theme is imported by hand: Settings → Themes → Import Theme reads a Ghostty or iTerm color file.

#### Install worktrunk
```
brew install worktrunk
wt config shell install
```

After installing worktrunk, the agent **MUST** ask the user to choose a worktree directory structure.

The `worktree-path` setting in `~/.config/worktrunk/config.toml` controls where new worktrees are created. Available variables: `{{ main_worktree }}` (repo directory name), `{{ branch }}` (branch name, slashes → dashes).

- **Option A: Sibling/Flat (Recommended)**
  Worktrees are created alongside the main repository (e.g., `~/code/myproject.feature-login`).
  *Best for*: Complete isolation and parallel AI Agent execution.
  *Config*: `worktree-path = "../{{ main_worktree }}.{{ branch }}"`

- **Option B: Nested/Hidden**
  Worktrees are kept within a sub-directory of the main repository (e.g., `~/code/myproject/.worktrees/feature-login`).
  *Best for*: Keeping the project self-contained in one parent folder.
  *Config*: `worktree-path = ".worktrees/{{ branch }}"`

- **Option C: Namespaced**
  All worktrees are collected under a shared `../worktrees/<project>/` directory (e.g., `~/code/worktrees/myproject/feature-login`).
  *Best for*: Multiple repos sharing the same parent directory — keeps parent folder clean.
  *Config*: `worktree-path = "../worktrees/{{ main_worktree }}/{{ branch }}"`

The agent MUST set the user's chosen `worktree-path` in the repo's `worktrunk/.config/worktrunk/config.toml` (not `~/.config/worktrunk/` — Stow will symlink it later).

### 3. Stow Deployment
- **Pre-check & Backup**: Before symlinking, check if any of the following paths exist as real directories/files (not symlinks):
  ```
  ~/.config/fish
  ~/.config/helix
  ~/.config/yazi
  ~/.config/lazygit
  ~/Library/Application Support/lazygit
  ~/.config/starship.toml
  ~/.gitconfig
  ~/.config/git/config
  ~/.config/git/ignore
  ~/.config/worktrunk
  ~/.claude
  ~/Library/Application Support/Claude/claude_desktop_config.json
  ~/.gemini
  ~/.pi/agent/keybindings.json
  ~/.pi/agent/AGENTS.md
  ~/.pi/agent/extensions
  ~/.local/npm-guard
  ~/.config/rex/init.lua
  ~/.config/rex/app-settings.conf
  ~/.config/rex/auto-names.lua
  ~/.config/uv/uv.toml
  ~/.codex/models.json
  ~/.codex/deepseek.config.toml
  ~/.bash_profile
  ~/.config/shell
  ```
  Ghostty, cmux and tmux are no longer stow packages: their configs are plain files in `~`
  (`~/.config/ghostty`, `~/.config/cmux`, `~/.tmux.conf`) owned by the user. Never back up,
  delete or overwrite them.
  For each existing path, apply the following logic:
  1. **`.backup/` exists and is up-to-date**: The user already ran `backup_configs.sh`. Safe to delete the original and proceed.
  2. **`.backup/` exists but is stale**: Halt and alert the user — a previous backup exists but has diverged. Ask the user how to proceed (e.g., overwrite `.backup/`, or skip). After resolving, delete the original config paths that are real directories (not symlinks) so that Stow can create symlinks in their place.
  3. **No `.backup/` exists**: Run `bash backup_configs.sh` from the repo root to create backups in `.backup/`, then delete the original config paths that are real directories (not symlinks) so that Stow can create symlinks in their place.
- **Config Merging**: After backing up, the agent MUST attempt to merge the user's existing configurations for **ALL tools** (e.g., Helix, Yazi, LazyGit, Git, Fish) into the corresponding files **within the cloned repository's directory** (not `~`). The merged configs live in the repo, then Stow creates symlinks from `~` to the repo during deployment.
- **Conflict Resolution**: If a conflict arises during merging (e.g., conflicting keybinds or aliases), the agent MUST NOT make a silent choice. Instead, ask the user an open-ended question to determine the desired behavior for that specific tool's configuration.
- **Keymap Generation**: After merging, the agent MUST regenerate `KEYMAP.md` based on the final merged configurations. During this process, perform a **collision check** across all tools (e.g., ensuring a Helix shortcut doesn't conflict with a global or Rex shortcut). If conflicts are found, notify the user and guide them through a resolution. To inspect each tool's keybindings during collision check:

  ```bash
  # Rex（merged keymap: Rex defaults + rex/.config/rex/init.lua; diagnostics must be empty）
  rex keymap

  # Helix（CLI gives help/tutorial entry; full defaults via tutor / built-in help）
  hx --help
  hx --tutor

  # Yazi（no "print all shortcuts" CLI; project custom keys in repo keymap）
  yazi --help
  sed -n '1,200p' yazi/.config/yazi/keymap.toml

  # Fish（no unified shortcut table; use `bind` in interactive session）
  fish --help
  fish -C bind -C exit

  # LazyGit（help and defaults in-app; keys via help panel）
  lazygit --help
  lazygit --config

  # Starship（no shortcut system; print prompt config）
  STARSHIP_CONFIG="$(pwd)/starship/.config/starship.toml" starship print-config

  # worktrunk（no shortcuts; CLI subcommands）
  wt --help
  ```

  Note: Project custom keybindings are primarily in `helix/.config/helix/config.toml`, `yazi/.config/yazi/keymap.toml` and `rex/.config/rex/init.lua`. Full default keymaps for Helix, Yazi, LazyGit are best viewed via in-app help/tutorial; Rex's complete merged keymap is `rex keymap`.
- **Deployment**: The package set is declared in `packages.manifest` (single source of truth — one record per package, TAB-separated: `<package> <gating-binary> <platform> <backup-paths>`). `install.sh` stows a package iff its `<platform>` matches the host OS **and** its `<gating-binary>` is installed (`command -v`). From the repo root:
  ```bash
  ./install.sh            # dry-run: shows which packages would be stowed/skipped on this host
  ./install.sh --apply    # perform the stows (per-package; a conflict is reported, not fatal)
  ./install.sh --check    # manifest hygiene: report orphan dirs / stale entries
  ```
  If `--apply` reports conflicts on existing real config files, run `bash backup_configs.sh` first (see Pre-check & Backup above) to back them up into `.backup/` and clear the targets, then re-run `--apply`. Note: `zsh` is a real stow package too (it holds `~/.zprofile`) and is included in the manifest.

  **Package-specific notes**:
  - **fish**: `fish_variables` is auto-modified by Fish at runtime (`set -U`). It is NOT tracked in the stow package. The fish package uses file-level symlinks for `config.fish` and `functions/*.fish`, while `fish_variables` remains a standalone local file in `~/.config/fish/`.
  - **claude**: Manages `settings.json`, `keybindings.json`, `commands/`, and `skills/` via stow. Runtime data (`sessions/`, `history.jsonl`, `cache/`, etc.) is not tracked.
  - **pi**: Manages `keybindings.json`, `AGENTS.md`, and `extensions/` (custom extensions like `deny-commands.ts`, and `terminal-title.ts` which titles the tab with the git branch) via stow. The rest of `~/.pi/agent/` (sessions, cache, runtime state) is not tracked.
  - **npm-guard**: PATH shim (`~/.local/npm-guard/npm`) that intercepts `npm` in non-interactive/agent shells and tells the caller to use `pnpm` instead. The shim dir is prepended at the end of fish `config.fish` (after fnm init) so it wins PATH lookup. Interactive fish keeps its own function-level guard (`fish/.config/fish/functions/npm.fish`); both layers share the escape hatch `NPM_ALLOW=1 npm ...` (`command npm` no longer escapes — it resolves through PATH into the shim). Gated on `pnpm` being installed.
  - **rex**: `~/.config/rex/init.lua` (key bindings, key modes, custom actions), `~/.config/rex/app-settings.conf` (the list of Rex app settings that `scripts/rex-settings.sh` applies through Remote Control) and `~/.config/rex/auto-names.lua` (the event script that names sessions after their project; see Session and Tab Names). Everything else about Rex — theme, notifications, remote hosts — is app state in Settings (`cmd+,`) and is deliberately not stowed. After editing `init.lua` run `rex config check`, then `rex config reload`; Rex does not watch the file.
  - **shell**: `~/.config/shell/agent-env.sh`, the fish PATH policy written once in POSIX sh for the login shells that AI agents run commands in (Codex `bash -lc`, Claude Code `zsh -l`). Homebrew ahead of the system paths, bare names stay BSD (no gnubin), GNU tools by their `g`-prefix. Keep it in step with `config.fish`. See `AGENT-SHELLS.md`.
  - **bash**: `~/.bash_profile`, read by Codex's login bash. Sources `~/.profile` and the shared policy above; nothing else.

### 4. Post-setup & Initialization

#### XDG Compatibility
LazyGit on macOS does not use `~/.config/` by default. Fish sets `XDG_CONFIG_HOME` (already in `fish/.config/fish/config.fish`) so LazyGit picks it up:
```fish
set -gx XDG_CONFIG_HOME ~/.config           # LazyGit reads this
```
Git needs **no** override: once `~/.config/git/config` is stowed, git reads it natively as the XDG global config (full load order in Git Identity Setup below). `GIT_CONFIG_GLOBAL` is deliberately **not** set — setting it would make git ignore `~/.gitconfig`, which is where personal identity lives.
Claude hardcodes `~/.claude/` and cannot be changed — the only exception.

#### Git Identity Setup
Personal identity and other sensitive settings are kept **out** of the committed config by relying on git's native multi-file load order — no `skip-worktree` hack, no `[include]` indirection.

**Load order** (git reads each in turn; for any given key, the **last** file wins):

| # | File | Role | Tracked? |
|---|------|------|----------|
| 1 | `/etc/gitconfig` | system | — |
| 2 | `~/.config/git/config` | XDG global — stow-managed → repo `git/.config/git/config`. Generic only: `[alias]`, `[push]`, `[init]`, `[filter "lfs"]`, `[url]`, default `core.editor` | ✅ committed |
| 3 | `~/.gitconfig` | HOME global — **personal / sensitive**: `[user]` name/email/signingkey, `[gpg]`/`[commit]`/`[tag]` signing, `[http]`/`[https]` proxy, your real `core.editor` | ❌ real file at `$HOME`, outside the repo, structurally impossible to commit |
| 4 | `.git/config` | per-repo local | per repo |

Because `~/.gitconfig` (level 3) is read **after** the stowed `~/.config/git/config` (level 2), every personal key overrides the generic default. Example: the repo ships a generic `core.editor`; `~/.gitconfig` can override it with your own, and your value wins.

> **Why not `GIT_CONFIG_GLOBAL`?** Setting it makes git read **only** that one file and **ignore both** `~/.gitconfig` and `~/.config/git/config`. It is therefore **not** exported in `config.fish` — git's native 4-level order is used instead.

If `git config --get user.name` is empty or wrong, the agent **MUST** guide the user to populate `~/.gitconfig` (never a repo file):
1. Create/edit `~/.gitconfig` with the real identity (gpg block optional):
   ```ini
   [user]
     name = <real name>
     email = <real email>
     signingkey = ~/.ssh/id_ed25519.pub
   [core]
     editor = emacsclient -t
   [gpg]
     format = ssh
   [commit]
     gpgsign = true
   [gpg "ssh"]
     allowedSignersFile = ~/.ssh/allowed_signers
   ```
2. Ensure the git package is stowed (`stow -R -v --target="$HOME" git`) so `~/.config/git/config` resolves to the committed generic file.
3. Verify both files are read and the override applies:
   ```bash
   git config --list --show-origin | rg 'user\.|core\.editor'   # source file per key
   git config --get user.name        # real name (from ~/.gitconfig)
   git config --get core.editor      # your editor (overriding repo's hx)
   ```

`~/.gitconfig` is machine-local. `backup_configs.sh` does **not** back it up (the git package's manifest entry is `.config/git`, not `~/.gitconfig`) — back it up yourself, or just recreate it on each machine.

#### Rex App Settings
Rex stores its app settings in `~/Library/Preferences/com.superlogical.rex.plist`, not in `init.lua`, so they are not stowed. The repo lists them in `rex/.config/rex/app-settings.conf` (Option key → Alt, font, line height, cursor, padding, toolbar, tab icons); `scripts/rex-settings.sh` applies each line as `rex -C <client> do client.setting.<name> value=<value>`. It needs Rex running and **Remote Control** on (Settings → General → Client Info) — the one step the agent cannot do; ask the user. Then:
```bash
scripts/rex-settings.sh -n     # dry run: prints the commands
scripts/rex-settings.sh        # apply; prints the Remote Control reminder first and, in an
                               # interactive terminal, waits for Enter (-y skips the wait)
```
If the app still refuses actions the script stops at once with the path to the setting.
Theme, pane style, sidebar position and "Vim motions in list search fields" (kept off, so Ctrl+K deletes to the end of the line in pickers) have no entry in the list (no setting action); set those by hand if the user cares. `app-settings.conf` ends with the plist value each enum writes (`defaults read com.superlogical.rex <key>`), handy when a new setting is added.

#### Session and Tab Names
One session is one project and one tab is one worktree, so both are named for you:
- **Session = project folder.** `rex/.config/rex/auto-names.lua` listens for `terminal.pwd_changed` in every session (`rex do … --all`); when a terminal's directory is under `~/Repositories/<project>/`, the session's label becomes `<project>`. A manual name is overwritten too — rename a session only to something that is not a project. The Quick Terminal's own session is left alone. `config.fish` starts the script in the background from the first interactive shell (one instance for the whole server, restarted by the next shell after a Rex server restart); stop it with `pkill -f 'rex do .*auto-names\.lua'`.
- **Tab = git branch.** Rex shows the terminal title on tabs, in the system UI font — only glyphs macOS can fall back to render there (Material Design U+F0xxx icons do; Powerline, Codicons and Font Awesome ones come out as boxes), so the title uses Material icons. Rex also replaces titles set by the *shell* with its generated "program + directory" title unless Settings → Terminal → Titles → Prefer generated titles is off (`client.setting.terminal.titles.prefer_generated false`, in `app-settings.conf`); titles set by a program such as pi were always shown. `fish_title` (`fish/.config/fish/functions/fish_title.fish`) sets it to `<glyph> <branch>`: U+F062C source-branch in the main checkout, U+F0645 file-tree inside a linked worktree (detected from `git rev-parse --absolute-git-dir` containing `/worktrees/`), the short commit when detached, the bare directory name outside a repository; the running command is appended while one runs (`<glyph> main · hx`). While pi is in front, the `terminal-title.ts` extension (`pi/.pi/agent/extensions/`) sets the same title instead of pi's own `π - <dir>`. Other programs that set their own title (helix, lazygit) show that while they run. Shells and pi sessions started before these files existed keep their old title: run `functions -e fish_title` in such a shell and `/reload` in such a pi session, or reopen them.

#### Agent Shells
The login shell is fish, but Codex runs every tool command through `bash -lc` and Claude Code through `zsh -l`; pi's `bash -c` inherits the fish that launched it. `~/.bash_profile` and `~/.zprofile` both source `~/.config/shell/agent-env.sh` (stow package `shell`), so all three get the same PATH policy. After any PATH change in `config.fish`, mirror it there and verify:
```bash
for t in git jq python3 date timeout node; do printf '%-8s bash=%s zsh=%s\n' $t "$(bash -lc "command -v $t")" "$(zsh -lc "command -v $t")"; done
```
Details and history: [AGENT-SHELLS.md](./AGENT-SHELLS.md).

#### Claude Code Configuration
The agent **MUST** ask the user to choose one of the following provider switching methods:

**Option A: `cld` (built-in fish function)**
The repo includes `fish/.config/fish/functions/cld.fish` — a single fish function with provider argument. All API keys and base URLs are read from Fish universal variables, so `cld.fish` contains no secrets and can be safely committed.
```
cld glm "prompt"    # Use GLM provider
cld kimi            # Use Kimi provider
cld proxy           # Use custom proxy
```
To set up providers, configure the following Fish universal variables (persist across sessions, stored in `~/.config/fish/fish_variables`):
```fish
set -Ux CLD_PROXY_URL https://your-proxy.example.com
set -Ux CLD_PROXY_TOKEN your-proxy-token
set -Ux CLD_GLM_URL https://open.bigmodel.cn/api/anthropic
set -Ux CLD_GLM_TOKEN your-glm-token
set -Ux CLD_KIMI_URL https://api.kimi.com/coding/
set -Ux CLD_KIMI_KEY your-kimi-key
set -Ux CLD_OPENROUTER_URL https://openrouter.ai/api
set -Ux CLD_OPENROUTER_TOKEN your-openrouter-token
```
To add a new provider, add a `case` block in `cld.fish` and set the corresponding `CLD_*_URL` and `CLD_*_TOKEN` universal variables.

**Option B: claude-code-router (`ccr`)**
A proxy router that routes Claude Code requests to different providers by task type. Install and configure:
```bash
pnpm add -g @musistudio/claude-code-router
ccr start           # Starts proxy on 127.0.0.1:3456
ccr code            # Launch claude through router
```
Config at `~/.claude-code-router/config.json`. Supports per-task-type model routing, `/model provider,model` switching inside claude, and `ccr ui` web dashboard.

**Default Permissions**

This repo pre-configures Claude Code permissions in `claude/.claude/settings.json` (symlinked to `~/.claude/settings.json`). The agent **MUST** ask the user to review these permissions and adjust to their comfort level. Key points:
- Auto-allowed: `git`, `pnpm`, `bun`, `node`, `npx`, `uv`, `openspec`, `specify`, `rex`, read-only filesystem commands, `WebSearch`/`WebFetch`, MCP tools.
- Always denied (requires human confirmation): `git push`, `npm`, `sed`.
- To modify: edit `permissions.allow` or `permissions.deny` arrays in `claude/.claude/settings.json`.

**Keybindings**

`claude/.claude/keybindings.json` (symlinked to `~/.claude/keybindings.json`) defines custom keybindings for Claude Code. Current custom bindings:
- `Ctrl+J` → `chat:newline` (insert newline, same as Shift+Enter)

To add or modify keybindings, edit `claude/.claude/keybindings.json`. See `/doctor` to validate.

#### Spec-Driven Development
The spec tool was installed in §2. Here is the workflow for each:

**OpenSpec** workflow uses Claude Code skills (slash commands): `/opsx:propose` → specs → design → tasks → `/opsx:apply` → implement → `/opsx:archive`. Initialize with `openspec init --tools claude`. Changes are stored in `openspec/changes/<name>/`.

**SpecKit** workflow uses Claude Code skills (slash commands): `/speckit.specify` → `/speckit.clarify` → `/speckit.plan` → `/speckit.tasks` → `/speckit.implement`. Initialize with `specify init <project_name>`. Spec artifacts are stored in `.spe-kit/` directory. Configuration at `.spe-kit/constitution.md`.

#### Change Lifecycle (worktrunk + Rex)
There is no wrapper CLI: drive the spec tool's slash commands directly and keep each change in a worktree.

1. `wt switch -c <name>` — a worktree for the change (path template in `worktrunk/.config/worktrunk/config.toml`).
2. Optionally give the worktree its own Rex session: `rex new "<repo> · <name>" -c "$PWD"`. The sidebar lists sessions, and Rex restores them with full history after a restart. A session is named after its project automatically (see Session and Tab Names).
3. Run the spec tool's commands (`/opsx:propose` … `/opsx:archive`, or the SpecKit equivalents) and commit as you go.
4. Push, then `wt remove`; close the Rex session with `rex kill <session>` if you opened one.

Agents working inside Rex terminals use the Rex skill installed by `rex skill setup` (`rex split`, `rex run`, `rex capture`, `rex send`; the current guide is `rex __internal skill`). Claude Code and Pi report their status to Rex automatically (tab dots, Dock badge, system notifications) — no manual progress reporting, no notify hook.

### 5. Smoke Tests
Run the following commands from the project root to verify each tool's configuration:

```bash
# Rex（config check must exit 0 with no error or warning lines; keymap diagnostics must be empty）
REX_CONFIG="$(pwd)/rex/.config/rex/init.lua" rex config check
rex keymap --json | jq -e '.diagnostics | length == 0' >/dev/null
bash -n scripts/rex-settings.sh
scripts/rex-settings.sh -n >/dev/null        # needs Rex running; prints only

# Stow（confirm command is available）
stow --version

# Selective stow orchestrator (manifest = source of truth for the package set)
bash -n install.sh
bash -n backup_configs.sh
./install.sh --check      # manifest hygiene: orphan dirs / stale entries
./install.sh             # dry-run: shows packages selected for this host

# Helix（load project config explicitly）
hx --config "$(pwd)/helix/.config/helix/config.toml" --health

# Yazi（no standalone validate subcommand; smoke test with custom config dir）
YAZI_CONFIG_HOME="$(pwd)/yazi/.config/yazi" yazi --debug

# Fish（syntax check）
fish -n fish/.config/fish/config.fish
fish -n fish/.config/fish/functions/*.fish

# LazyGit（no standalone lint subcommand; load project config for smoke test）
lazygit --use-config-file "$(pwd)/lazygit/.config/lazygit/config.yml" --debug

# Starship（load project config explicitly）
STARSHIP_CONFIG="$(pwd)/starship/.config/starship.toml" starship explain

# worktrunk（point XDG_CONFIG_HOME to project config）
XDG_CONFIG_HOME="$(pwd)/worktrunk/.config" wt config show >/dev/null

# Git（parse project-local git config）
git config --file "$(pwd)/git/.config/git/config" --list >/dev/null

# Claude settings / keybindings
jq empty claude/.claude/settings.json
jq empty claude/.claude/keybindings.json

# uv（confirm available and verify config loads）
uv --version
cat uv/.config/uv/uv.toml

# pi（agent keybindings + extensions）
jq empty pi/.pi/agent/keybindings.json
test -f pi/.pi/agent/extensions/deny-commands.ts
test -f pi/.pi/agent/extensions/terminal-title.ts

# npm-guard（shim executable + fish PATH prepend present）
test -x npm-guard/.local/npm-guard/npm
rg -q "npm-guard" fish/.config/fish/config.fish
```

Notes:
- `yazi --debug` and `lazygit --debug` will enter interactive mode; the goal is to confirm no config parse errors on startup.
- `wt config show` reads `XDG_CONFIG_HOME/worktrunk/config.toml`, hence the override above.

### 6. Launch & Explore
Setup is complete. The agent **MUST** now guide the user to:
1. Open **Rex**.
2. `cd` into this project directory.
3. Start a Claude session inside Rex using `cld *` or `claude`.
4. Ask Claude about any tool's shortcuts, keybindings, or configuration details (e.g. "show me helix keymap", "what does ⌘D do in Rex", "explain the change lifecycle").
5. Request modifications to fit the user's own preferences — Claude will edit the stow packages and restow as needed.
6. Before pushing to a remote repository, remind the user to protect sensitive data (API keys, tokens, secrets). Prefer keeping secrets **outside the repo** (see how git identity lives in `~/.gitconfig`, a real file at `$HOME` that cannot be committed, in Git Identity Setup above). For secrets that must live in a tracked file, fall back to `git update-index --skip-worktree <file>` to prevent accidental commits.

#### Keymap & Shortcut Viewing
Remind the user that `KEYMAP.md` in the project root is the single-page cheatsheet for all tool keybindings and custom overrides. If the user has any questions about shortcuts or keybindings (e.g. "what does ⌘D do in Rex", "show me helix keymap"), they can ask the agent at any time.
