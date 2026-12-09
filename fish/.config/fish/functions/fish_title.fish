# ~/.config/fish/functions/fish_title.fish
# Terminal title (OSC 2). Rex shows it on the tab: "<glyph> <git branch>" with the Powerline
# branch glyph (U+E0A0, present in every Nerd Font), or the directory name outside a
# repository; the running command is appended while one runs. While pi is in front, its
# terminal-title extension sets "π - <branch>" instead.
function fish_title
    set -l name
    set -l branch (git -C $PWD branch --show-current 2>/dev/null)
    if test -n "$branch"
        set name \ue0a0 $branch
    else if git -C $PWD rev-parse --git-dir >/dev/null 2>&1
        set name \ue0a0 (git -C $PWD rev-parse --short HEAD 2>/dev/null)
    else
        set name (basename $PWD)
    end
    if set -q argv[1]; and test -n "$argv[1]"
        echo "$name · $argv[1]"
    else
        echo "$name"
    end
end
