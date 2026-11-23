function npm --description "Guard: this environment standardizes on pnpm"
    # Escape hatch (same as the npm-guard PATH shim for bash/agents):
    #   NPM_ALLOW=1 npm ...
    # Note: plain `command npm` no longer escapes in fish — it resolves through
    # PATH, where the npm-guard shim (~/.local/npm-guard/npm) intercepts it.
    if set -q NPM_ALLOW; and test -n "$NPM_ALLOW"
        command npm $argv
        return
    end
    echo (set_color red)"[Blocked]"(set_color normal) "The npm command is intercepted because this environment standardizes on pnpm."
    echo "Use pnpm instead. If you really need the original npm, run 'NPM_ALLOW=1 npm ...'"
end
