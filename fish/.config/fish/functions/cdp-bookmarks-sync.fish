# cdp-bookmarks-sync [-s SNAPSHOT] [--apply]
# Copy the snapshot's Default/Bookmarks over every other Chrome profile in the same snapshot
# (default snapshot: "Profile 11"). Targets' EncryptedBookmarks2(.bak) are moved aside so Chrome
# rebuilds from the plaintext file on next launch; targets' old bookmarks → Bookmarks.bak-<stamp>.
# Dry-run unless --apply; Chrome (that snapshot) must be fully quit to apply.
function cdp-bookmarks-sync --description "copy the snapshot Default's bookmarks over its other Chrome profiles (dry-run; --apply)"
    set -l snap (__cdp_sync_args $argv); or return 1
    set -l dup "$HOME/.chrome-cdp-dup/$snap"
    set -l src "$dup/Default/Bookmarks"
    if not test -f "$src"
        echo "cdp: 没有 $src" >&2; return 1
    end
    __cdp_sync_running "$dup"; or return 1
    set -l stamp (date +%Y%m%d-%H%M%S)
    set -l n 0
    for t in (__cdp_sync_targets "$dup")
        set -l name (path basename "$t")
        echo "  $name: $(__cdp_bm_count "$t/Bookmarks") → $(__cdp_bm_count "$src") 个书签"
        if test "$__cdp_apply" = 1
            test -f "$t/Bookmarks"; and cp -p "$t/Bookmarks" "$t/Bookmarks.bak-$stamp"
            cp -p "$src" "$t/Bookmarks"
            for f in EncryptedBookmarks2 EncryptedBookmarks2.bak
                test -f "$t/$f"; and mv "$t/$f" "$t/$f.disabled-$stamp"
            end
        end
        set n (math $n + 1)
    end
    if test "$n" = 0
        echo "  (快照 $snap 里除了 Default 没有其它 Chrome profile)"
    else if test "$__cdp_apply" = 1
        echo "cdp: 已把 Default 的书签覆盖到 $n 个 profile;Chrome 下次启动按明文重建(各 profile 的 Bookmarks.bak-$stamp 可删)"
    else
        echo "(dry-run:加 --apply 执行;Chrome 需完全退出)"
    end
end
