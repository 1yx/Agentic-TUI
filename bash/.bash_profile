# ~/.bash_profile: read by login bash. Codex runs every tool command through `bash -lc`.
# The login shell is fish; this file exists only so that bash login shells (Codex, a manual
# `bash -l`) get the same environment as fish. See AGENT-SHELLS.md.

# cargo, kept where it was (bash stops reading .profile once .bash_profile exists)
[ -f "$HOME/.profile" ] && . "$HOME/.profile"

# the shared PATH policy
[ -f "$HOME/.config/shell/agent-env.sh" ] && . "$HOME/.config/shell/agent-env.sh"
