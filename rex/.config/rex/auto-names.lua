-- auto-names.lua: name each Rex session after the ~/Repositories project it is in.
--
-- Start it with `rex do ~/.config/rex/auto-names.lua --all`; config.fish starts it in the
-- background when the first interactive shell opens. It hears terminal.pwd_changed in
-- every session, including ones created later: when a terminal's directory is under
-- ~/Repositories/<project>/, the session's label becomes <project>. A manual name is
-- overwritten too — a session is a project. Tabs need nothing here: they show the
-- terminal title, which fish_title sets to the git branch.

local HOME = os.getenv("HOME") or "/Users/dontaire"
local REPOS = HOME .. "/Repositories/"
local SKIP = { ["quick-terminal"] = true }  -- the Quick Terminal keeps its own name

-- file://host/Users/me/Repositories/<project>/... → <project>; nil outside ~/Repositories
local function project_of(pwd_url)
  if not pwd_url then return nil end
  local path = pwd_url:gsub("^file://", ""):gsub("^[^/]*", ""):gsub("/+$", "")
  if path:sub(1, #REPOS) ~= REPOS then return nil end
  return path:sub(#REPOS + 1):match("^([^/]+)")
end

local function label_of(session_id)
  local r = rex.call("session.list")
  for _, s in ipairs((r and r.sessions) or {}) do
    if s.session_id == session_id then return s.label end
  end
end

rex.on("terminal.pwd_changed", function(ctx, ev)
  local project = project_of(ev.pwd)
  if not project then return end
  local current = label_of(ctx.session_id)
  if current == project or SKIP[current] then return end
  rex.session.set_label{ label = project }
end)
