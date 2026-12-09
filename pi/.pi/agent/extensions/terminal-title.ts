import { execSync } from "node:child_process";
import path from "node:path";
import type { ExtensionAPI, ExtensionContext } from "@earendil-works/pi-coding-agent";

// Terminal title while pi runs: "<glyph> <git branch>" with the Codicons worktree glyph
// (U+EC7D, in every Nerd Font), the same as fish_title in the fish package, so the Rex tab
// shows the branch whether pi or the shell is in front. Outside a repository: the
// directory name. Replaces pi's own "π - <dir>" title.
const WORKTREE_GLYPH = "\uec7d";

function gitRef(cwd: string): string | null {
  const run = (command: string) =>
    execSync(command, { cwd, stdio: ["ignore", "pipe", "ignore"], timeout: 2000 }).toString().trim();
  try {
    return run("git branch --show-current") || run("git rev-parse --short HEAD");
  } catch {
    return null;
  }
}

function terminalTitle(): string {
  const ref = gitRef(process.cwd());
  return ref ? `${WORKTREE_GLYPH} ${ref}` : path.basename(process.cwd());
}

export default function (pi: ExtensionAPI) {
  const apply = (ctx: ExtensionContext) => ctx.ui.setTitle(terminalTitle());
  pi.on("session_start", async (_event, ctx) => apply(ctx));
  pi.on("agent_settled", async (_event, ctx) => apply(ctx)); // the branch may have changed during the run
  pi.on("session_info_changed", async (_event, ctx) => apply(ctx)); // pi re-titles on a session switch
}
