# Launch Google Chrome with CDP remote debugging enabled, fully detached from the terminal.
# `open -n` forces a new Chrome instance (needed since the default-profile Chrome may
# already be running); `--args` passes everything after it to the binary.
# Extra args are passed through to Chrome (e.g. `cdp --headless=new https://example.com`).
function cdp --description "Chrome with remote debugging on :9222 (detached)"
    open -na "Google Chrome" --args \
        --remote-debugging-port=9222 \
        --user-data-dir="$HOME/.chrome-cdp-profile" \
        $argv
end
