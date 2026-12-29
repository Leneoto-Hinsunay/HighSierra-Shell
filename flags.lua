-- Feature flags are empty marker files in ~/.config/highsierra/.
--   reduce-motion  turn every animation off
--   safe-mode      reduce-motion + no blur, no shadows, software cursor
--                  (for virtual machines and weak GPUs)
local M = {}

-- Same folder as the shell and the scripts use: $XDG_CONFIG_HOME/highsierra, else ~/.config/highsierra.
local config_home = os.getenv("XDG_CONFIG_HOME")
if not config_home or config_home == "" then
    config_home = (os.getenv("HOME") or "") .. "/.config"
end

local dir = config_home .. "/highsierra/"
M.dir = dir

function M.enabled(name)
    local f = io.open(dir .. name, "r")
    if f then
        f:close()
        return true
    end
    return false
end

return M
