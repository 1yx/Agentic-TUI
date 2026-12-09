# POSIX sh. The PATH policy of fish/.config/fish (config.fish, conf.d/10-darwin.fish and the
# tools-*.fish initializers), written once for the login shells that AI agents run their
# commands in:
#   Codex       -> bash -lc  -> ~/.bash_profile -> this file
#   Claude Code -> zsh  -l   -> ~/.zprofile     -> this file
# pi needs nothing: its bash tool inherits the environment of the fish that launched it.
#
# Policy: the same entries in the same order as an interactive fish. Homebrew ahead of the
# macOS system paths, bare names stay BSD (no gnubin), GNU tools by their g- prefix.
# macOS login shells run path_helper first, which puts the system paths in front of the
# inherited PATH; every line below prepends, so the last prepended entry ends up first.
# Keep in sync with config.fish. See AGENT-SHELLS.md.

# Homebrew (conf.d/10-darwin.fish): /opt/homebrew/bin and sbin in front of the system paths,
# plus the HOMEBREW_* variables.
eval "$(/opt/homebrew/bin/brew shellenv)"

# Google Cloud SDK (conf.d/10-darwin.fish, when present)
if [ -f "$HOME/tmp/google-cloud-sdk/path.bash.inc" ]; then
  . "$HOME/tmp/google-cloud-sdk/path.bash.inc"
fi

# Homebrew kegs and apps (conf.d/10-darwin.fish)
[ -d /opt/homebrew/opt/mysql-client/bin ] && PATH="/opt/homebrew/opt/mysql-client/bin:$PATH"
[ -d /opt/homebrew/opt/postgresql@17/bin ] && PATH="/opt/homebrew/opt/postgresql@17/bin:$PATH"
[ -d /Applications/Obsidian.app/Contents/MacOS ] && PATH="/Applications/Obsidian.app/Contents/MacOS:$PATH"

# bun and uv (config.fish)
[ -d "$HOME/.bun/bin" ] && PATH="$HOME/.bun/bin:$PATH"
[ -d "$HOME/.local/bin" ] && PATH="$HOME/.local/bin:$PATH"

# rbenv shims (conf.d/tools-30-rbenv.fish)
[ -d "$HOME/.rbenv/shims" ] && PATH="$HOME/.rbenv/shims:$PATH"

# pnpm (config.fish)
PNPM_HOME="$HOME/Library/pnpm"
PATH="$PNPM_HOME/bin:$PNPM_HOME:$PATH"
export PNPM_HOME

# fnm (conf.d/tools-10-fnm.fish). --shell bash emits POSIX exports that zsh accepts too;
# the default would follow $SHELL, which is fish here, and print fish syntax.
if command -v fnm >/dev/null 2>&1; then
  eval "$(fnm env --shell bash)"
fi

# npm guard shim (config.fish): must precede fnm's bin so `npm` resolves to the shim.
[ -d "$HOME/.local/npm-guard" ] && PATH="$HOME/.local/npm-guard:$PATH"

export PATH
