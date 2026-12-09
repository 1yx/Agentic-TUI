# ~/.zprofile: read by login zsh. Claude Code runs every tool command through `zsh -l`.
# The login shell is fish; this file exists only so that zsh login shells (Claude Code, a
# manual `zsh -l`) get the same environment as fish. See AGENT-SHELLS.md.
#
# No gnubin here: bare names stay the macOS BSD tools, GNU tools are called by their g-
# prefix (gsed, gawk, gdate, ...). This used to shadow coreutils for Claude Code only.

[ -f "$HOME/.config/shell/agent-env.sh" ] && . "$HOME/.config/shell/agent-env.sh"
