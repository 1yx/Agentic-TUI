# cdp-userscripts-sync [-s SNAPSHOT] [--apply]
# Copy the snapshot's Default Tampermonkey storage (Local Extension Settings/<Tampermonkey id>)
# over every other Chrome profile in the same snapshot (default "Profile 11"). Run it AFTER Chrome
# has opened each target profile once — the first open resets that storage (Chrome 158, 2026-11-30).
# Dry-run unless --apply; Chrome must be fully quit to apply.
function cdp-userscripts-sync --description "copy the snapshot Default's Tampermonkey storage over its other Chrome profiles (dry-run; --apply)"
    set -l snap (__cdp_sync_args $argv); or return 1
    set -l dup "$HOME/.chrome-cdp-dup/$snap"
    set -l tm dhdgffkkebhmkfjojejmpbldmpobfkfo
    set -l src "$dup/Default/Local Extension Settings/$tm"
    if not test -d "$src"
        echo "cdp: 没有 $src(Default 没装 Tampermonkey?)" >&2; return 1
    end
    __cdp_sync_running "$dup"; or return 1
    set -l n 0
    for t in (__cdp_sync_targets "$dup")
        set -l name (path basename "$t")
        set -l dst "$t/Local Extension Settings/$tm"
        if not test -d "$dst"
            echo "  $name: 还没被 Chrome 打开过(没有 Tampermonkey 存储),先打开一次再同步;跳过"
            continue
        end
        echo "  $name: $(du -sh "$dst" | cut -f1) ← Default $(du -sh "$src" | cut -f1)"
        if test "$__cdp_apply" = 1
            rm -rf "$dst"
            cp -R "$src" "$dst"
        end
        set n (math $n + 1)
    end
    if test "$__cdp_apply" = 1
        echo "cdp: 已把 Default 的 Tampermonkey 存储覆盖到 $n 个 profile"
    else
        echo "(dry-run:加 --apply 执行;Chrome 需完全退出)"
    end
end
