# Evaluate JavaScript in a CDP page target and print the result — the page
# reader for agents: `cdp-eval Profile 11 temu "document.body?.innerText"`.
#
# Usage:
#   cdp-eval PORT|PROFILE_NAME URL_OR_TITLE_SUBSTRING [JS_EXPR]
#
#   PORT|PROFILE   a CDP port (e.g. 9223) or a snapshot profile name whose port
#                  is read from ~/.chrome-cdp-dup/<name>/cdp-port
#   SUBSTRING      matched case-insensitively against page url and title
#   JS_EXPR        evaluated with Runtime.evaluate (returnByValue + awaitPromise);
#                  defaults to document.body?.innerText
#
# Requires Node >= 22 (global WebSocket + fetch, no other dependencies).
function cdp-eval --description "Evaluate JS in a CDP page target (agent page reader)"
    set -l port "$argv[1]"
    set -l pattern "$argv[2]"
    set -l expr "$argv[3]"
    if test -z "$port" -o -z "$pattern"
        echo "usage: cdp-eval PORT|PROFILE_NAME URL_OR_TITLE_SUBSTRING [JS_EXPR]" >&2
        return 1
    end
    if not string match -qr '^[0-9]+$' -- "$port"
        set -l pf "$HOME/.chrome-cdp-dup/$port/cdp-port"
        if test -f "$pf"
            set port (cat "$pf")
        else
            echo "cdp-eval: profile '$argv[1]' 没有运行中的实例($pf 不存在)" >&2
            return 1
        end
    end
    if test -z "$expr"
        set expr 'document.body?.innerText'
    end

    node --input-type=module -e '
const [port, pattern, expr] = process.argv.slice(-3);
const base = `http://127.0.0.1:${port}`;
const pages = (await (await fetch(`${base}/json/list`)).json()).filter((t) => t.type === `page`);
const pat = pattern.toLowerCase();
const t = pages.find((x) => x.url.toLowerCase().includes(pat) || x.title.toLowerCase().includes(pat));
if (!t) {
  console.error(`cdp-eval: :${port} 上没有匹配 "${pattern}" 的页面;当前页面:`);
  for (const x of pages) console.error(`  ${x.title.slice(0, 40)}  ${x.url.slice(0, 70)}`);
  process.exit(1);
}
const ws = new WebSocket(t.webSocketDebuggerUrl);
const reply = await new Promise((resolve, reject) => {
  const timer = setTimeout(() => reject(new Error(`timeout`)), 20000);
  ws.onopen = () => ws.send(JSON.stringify({ id: 1, method: `Runtime.evaluate`, params: { expression: expr, returnByValue: true, awaitPromise: true } }));
  ws.onmessage = (ev) => { const m = JSON.parse(ev.data); if (m.id === 1) { clearTimeout(timer); resolve(m); } };
  ws.onerror = () => { clearTimeout(timer); reject(new Error(`ws error`)); };
});
const r = reply.result;
if (r.exceptionDetails) console.error(`JS error: ${r.exceptionDetails.exception?.description || r.exceptionDetails.text}`);
else console.log(r.result?.value ?? ``);
ws.close();
' "$port" "$pattern" "$expr"
end
