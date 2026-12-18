-- Workspace rules. See https://wiki.hypr.land/Configuring/Basics/Workspace-Rules/
--
-- Steam games get the workspace after the last numbered one (4 with one monitor
-- and NUM_WPM = 3). It is not persistent. The Steam client and its windows
-- always open on workspace 3. The rules that use it are in rules.lua.
-- NUM_WPM workspaces are created for each monitor, numbered in blocks:
-- monitor 1 gets 1..NUM_WPM, monitor 2 the next block, and so on.
-- Only monitors with a name in variables.lua get workspaces (monitor 1 always does).

local monitors = { MONITOR1, MONITOR2, MONITOR3 }
local id = 0

for index, monitor in ipairs(monitors) do
  if monitor ~= "" or index == 1 then
    for i = 1, NUM_WPM do
      id = id + 1
      hl.workspace_rule({
        workspace = tostring(id),
        monitor = monitor,
        default = (i == 1),
        persistent = true,
      })
    end
  end
end

GAMES_WORKSPACE = tostring(id + 1)
hl.workspace_rule({ workspace = GAMES_WORKSPACE, monitor = PRIMARY_MONITOR })

-- The default layout is set in look.lua (general.layout). To use another layout on one
-- workspace, add layout = "scrolling" (or dwindle, master, monocle) to its rule.
