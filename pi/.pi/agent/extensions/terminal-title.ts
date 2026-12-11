import { execSync } from "node:child_process";
import path from "node:path";
import type { ExtensionAPI, ExtensionContext } from "@earendil-works/pi-coding-agent";

// Terminal title while pi runs: "<glyph> <git branch>" with a Material Design icon —
// U+F062C source-branch in the main checkout, U+F0645 file-tree inside a linked worktree —
// the same as fish_title in the fish package, so the Rex tab shows the branch whether pi or
// the shell is in front. Outside a repository: the directory name. Replaces pi's own
// "π - <dir>" title.
const BRANCH_GLYPH = "\u{F062C}";
const WORKTREE_GLYPH = "\u{F0645}";
// pi's own updateTerminalTitle() runs right after it loads the extensions, i.e. after
// session_start, so re-apply on a few delayed ticks to end up on top.
const STARTUP_DELAYS_MS = [1000, 3000];

function git(cwd: string, command: string): string | null {
  try {
    return execSync(command, { cwd, stdio: ["ignore", "pipe", "ignore"], timeout: 2000 }).toString().trim();
  } catch {
    return null;
  }
}

function terminalTitle(): string {
  const cwd = process.cwd();
  const ref = git(cwd, "git branch --show-current") || git(cwd, "git rev-parse --short HEAD");
  if (!ref) return path.basename(cwd);
  // a linked worktree keeps its git dir under <common>/worktrees/<name>
  const inWorktree = /\/worktrees\//.test(git(cwd, "git rev-parse --absolute-git-dir") ?? "");
  return `${inWorktree ? WORKTREE_GLYPH : BRANCH_GLYPH} ${ref}`;
}

export default function (pi: ExtensionAPI) {
  const apply = (ctx: ExtensionContext) => ctx.ui.setTitle(terminalTitle());
  pi.on("session_start", async (_event, ctx) => {
    apply(ctx);
    for (const ms of STARTUP_DELAYS_MS) {
      const timer = setTimeout(() => apply(ctx), ms);
      timer.unref?.();
    }
  });
  pi.on("agent_settled", async (_event, ctx) => apply(ctx)); // the branch may have changed during the run
  pi.on("session_info_changed", async (_event, ctx) => apply(ctx)); // pi re-titles on a session switch
}
