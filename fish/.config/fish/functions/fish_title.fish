# ~/.config/fish/functions/fish_title.fish
# Terminal title (OSC 2). Rex shows it on the tab: "<glyph> <git branch>" with a Material
# Design icon (U+F062C source-branch in the main checkout, U+F0645 file-tree inside a linked
# worktree; both render in Rex's tab font), or the directory name outside a repository;
# the running command is appended while one runs. The pi terminal-title extension does
# the same.
function fish_title
    set -l name
    set -l ref (git -C $PWD branch --show-current 2>/dev/null)
    if test -z "$ref"
        set ref (git -C $PWD rev-parse --short HEAD 2>/dev/null)
    end
    if test -n "$ref"
        set -l glyph \U000F062C
        # a linked worktree keeps its git dir under <common>/worktrees/<name>
        if string match -q '*/worktrees/*' (git -C $PWD rev-parse --absolute-git-dir 2>/dev/null)
            set glyph \U000F0645
        end
        set name "$glyph $ref"
    else
        set name (basename $PWD)
    end
    if set -q argv[1]; and test -n "$argv[1]"
        echo "$name · $argv[1]"
    else
        echo "$name"
    end
end
