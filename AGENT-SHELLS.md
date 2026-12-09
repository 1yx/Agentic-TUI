# Agent Shells

Which shell each AI agent runs its commands in on this machine, and how the three are kept
identical. The login shell is fish; the agents ignore that and pick their own shell, so the
fish PATH policy has to be handed to them explicitly.

## Who runs what

| Agent | Shell for tool commands | Startup files it reads | Why |
|-------|-------------------------|------------------------|-----|
| pi | `/bin/bash -c` — non-login, non-interactive | none | It inherits the whole environment of the process that launched it: a fish terminal. |
| Codex | `/bin/bash -lc` — login bash (macOS bash 3.2) | `/etc/profile`, then `~/.bash_profile` → `~/.profile` + `~/.config/shell/agent-env.sh` | Hardcoded; ignores `chsh` (openai/codex issue #3916). |
| Claude Code | `/bin/zsh -l` — login zsh | `/etc/zprofile`, then `~/.zprofile` → `~/.config/shell/agent-env.sh` | Hardcoded; ignores `chsh`. |

## The problem

macOS login shells run `path_helper` from `/etc/profile` and `/etc/zprofile`. It rebuilds
`PATH` from `/etc/paths` and `/etc/paths.d` with the **system directories first** and the
inherited `PATH` appended. Without intervention the three agents therefore diverged:

- **Codex** reached the Homebrew tools only after the system ones: `git`, `jq`, `curl`,
  `python3` resolved to the `/usr/bin` versions although fish uses Homebrew's.
- **Claude Code** had coreutils, gnu-which and gnu-indent `gnubin` prepended in
  `~/.zprofile`, so `ls`, `date`, `stat`, `timeout`, `which` were GNU there and BSD in
  fish, pi and Codex.
- **pi** already matched fish, by construction.

## The policy

One file is the single source of truth: `shell/.config/shell/agent-env.sh` (POSIX sh,
stow package `shell`, linked at `~/.config/shell/agent-env.sh`). It mirrors the `PATH` an
interactive fish builds from `fish/.config/fish/config.fish` and `conf.d/`:

1. Order, front to back: npm guard shim → fnm → pnpm (`PNPM_HOME/bin`, `PNPM_HOME`) →
   rbenv shims → `~/.local/bin` (uv) → bun → Homebrew kegs and apps → `/opt/homebrew/bin`,
   `/opt/homebrew/sbin` → whatever the parent process provided.
2. Bare names stay the macOS BSD tools: **no gnubin**. GNU tools are called by their
   `g`-prefix — `gsed`, `gawk`, `gdate`, `gstat`, `gtimeout`, `greadlink`, `gxargs`, …
3. `~/.zprofile` (package `zsh`) and `~/.bash_profile` (package `bash`) do nothing but
   source that file, after `~/.profile` in the bash case. Change the PATH policy in one
   place; `config.fish` and `agent-env.sh` must stay in step.

Because every line in `agent-env.sh` prepends, the result lands in front of whatever
`path_helper` produced, in the intended order.

### Exceptions and limits

- Claude Code launched through `cld` (`fish/.config/fish/functions/cld.fish`) gets gnubin
  prepended for that one process by design: the opt-in GNU shadow of the local
  `gnu-toolchain` spec. Plain `claude` follows the policy above.
- pi's environment is whatever launched it. From a fish terminal it matches; started by
  Codex or Claude Code it inherits *their* environment instead.
- fnm's multishell directory is per process (`~/.local/state/fnm_multishells/<pid>_<time>`);
  the paths differ between shells, the `node` they resolve to does not.
- `fish_add_path` entries that point at directories the repo does not manage (for example
  `~/.antigravity/antigravity/bin`) are not mirrored; add them to `agent-env.sh` if an agent
  needs them.

## Verify

```bash
# the PATH of each agent shell (compare front to back)
/bin/bash -lc 'echo $PATH' | tr ':' '\n'      # Codex
/bin/zsh  -lc 'echo $PATH' | tr ':' '\n'      # Claude Code
echo $PATH | tr ':' '\n'                       # fish, and therefore pi

# no gnubin anywhere
for s in bash zsh; do /bin/$s -lc 'echo $PATH' | tr ':' '\n' | rg -c gnubin || echo 0; done   # 0, 0

# the same binary for every tool (resolve symlinks: fnm's multishell dir carries each shell's PID)
for t in git jq python3 date sed awk timeout node pnpm gsed; do
  printf '%-8s fish=%s bash=%s zsh=%s\n' $t \
    "$(greadlink -f "$(command -v $t)")" "$(greadlink -f "$(/bin/bash -lc "command -v $t")")" "$(greadlink -f "$(/bin/zsh -lc "command -v $t")")"
done
```

Expected: three identical columns. `date`, `sed`, `awk`, `git`, `curl`, `python3` are the
system binaries unless Homebrew ships a different one and fish resolves to it too; the
`g`-prefixed names resolve to Homebrew.

## Where the rules live

| File | Role |
|------|------|
| `fish/.config/fish/config.fish`, `conf.d/10-darwin.fish`, `conf.d/tools-*.fish` | The policy itself, for the login shell |
| `shell/.config/shell/agent-env.sh` | The same policy in POSIX sh, for login bash and zsh |
| `bash/.bash_profile` | Read by Codex's `bash -lc`; sources `~/.profile` and the policy |
| `zsh/.zprofile` | Read by Claude Code's `zsh -l`; sources the policy |
| `pi/.pi/agent/AGENTS.md`, `claude/.claude/CLAUDE.md` | Tell the agents to use `g`-prefixed GNU tools |
