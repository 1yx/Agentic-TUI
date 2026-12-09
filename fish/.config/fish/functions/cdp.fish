# Launch Google Chrome with CDP remote debugging, fully detached from the terminal.
# `open -n` forces a new Chrome instance; `--args` passes everything after it to the
# binary. Extra args are passed through to Chrome (e.g. `cdp --headless=new URL`).
#
# Chrome 136+ silently ignores --remote-debugging-port on the default data
# directory (https://developer.chrome.com/blog/remote-debugging-port), so
# debugging an existing profile requires a snapshot copy in a non-default dir:
# ~/.chrome-cdp-dup/<profile-dir>/Default ← rsync of the main Chrome's <profile-dir>.
# The first copy needs Chrome fully quit (consistent SQLite); later launches reuse it.
# Fixed port per snapshot, DETERMINISTIC: "Profile N" → 9230+N (Profile 1 = 9231 …
# Profile 11 = 9241 = the TEMU snapshot, which holds several Chrome profiles: Default = MFT-CDE,
# LYX-A, LYX-B, MFT-AB — one process, one port, stores told apart by tab); other names get the
# lowest free port from 9231. Stored in <snapshot>/cdp-port; a stale port (old 9220+ scheme)
# migrates on the next cold start. Delete the snapshot dir to re-copy.
#
# What a copy carries (Chrome 158, 2026-11-30): files yes — bookmarks (plaintext
# Bookmarks; remove EncryptedBookmarks2 so Chrome falls back to it), extensions,
# userscripts (Tampermonkey's LevelDB; re-copy it once AFTER Chrome's first launch,
# which resets it). Login state NO — v11 cookies are bound to the user-data-dir, so
# every snapshot logs in again.
#
# A snapshot dir may hold several Chrome profiles (Default, Profile 1, …). Two helpers copy
# Default's setup to the others (same user-data-dir, so encrypted data stays decryptable):
#   cdp-bookmarks-sync  [-s SNAPSHOT] [--apply]   Default/Bookmarks → every Profile N; targets'
#                                              EncryptedBookmarks2(.bak) moved aside so Chrome
#                                              rebuilds from the plaintext file on next launch
#   cdp-userscripts-sync [-s SNAPSHOT] [--apply]   Default's Tampermonkey storage (Local Extension
#                                              Settings/<Tampermonkey id>) → every Profile N. Run it
#                                              AFTER Chrome has opened each target once (first open
#                                              resets that storage). Chrome must be quit to apply.
# Both default to dry-run and to the "Profile 11" snapshot.
#
# Usage:
#   cdp [chrome args...]            isolated scratch profile (~/.chrome-cdp-profile), fixed :9222
#   cdp -l                          list main-Chrome profiles (dir, display name, port)
#   cdp -p NAME [chrome args...]    snapshot + launch NAME: a data-dir name ("Profile 11") or a
#                                   display name ("CDE店铺"); copied once, then launched as its own
#                                   instance. Re-running -p on a running snapshot opens a new window.
function cdp --description "Chrome with remote debugging (detached)"
    set -l chrome_root "$HOME/Library/Application Support/Google/Chrome"
    set -l dup_root "$HOME/.chrome-cdp-dup"

    switch "$argv[1]"
        case -l --list
            set -l sep (printf '\t')
            jq -r '.profile.info_cache | to_entries[] | "\(.key)\t\(.value.name)"' "$chrome_root/Local State" | while read -l line
                set -l parts (string split -- "$sep" "$line")
                set -l p (cat "$dup_root/$parts[1]/cdp-port" 2>/dev/null)
                if test -n "$p"
                    printf '%s\t%s\t:%s\t%s\n' "$parts[1]" "$parts[2]" "$p" (test -e "$dup_root/$parts[1]/SingletonSocket"; and echo 运行中; or echo 已建)
                else
                    set -l want (__cdp_port_for_dir "$parts[1]")
                    printf '%s\t%s\t%s\t未建\n' "$parts[1]" "$parts[2]" (test -n "$want"; and echo ":$want(预定)"; or echo "-")
                end
            end | column -t -s "$sep"
            return 0

        case -h --help
            echo "usage: cdp [chrome args...]"
            echo "       cdp -l"
            echo "       cdp -p NAME [chrome args...]      NAME = data-dir 名(Profile 11)或显示名(CDE店铺)"
            return 0

        case -p --profile
            set -e argv[1]
            if not set -q argv[1]
                echo "cdp: -p 需要 profile 名;用 cdp -l 查看列表" >&2
                return 1
            end
            set -l name "$argv[1]"
            set -e argv[1]
            __cdp_launch "$chrome_root" "$dup_root" "$name" $argv; or return 1
        return 0
    end

    open -na "Google Chrome" --args \
        --remote-debugging-port=9222 \
        --user-data-dir="$HOME/.chrome-cdp-profile" \
        $argv
end

# Snapshot (if needed) + launch one profile as its own fixed-port instance.
function __cdp_launch --argument-names chrome_root dup_root name
    set -l chrome_args $argv[4..-1]   # 前 3 个是本函数的参数,其余才是要透传给 Chrome 的
    set -l dir (__cdp_resolve_profile "$chrome_root" "$name")
    if test -z "$dir"
        echo "cdp: 本体没有 profile '$name',跳过;用 cdp -l 查看列表" >&2
        return 1
    end
    set -l dup_dir "$dup_root/$dir"

    # 已在运行 = 锁文件存在 且 固定端口能连。锁文件残留(实例被 kill -9)不算:否则下面的 open -na 会开出一个
    # 没有调试端口的新实例,再 cdp -p 也只会往它里头开窗口(2026-12-03 实测)。残留 → 删锁、按未运行冷启动。
    set -l running 0
    if test -e "$dup_dir/SingletonSocket"
        if test -f "$dup_dir/cdp-port"; and nc -z -w 1 127.0.0.1 (cat "$dup_dir/cdp-port" | head -1) 2>/dev/null
            set running 1
        else
            rm -f "$dup_dir/SingletonSocket" "$dup_dir/SingletonLock" "$dup_dir/SingletonCookie"
            echo "cdp: '$dir' 锁文件残留但固定端口不通,按未运行处理(冷启动)" >&2
        end
    end
    if test $running = 1
        # This snapshot's instance is already running: hand it a new window.
        open -na "Google Chrome" --args --user-data-dir="$dup_dir" $chrome_args
        if test -f "$dup_dir/cdp-port"
            echo "cdp: '$dir' 已在运行 → CDP http://localhost:$(cat "$dup_dir/cdp-port")"
        end
        return 0
    end

    if not test -d "$dup_dir/Default"
        # First copy needs a consistent SQLite snapshot → Chrome must be quit.
        if test -e "$chrome_root/SingletonSocket"
            echo "cdp: 首次快照复制需要完全退出 Chrome(SQLite 一致性);已有快照则日常 Chrome 可保持开启" >&2
            return 1
        end
        mkdir -p "$dup_dir"
        rsync -a \
            --exclude '/Cache/**' \
            --exclude '/Code Cache/**' \
            --exclude '/GPUCache/**' \
            --exclude '/Service Worker/CacheStorage/**' \
            --exclude '/Service Worker/ScriptCache/**' \
            --exclude '/File System/**' \
            "$chrome_root/$dir/" "$dup_dir/Default/"
        echo "cdp: '$dir' ← 本体快照已复制(登录态不随复制走,在本副本重新登)"
    end

    # Fixed port: rule first; a stale cdp-port migrates now (instance not running).
    set -l want (__cdp_port_for_dir "$dir")
    set -l port
    if test -f "$dup_dir/cdp-port"
        set port (cat "$dup_dir/cdp-port")[1]
        if test -n "$want"; and test "$port" != "$want"
            if nc -z -w 1 127.0.0.1 $want 2>/dev/null
                echo "cdp: '$dir' 应迁到 $want 但该端口被占用;本次仍用 $port,下次冷启动再迁" >&2
            else
                echo "cdp: '$dir' 端口迁移 $port → $want(规则:Profile N → 9230+N)" >&2
                set port $want
            end
        end
    else if test -n "$want"
        set port $want
    else
        set -l used (cat "$dup_root"/*/cdp-port 2>/dev/null)
        set port (__cdp_alloc_port $used); or begin
            echo "cdp: 找不到空闲端口(9231-9321 全被占用/预留)" >&2
            return 1
        end
    end
    if nc -z -w 1 127.0.0.1 $port 2>/dev/null
        echo "cdp: '$dir' 的固定端口 $port 被其他进程占用;释放该端口" >&2
        return 1
    end
    echo $port > "$dup_dir/cdp-port"

    open -na "Google Chrome" --args \
        --remote-debugging-port=$port \
        --user-data-dir="$dup_dir" \
        $chrome_args
    echo "cdp: '$dir' → CDP http://localhost:$port(固定端口)"
end

# Map a data-dir name ("Profile 11") or display name ("CDE店铺") to the data-dir name.
function __cdp_resolve_profile --argument-names chrome_root name
    if test -d "$chrome_root/$name"
        echo "$name"
        return 0
    end
    jq -r --arg n "$name" \
        '.profile.info_cache | to_entries[] | select(.value.name == $n) | .key' \
        "$chrome_root/Local State"
end

# Deterministic port: "Profile N" → 9230+N; other names → nothing (caller allocates).
function __cdp_port_for_dir --argument-names dir
    set -l m (string match -r '^Profile (\d+)$' "$dir")
    if test (count $m) -ge 2
        math 9230 + $m[2]
    end
end

# Lowest free port in 9231..9321 that is neither live-busy nor reserved by another
# snapshot's cdp-port (passed in as $argv). Only for names without a rule.
function __cdp_alloc_port
    set -l used $argv
    set -l port 9231
    while test $port -lt 9322
        if contains "$port" $used; or nc -z -w 1 127.0.0.1 $port 2>/dev/null
            set port (math $port + 1)
            continue
        end
        echo $port
        return 0
    end
    return 1
end

