# ~/.config/fish/config.fish
# Platform-agnostic core.
# Platform-specific PATH/env live in conf.d/10-darwin.fish & conf.d/10-linux.fish;
# per-tool integrations live in conf.d/tools-*.fish (all auto-sourced before this file).
# _os is set by conf.d/00-os.fish (verified: conf.d/* run before config.fish).

# Disable the fish greeting.
set -g fish_greeting

# Disable mail check notices.
set -e MAILCHECK

# Local bin (cross-platform).
fish_add_path "$HOME/.local/bin"

# XDG base directories.
set -gx XDG_CONFIG_HOME ~/.config

# Default editors (emacsclient for instant open).
set -gx EDITOR "emacsclient -t"
set -gx VISUAL "emacsclient -t"

# bun (cross-platform layout).
set -gx BUN_INSTALL "$HOME/.bun"
fish_add_path "$BUN_INSTALL/bin"

# DO_NOT_TRACK
set -gx DO_NOT_TRACK 1

# Sync the shell cwd with the last directory visited in Yazi.
function yy
    set tmp (mktemp -t "yazi-cwd.XXXXXX")
    yazi $argv --cwd-file="$tmp"
    if set cwd (command cat -- "$tmp"); and [ -n "$cwd" ]; and [ "$cwd" != "$PWD" ]
        builtin cd -- "$cwd"
    end
    rm -f -- "$tmp"
end

# emacsclient helper.
function e
    if not TERM=xterm-256color emacsclient -n -e "(+ 1 1)" >/dev/null 2>&1
        echo "Starting Emacs daemon..."
        emacs --daemon
    end
    TERM=xterm-256color emacsclient -t $argv
end

# pnpm
switch (uname)
  case Darwin
    set -gx PNPM_HOME "$HOME/Library/pnpm"
  case Linux
    set -gx PNPM_HOME "$HOME/.local/share/pnpm"
end
if not string match -q -- "$PNPM_HOME/bin" $PATH
  set -gx PATH "$PNPM_HOME/bin" $PATH
end
# pnpm end

# npm guard — prepend the shim dir so `npm` resolves to the guard, not to
# fnm/homebrew npm. Must run AFTER conf.d/* (fnm init) to win the PATH lookup;
# covers non-interactive agent shells (bash -c) which load no rc files.
# Escape hatch for the shim: NPM_ALLOW=1 npm ... (see npm-guard package).
if not string match -q -- "$HOME/.local/npm-guard" $PATH
  set -gx PATH "$HOME/.local/npm-guard" $PATH
end

# Rex: name each session after the ~/Repositories project it is in
# (rex/.config/rex/auto-names.lua, listening for terminal.pwd_changed in every session).
# One instance serves the whole server: the pgrep guard keeps every new shell from starting
# another, and the next shell restarts it after a Rex server restart.
if status --is-interactive; and set -q REX_BLOCK; and command -v rex >/dev/null 2>&1
    if not pgrep -f 'rex do .*auto-names\.lua' >/dev/null 2>&1
        nohup rex do "$HOME/.config/rex/auto-names.lua" --all >/dev/null 2>&1 &
        disown
    end
end
