# Shared helpers for cdp-bookmarks-sync / cdp-userscripts-sync (autoloaded by name).
# A snapshot dir may hold several Chrome profiles (Default, Profile 1, …); these copy Default's
# setup to the others. See cdp.fish for the snapshot/port conventions.
function __cdp_sync_args --description 'parse -s SNAPSHOT / --apply; prints SNAPSHOT and sets __cdp_apply'
    set -g __cdp_apply 0
    set -l snap "Profile 11"
    set -l argv $argv
    while set -q argv[1]
        switch "$argv[1]"
            case -s --snapshot
                set -e argv[1]; set snap "$argv[1]"; set -e argv[1]
            case --apply
                set -g __cdp_apply 1; set -e argv[1]
            case '*'
                echo "cdp: 不认识的参数 '$argv[1]'(-s SNAPSHOT / --apply)" >&2; return 1
        end
    end
    echo "$snap"
end

function __cdp_sync_targets --argument-names dup_dir
    for d in "$dup_dir"/*
        test -d "$d"; and string match -q -r '^Profile [0-9]+$' (path basename "$d"); and echo "$d"
    end
end

function __cdp_sync_running --argument-names dup_dir
    if test "$__cdp_apply" = 1; and test -e "$dup_dir/SingletonSocket"
        echo "cdp: 快照的 Chrome 在运行,先完全退出(所有 profile 的窗口)" >&2
        return 1
    end
    return 0
end

function __cdp_bm_count --argument-names file
    python3 -c "
import json, sys
try:
    d = json.load(open(sys.argv[1]))
    c = lambda n: (1 if n.get('type') == 'url' else 0) + sum(c(x) for x in n.get('children', []))
    print(sum(c(v) for v in d['roots'].values()))
except Exception:
    print('?')
" "$file"
end
