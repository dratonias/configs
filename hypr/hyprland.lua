-- CachyOS Hyprland Configuration

-- hyprrules records every window rule from here on, to show which match a window
local ok, err = pcall(require, "generated.recorder")
if not ok and not err:find("not found") then error(err) end

require("config.variables")
require("config.animations")
require("config.autostart")
require("config.colors")
require("config.decorations")
require("config.environment")
require("config.inputs")
require("config.binds")
require("config.misc")
require("config.monitors")
require("config.windowrules")
require("config.workspaces")

-- Rules made with hyprrules; the file doesn't exist until it saves one
ok, err = pcall(require, "generated.windowrules")
if not ok and not err:find("not found") then error(err) end




-- For Noctalia Color templates
require("noctalia").apply_theme()
