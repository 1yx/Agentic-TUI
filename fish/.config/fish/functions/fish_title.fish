# ~/.config/fish/functions/fish_title.fish
# Terminal title (OSC 2). Rex shows it on the tab: "π - <git branch>", or "π - <directory>"
# outside a repository; the running command is appended while one runs. Same format as the
# pi terminal-title extension, so tabs look alike whether pi or the shell is in front.
function fish_title
    set -l name
    set -l branch (git -C $PWD branch --show-current 2>/dev/null)
    if test -n "$branch"
        set name $branch
    else if git -C $PWD rev-parse --git-dir >/dev/null 2>&1
        set name (git -C $PWD rev-parse --short HEAD 2>/dev/null)
    else
        set name (basename $PWD)
    end
    if set -q argv[1]; and test -n "$argv[1]"
        echo "π - $name · $argv[1]"
    else
        echo "π - $name"
    end
end
