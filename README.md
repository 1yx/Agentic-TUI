# Agentic-TUI 🚀

> **The Agent-native TUI development environment for macOS.**
> 
> [![macOS](https://img.shields.io/badge/OS-macOS-brightgreen.svg)](https://apple.com)
> [![Shell](https://img.shields.io/badge/Shell-Fish-blue.svg)](https://fishshell.com/)
> [![Editor](https://img.shields.io/badge/Editor-Helix-orange.svg)](https://helix-editor.com/)
> [![Agent-First](https://img.shields.io/badge/Flow-Agent--Native-blueviolet.svg)](https://github.com/features/copilot)

Config managed via GNU Stow, designed for **parallel AI agent execution** and friction-less human-machine synergy.

---

## Architecture (Rex)

Rex is both the terminal and the multiplexer. Its CLI (`rex`) uses its own words for the UI layers:

| Layer (UI) | CLI term | Mapping | Example |
|-------|---------|---------|---------|
| **Window** | — | Project | `myapp` |
| **Session** | `rex session` | Git Worktree / Branch (sidebar entry; restored with full history after a restart) | `myapp · feat/auth` |
| **Tab** | `rex window` | Task Zone | editor / agent / files |
| **Pane** | `rex block` | One Tool | `[claude] [helix] [lazygit]` |

There is no fixed layout: split panes ad hoc (`Cmd+D`, `Shift+Cmd+D`) or let the agent open tabs and panes through the Rex skill. Sessions live in the Rex Server, so everything comes back — with scrollback — after the app or the machine restarts.

---

## ⚡ Quick Start

Copy this repo URL and send it to your AI agent (Claude Code / Gemini CLI) with:

> "Read [**AGENTS.md**](./AGENTS.md) from this repo and follow its instructions to set up this TUI dev environment on my macOS."

The agent will handle: dependency installation, config backup & merge, Stow deployment, and verification. (It will also offer a **One-Shot** fast-track if you prefer the recommended defaults).

---

## Tools

| Category | Tool |
|----------|------|
| Terminal / Multiplexer | [Rex](https://www.superlogical.com/rex/docs/llms.txt) |
| Editor | [Helix](https://helix-editor.com/) |
| AI Agent | [Claude Code](https://docs.anthropic.com/en/docs/claude-code) / [Codex](https://github.com/openai/codex) / [Gemini CLI](https://github.com/google-gemini/gemini-cli) / [Pi](https://www.npmjs.com/package/@earendil-works/pi-coding-agent) |
| File Manager | [Yazi](https://yazi-rs.github.io/) |
| Git Interface | [LazyGit](https://github.com/jesseduffield/lazygit) |
| Worktree Manager | [worktrunk](https://github.com/max-sixty/worktrunk) |
| Shell / Prompt | [Fish](https://fishshell.com/) + [Starship](https://starship.rs/) |
| Spec-Driven Dev | [OpenSpec](https://github.com/Fission-AI/OpenSpec) or [SpecKit](https://github.com/github/spec-kit) |
| Config Management | [GNU Stow](https://www.gnu.org/software/stow/) |

---

## Docs

| File | Purpose |
|------|---------|
| [AGENTS.md](./AGENTS.md) | Standard setup guide — give this to your AI agent |
| [ONESHOT.md](./ONESHOT.md) | One-shot (opinionated) setup — zero interaction |
| [CLAUDE.md](./CLAUDE.md) | Design specs (maintainer reference) |
| [KEYMAP.md](./KEYMAP.md) | Cheat sheet for all tool shortcuts |
| [AGENT-SHELLS.md](./AGENT-SHELLS.md) | Which shell each AI agent runs commands in, and the one PATH policy they share |

## Principles

- **Tooling for Humans**: OOTB tools serve human intent first.
- **Agent-First Flow**: Every layer optimized for AI agent interaction.
- **Frictionless Interaction**: Full GNU Readline (Emacs-style) keybindings, zero shortcut collisions across the stack.
