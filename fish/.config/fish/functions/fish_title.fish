# ~/.config/fish/functions/fish_title.fish
# Terminal title (OSC 2). Rex shows it on the tab: "<glyph> <git branch>" with the Codicons
# worktree glyph (U+EC7D, in every Nerd Font), or the directory name outside a repository;
# the running command is appended while one runs. The pi terminal-title extension uses the
# same glyph and branch.
function fish_title
    set -l name
    set -l branch (git -C $PWD branch --show-current 2>/dev/null)
    if test -n "$branch"
        set name \uec7d $branch
    else if git -C $PWD rev-parse --git-dir >/dev/null 2>&1
        set name \uec7d (git -C $PWD rev-parse --short HEAD 2>/dev/null)
    else
        set name (basename $PWD)
    end
    if set -q argv[1]; and test -n "$argv[1]"
        echo "$name · $argv[1]"
    else
        echo "$name"
    end
end
