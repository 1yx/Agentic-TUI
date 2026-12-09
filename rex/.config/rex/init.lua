-- Rex configuration, managed by Agentic-TUI (stow package "rex").
-- A binding here replaces Rex's default on the same key.
-- After editing: `rex config check`, then `rex config reload` (Rex does not watch the file).

-- Decision: cmd+k clears the terminal (the Terminal.app / iTerm2 / Ghostty habit);
-- the session picker moved to shift+cmd+k.
rex.bind("cmd+k", "com.superlogical.terminal.clear")
rex.bind("shift+cmd+k", "session.switch")

-- tmux habits. Prefix ctrl+space: press ctrl+space, release, then the key.
-- Escape cancels a sequence in progress.
rex.bind("ctrl+space>ctrl+space", "pane.send_key", { key = "ctrl+space" })
rex.bind("ctrl+space>r", "client.config.reload")

-- sessions (tmux: ctrl+alt+*)
rex.bind("ctrl+alt+c", "session.new")
rex.bind("ctrl+alt+s", "session.switch")
rex.bind("ctrl+alt+r", "session.rename")
rex.bind("ctrl+alt+x", "session.close")
rex.bind("ctrl+alt+h", "session.previous")
rex.bind("ctrl+alt+l", "session.next")
rex.bind("ctrl+alt+1", "session.switch")
rex.bind("ctrl+alt+2", "session.switch")
rex.bind("ctrl+alt+3", "session.switch")
rex.bind("ctrl+alt+4", "session.switch")
rex.bind("ctrl+alt+5", "session.switch")
rex.bind("ctrl+alt+6", "session.switch")
rex.bind("ctrl+alt+7", "session.switch")
rex.bind("ctrl+alt+8", "session.switch")
rex.bind("ctrl+alt+9", "session.switch")

-- tabs (tmux windows: ctrl+shift+*)
rex.bind("ctrl+shift+c", "client.tab.new")
rex.bind("ctrl+shift+r", "client.tab.rename")
rex.bind("ctrl+shift+w", "client.tab.close")
rex.bind("ctrl+shift+1", "client.tab.goto", { index = 1 })
rex.bind("ctrl+shift+2", "client.tab.goto", { index = 2 })
rex.bind("ctrl+shift+3", "client.tab.goto", { index = 3 })
rex.bind("ctrl+shift+4", "client.tab.goto", { index = 4 })
rex.bind("ctrl+shift+5", "client.tab.goto", { index = 5 })
rex.bind("ctrl+shift+6", "client.tab.goto", { index = 6 })
rex.bind("ctrl+shift+7", "client.tab.goto", { index = 7 })
rex.bind("ctrl+shift+8", "client.tab.goto", { index = 8 })
rex.bind("ctrl+shift+9", "client.tab.goto", { index = 9 })

-- panes (tmux: alt+shift+*)
rex.bind("alt+shift+h", "pane.focus", { direction = "left" })
rex.bind("alt+shift+j", "pane.focus", { direction = "down" })
rex.bind("alt+shift+k", "pane.focus", { direction = "up" })
rex.bind("alt+shift+l", "pane.focus", { direction = "right" })
rex.bind("alt+shift+v", "pane.split", { direction = "right" })
rex.bind("alt+shift+s", "pane.split", { direction = "down" })
rex.bind("alt+shift+w", "pane.close")
rex.bind("alt+shift+f", "pane.zoom")
rex.bind("alt+shift+b", "pane.move_to_new_tab")
rex.bind("alt+shift+2", "session.switch")

-- repeatable resize (tmux bind -r): ctrl+space ctrl+r enters the repeat mode,
-- then shift+h/j/k/l resizes repeatedly; enter or escape leaves it.
rex.mode("repeat", { exclusive = true })
rex.bind("ctrl+space>ctrl+r", "client.mode.enter", { name = "repeat" })
rex.bind("repeat/enter", "client.mode.exit")
rex.bind("repeat/escape", "client.mode.exit")
rex.bind("ctrl+space>shift+h", "pane.resize", { amount = 5, direction = "left" })
rex.bind("repeat/shift+h", "pane.resize", { amount = 5, direction = "left" })
rex.bind("ctrl+space>shift+j", "pane.resize", { amount = 5, direction = "down" })
rex.bind("repeat/shift+j", "pane.resize", { amount = 5, direction = "down" })
rex.bind("ctrl+space>shift+k", "pane.resize", { amount = 5, direction = "up" })
rex.bind("repeat/shift+k", "pane.resize", { amount = 5, direction = "up" })
rex.bind("ctrl+space>shift+l", "pane.resize", { amount = 5, direction = "right" })
rex.bind("repeat/shift+l", "pane.resize", { amount = 5, direction = "right" })
