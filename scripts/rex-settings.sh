#!/usr/bin/env bash
#
# rex-settings.sh — apply the Rex for Mac app settings listed in app-settings.conf.
#
# Each non-comment line "<action> <value>" runs `rex -C <client> do <action> value=<value>`.
# Rex performs client actions only while Remote Control is on
# (Rex → Settings → General → Client Info → Remote Control); the script cannot turn it on.
#
# Usage: scripts/rex-settings.sh [-n] [-y] [--conf FILE] [--client LABEL_OR_ID]
#   -n           dry run: print the commands, change nothing (works without a connected app)
#   -y           do not wait for the user to turn on Remote Control
#   --conf FILE  settings list; default ~/.config/rex/app-settings.conf (the stowed copy)
#   --client X   the Rex app to configure, by label or ID; default: the only connected app
# Environment: REX_BIN (default rex), REX_CLIENT (default client).
set -euo pipefail

dry=0
yes=0
conf="$HOME/.config/rex/app-settings.conf"
client="${REX_CLIENT:-}"
rex="${REX_BIN:-rex}"

while [ $# -gt 0 ]; do
  case "$1" in
    -n|--dry-run) dry=1 ;;
    -y|--yes) yes=1 ;;
    --conf) conf=${2:?--conf needs a file}; shift ;;
    --client) client=${2:?--client needs a label or ID}; shift ;;
    -h|--help) sed -n '3,14p' "$0"; exit 0 ;;
    *) echo "unknown argument: $1" >&2; exit 2 ;;
  esac
  shift
done

[ -f "$conf" ] || { echo "settings list not found: $conf" >&2; exit 1; }
command -v "$rex" >/dev/null 2>&1 || { echo "rex not found on PATH; set REX_BIN" >&2; exit 1; }

# Remote Control runs client actions inside one app, so the app has to be named.
if [ -z "$client" ]; then
  apps=$("$rex" client ls --json 2>/dev/null | jq -r '.clients[] | select(.info.kind == "app") | (.info.label // .client_id)' || true)
  n=0
  for a in $apps; do n=$((n + 1)); client=$a; done
  if [ "$n" != 1 ]; then
    if [ "$dry" = 1 ]; then
      client='<client>'
      echo "note: no single connected Rex app ($n found); printing with a placeholder" >&2
    else
      echo "need exactly one connected Rex app; found $n (${apps:-none}). Pass --client or set REX_CLIENT." >&2
      exit 1
    fi
  fi
fi

ok=0
fail=0
if [ "$dry" = 0 ]; then
  cat <<'EOF'
Rex applies these settings only while Remote Control is on:
  Rex → Settings (cmd+,) → General → Client Info → Remote Control
EOF
  if [ "$yes" = 0 ] && [ -t 0 ]; then
    read -r -p "Turn it on, then press Enter to continue (Ctrl-C to abort): " _
  fi
fi
while IFS= read -r line || [ -n "$line" ]; do
  case "$line" in ''|'#'*) continue ;; esac
  action=${line%%[[:space:]]*}
  value=${line#"$action"}
  value=${value#"${value%%[![:space:]]*}"}
  if [ "$dry" = 1 ]; then
    printf 'rex -C %s do %s value=%s\n' "$client" "$action" "$value"
    continue
  fi
  if out=$("$rex" -C "$client" do "$action" "value=$value" --json 2>&1); then
    ok=$((ok + 1))
    printf 'OK    %s\n' "$action"
  else
    fail=$((fail + 1))
    printf 'FAIL  %s\n      %s\n' "$action" "$(printf '%s\n' "$out" | head -3)"
    case "$out" in
      *"not accepting actions"*)
        echo "Rex → Settings → General → Client Info → turn on Remote Control, then re-run." >&2
        break
        ;;
    esac
  fi
done < "$conf"

if [ "$dry" = 0 ]; then
  printf '%d applied, %d failed (%s)\n' "$ok" "$fail" "$conf"
  [ "$fail" = 0 ]
fi
