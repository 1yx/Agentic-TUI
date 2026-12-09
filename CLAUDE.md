# Agentic-TUI — Agent-Native TUI Design Specification

> This document serves as a reference for project maintainers' AI Agent (e.g., Claude) instructions and design. For new user setup, see `AGENTS.md`.

## Stow Packages

This repository is managed using GNU Stow. Each top-level directory is one stow package:

`claude` `codex` `fish` `gemini` `git` `helix` `lazygit` `npm-guard` `pi` `rex` `shell` `bash` `starship` `uv` `worktrunk` `yazi` `zsh`

`packages.manifest` is the authoritative list (package, gating binary, platform, backup paths). Ghostty, cmux and tmux are not managed: their configs are plain files in `~` owned by the user.

After modifying any package, restow the corresponding package:
```bash
stow -R -v --target="$HOME" <package>
```

Detailed deployment process and directory structure can be found in `AGENTS.md`.

---

## Hierarchical Mapping (Rex concepts → Semantics)

Rex is both the terminal and the multiplexer. Its CLI (`rex`) uses different words from its UI for the layers below the window; both are given.

```
Window   → Project                (macOS window, ⌘⇧N)
Session  → Git Worktree / Branch  (sidebar entry; survives restarts with full history)
Tab      → Task Zone              (CLI: rex window; ⌘T to create, ⌘1-9 / ⌃Tab to navigate)
Pane     → Tool                   (CLI: rex block; ⌘D right split, ⌘⇧D down split, ⌥⌘+arrows to focus)
```

| Rex concept | CLI term | Semantics | Example |
|-------------|----------|-----------|---------|
| Window | — | Project | `myapp` |
| Session | `rex session` | worktree / branch | `myapp · main`, `myapp · feat/auth` |
| Tab | `rex window` | task zone | editor / agent / files |
| Pane | `rex block` | one tool | `claude`, `hx`, `yazi`, `lazygit` |

There is no fixed layout: build one ad hoc with splits, or let the agent open tabs and panes through the Rex skill. Sessions are kept by the Rex Server; when the app or the server restarts, every session, tab and pane comes back, and programs resume when they support the Program Resume Protocol (Claude Code through the hook `rex skill setup` installs; Pi after 1.6.1) or a resume rule in `init.lua`.

Names follow the same model: a session is named after the `~/Repositories/<project>` folder its terminals are in (`rex/.config/rex/auto-names.lua`, an event script `config.fish` keeps running), and a tab shows the git branch of its terminal (`fish_title`).

### Rex CLI Cheat Sheet

```bash
# Config
rex config check                 # validate ~/.config/rex/init.lua without applying it
rex config reload                # apply init.lua (Rex does not watch the file)
rex keymap                       # what each key does: Rex defaults + init.lua

# Sessions (REX_BLOCK identifies the pane you run this from; commands default to your session)
rex ls                           # list sessions
rex new NAME -c DIR --json       # new session with one tab; returns .session_id and .block_ids
rex session rename NAME
rex kill SESSION                 # close a session and everything in it

# Tabs and panes
rex window new NAME -c DIR -- CMD                 # new tab running CMD (omit -- CMD for a shell)
rex split -b BLOCK --split=right --ratio 35 --label NAME --focus=false --json -- CMD
rex run -c DIR --label NAME --keep-open -- CMD    # new tab; keep the output after CMD exits
rex focus TAB; rex window rename TAB NAME; rex zoom BLOCK --on|--off
rex move BLOCK right OTHER --ratio 30; rex swap A B

# Inspect and drive
rex capture -b BLOCK --trim                        # screen + scrollback
rex send -b BLOCK 'cmd'; rex send-key -b BLOCK enter
rex block call -b BLOCK process                    # is the program running, last exit status
rex wait BLOCK --for 30s

# Apps (client actions; Remote Control must be on in Settings → General)
rex client ls; rex -C CLIENT do session.select session_id=SESSION
```

The Rex skill installed by `rex skill setup` carries the authoritative, version-matched guide: `rex __internal skill`.

---

## Command System (Spec Tools)

```bash
# Specification-Driven Development — OpenSpec (Claude Code skills)
/opsx:propose "desc" # Planning: generate proposal → specs → design → tasks
/opsx:continue       # Progressive planning for each artifact
/opsx:ff             # Fast-forward: generate all planning artifacts (non-interactive)
/opsx:apply          # Execution: implement according to tasks.md
/opsx:archive        # Archival: merge specs, archive changes folder

# Specification-Driven Development — SpecKit (Claude Code skills)
/speckit.specify     # Requirement analysis: describe needs starting from constitution
/speckit.clarify     # Clarification: AI asks questions to complete requirement details
/speckit.plan        # Planning: generate technical solution
/speckit.tasks       # Decomposition: generate task list
/speckit.implement   # Execution: implement according to task list
```

### Change Lifecycle

There is no wrapper CLI around the spec tools; their slash commands and `wt` are used directly.

```
wt switch -c <branch>          ← isolated worktree (worktrunk)
    ↓                            (optionally: rex new "<repo> · <branch>" -c "$PWD")
  ┌─ OpenSpec ──────────────┐  ┌─ SpecKit ───────────────────┐
  │ /opsx:propose "desc"     │  │ /speckit.specify → clarify  │
  │ proposal → specs         │  │ constitution → Requirements  │
  │ → design → tasks         │  │ → /speckit.plan → tasks     │
  └──────────────────────────┘  └────────────────────────────┘
    ↓
  ┌─ OpenSpec ─┐  ┌─ SpecKit ──────────────┐
  │ /opsx:apply│  │ /speckit.implement      │
  └────────────┘  └────────────────────────┘
    ↓                          (commits as you go; Claude Code reports status to Rex)
  ┌─ OpenSpec ──────┐  ┌─ SpecKit ──────────────┐
  │ /opsx:archive   │  │ (direct commit + push)  │
  │ specs merged    │  └────────────────────────┘
  └──────────────────┘
    ↓
git push  →  wt remove  →  rex kill <session> (if one was opened)
```

### OpenSpec Directory Structure

```
openspec/
  config.yaml                # Project configuration (schema / context / rules)
  changes/
    <change-name>/
      proposal.md            # Why and what is changing
      specs/
        <domain>/spec.md     # Requirements + Scenarios (Given/When/Then)
      design.md              # Technical design
      tasks.md               # Implementation checklist
    archive/
      <date>-<change-name>/  # Archived changes
specs/                       # Source of truth for system behavior, merged from changes
```

### OpenSpec Configuration: `openspec/config.yaml`

```yaml
schema: spec-driven

context: |
  Agentic-TUI: Rex + Helix + claude + Yazi + LazyGit + Fish + Starship + Stow
  Hierarchy: Window(Project) → Session(worktree/branch) → Tab(Task Zone) → Pane(Tool)
  Layout: ad hoc (Rex splits); no fixed layout
  Worktree Management: worktrunk (wt switch/remove/merge)
  Status Reporting: Rex Program Activity (automatic; installed by `rex skill setup`)
  Editor: Helix, Version Control: LazyGit, File Manager: Yazi, Shell: Fish

rules:
  proposal:
    - Evaluate impact on the existing Rex sessions and tabs
    - Specify which tools are involved
  specs:
    - Use Given/When/Then format for scenarios
    - Distinguish between human operations and Agent automatic operations
  design:
    - List fish functions / config files requiring modification
    - Reference actual `rex` CLI commands if involved
  tasks:
    - Each task should not exceed 2 hours
    - Annotate which tool executes each task (editor / agent / files)
```

### SpecKit Directory Structure

```
.spe-kit/
  constitution.md            # Project principles (starting point for all requirements)
  specify.md                 # Requirements document
  clarify.md                 # Clarification records
  plan.md                    # Technical design
  tasks.md                   # Task checklist
```

---

## Rex — Claude Behavior Rules

- The Rex skill is installed (`rex skill setup`, also Settings → Integrations → Coding Agents). Use the `rex` CLI to open tabs, split panes, read a terminal (`rex capture`) and send input. Never script the app's interface or talk to the server socket directly.
- Status reporting is automatic: Claude Code and Pi report working / blocked / done through the hook Rex installed; tabs show dots, the Dock icon badges, macOS notifications fire. Do not add manual progress or notify hooks.
- Session restore is Rex's job. Do not restart the Rex server or kill sessions unless asked, and never close the session you are running in without telling the user first.
- Rename a session only when asked (`rex session rename`).
- `~/.config/rex/init.lua` is stow-managed from `rex/.config/rex/init.lua`: edit the repo file, run `rex config check`, then `rex config reload`. A line that fails validation is skipped; a Lua syntax error keeps the previous good load.
- App settings (font, theme, padding, Option key) live in Rex's preferences, not in `init.lua`. The repo's list is `rex/.config/rex/app-settings.conf`, applied by `scripts/rex-settings.sh` through Remote Control; never write `~/Library/Preferences/com.superlogical.rex.plist` by hand.

---

## Status Perception Mechanism

### Dual-Layer Perception: Rex Macro + Starship Micro

```
                    ┌─────────────────────────────────┐
                    │        Rex sidebar (Macro)        │
                    │  · Sessions and tabs              │
                    │  · Activity dots / unread marks    │
                    │  · Dock badge, notifications      │
                    └─────────────────────────────────┘
                              ↕ Complementary
                    ┌─────────────────────────────────┐
                    │     Starship prompt (Micro)       │
                    │  · Current git branch             │
                    │  · dirty / staged / ahead/behind  │
                    │  · Language runtime version       │
                    │  · Directory visual identity      │
                    └─────────────────────────────────┘
```

Perceive context via the prompt without switching panes; perceive global activity via the sidebar (`Cmd+/`) and the activity sidebar (`Cmd+.`) without switching sessions.

| Mechanism | Description |
|-----------|-------------|
| Program Activity | Programs report working / blocked / error / done; tabs show dots and progress pies (Settings → Notifications → Program Activity) |
| Unread marks | `Alt+Cmd+U` marks a tab unread for later; blocked tabs animate |
| Notifications | macOS notification when a program reports while Rex is in the background; the Dock badge counts unseen tabs |
| Titles | Tabs are named after the running program and its directory (Settings → Terminal → Titles → Prefer generated titles) |

### Rex Shortcuts

The defaults worth knowing; the full merged keymap is `rex keymap`, the cheatsheet is `KEYMAP.md`.

```
⇧⌘P          Command Palette (search every action)
⌘,           Settings
⌘N / ⇧⌘K     New session / session picker (custom)
⌘T           New tab; ⌃Tab / ⇧⌘[ ] switch; ⌘1-9 go to tab
⌘D / ⇧⌘D     Split pane right / down
⌥⌘ + Arrows   Focus pane;  ⌥⇧⌘ + Arrows move pane
⇧⌘Enter      Zoom pane;  ⌥⌘Enter float pane
⇧⌘T          Reopen the last closed pane
⇧⌘C          Copy mode (keyboard selection)
⌘K           Clear terminal (custom; replaces the session picker)
Ctrl+Space    tmux-style prefix (custom, see rex/.config/rex/init.lua)
```

---

## Tool Interoperability

### User Habits: Emacs-Style Cursor Control

Ctrl+A/E/B/F/N/P work across the stack without conflict. Helix insert mode is configured in `helix/.config/helix/config.toml`. Fish / claude / Rex / Yazi / LazyGit support these natively or do not use these combinations.

### Integration Key Points

Interactions already defined in configuration files:

| Integration | Config File | Effect |
|-------------|-------------|--------|
| Yazi → Helix | `yazi/.config/yazi/keymap.toml` | Press `e` to open file in Helix |
| Helix → LazyGit | `helix/.config/helix/config.toml` | `Ctrl+G` to open LazyGit |
| LazyGit → Helix | `lazygit/.config/lazygit/config.yml` | Press `e` to open diff in Helix |
| Fish Environment | `fish/.config/fish/config.fish` | EDITOR/GIT_EDITOR/VISUAL all point to hx |
| Starship prompt | `starship/.config/starship.toml` | git branch + dirty flag + language env |
| worktrunk Path | `worktrunk/.config/worktrunk/config.toml` | worktree path template |
| Rex keys | `rex/.config/rex/init.lua` | tmux-style prefix keys on top of the Rex defaults |
| Rex app settings | `rex/.config/rex/app-settings.conf` → `scripts/rex-settings.sh` | Font, Option → Alt, padding, toolbar, tab icons; applied through Remote Control because Rex keeps app settings in its own plist |
| Session names | `rex/.config/rex/auto-names.lua` (started by `config.fish`) | A session is labeled after the `~/Repositories/<project>` folder its terminals cd into |
| Tab names | `fish/.config/fish/functions/fish_title.fish`, `pi/.pi/agent/extensions/terminal-title.ts` | The tab shows the git branch of its terminal (OSC title), set by the shell and, while pi runs, by the extension |
| Claude Code → Rex | `claude/.claude/settings.json` | SessionStart hook installed by `rex skill setup`; `Bash(rex:*)` allowed |
| Agent shells | `shell/.config/shell/agent-env.sh`, `bash/.bash_profile`, `zsh/.zprofile` | Codex (`bash -lc`) and Claude Code (`zsh -l`) get fish's PATH policy; see AGENT-SHELLS.md |
| Stow Deployment | dotfiles package | Unified management of symlinks in HOME |

---

## Parallel Development

Leverage worktrunk + Rex sessions + OpenSpec for multi-threaded development:

```bash
# One worktree (and optionally one Rex session) per change
wt switch -c feature/login;      rex new "myapp · feature/login" -c "$PWD"
wt switch -c feature/payment;    rex new "myapp · feature/payment" -c "$PWD"

# Run the spec tools independently in each session's agent pane
# session 1: /opsx:propose "Implement login system"
# session 2: /opsx:propose "Implement payment module"

# Each agent executes /opsx:apply independently; Claude Code reports progress to Rex.
# Watch the activity sidebar (Cmd+.) and switch to review when a tab is done.
```
