local wezterm = require "wezterm"

local act = wezterm.action

local mykeys = {
    { key = 'F9', mods = 'ALT', action = wezterm.action.ShowTabNavigator },
    {
      key = 'h',
      mods = 'CTRL|SHIFT',
      action = act.ActivatePaneDirection 'Left',
    },
    {
      key = 'l',
      mods = 'CTRL|SHIFT',
      action = act.ActivatePaneDirection 'Right',
    },
    {
      key = 'k',
      mods = 'CTRL|SHIFT',
      action = act.ActivatePaneDirection 'Up',
    },
    {
      key = 'j',
      mods = 'CTRL|SHIFT',
      action = act.ActivatePaneDirection 'Down',
    },
    { key = 'l', mods = 'ALT', action = wezterm.action.ShowLauncher },
  }

local launch_menu = {}
local default_prog

local function readable(path)
    local file = io.open(path, "rb")
    if not file then return false end
    file:close()
    return true
end

-- install.cmd exposes only nvimrc-cmd on PATH, not MSYS2's Unix tools.
local function msys2_shell()
    local root = os.getenv("MSYS2_ROOT")
    if root and readable(root .. "/msys2_shell.cmd") then
        return root .. "/msys2_shell.cmd"
    end
    for entry in (os.getenv("PATH") or ""):gmatch("[^;]+") do
        local dir = entry:gsub('"', ""):gsub("\\", "/"):gsub("/+$", "")
        if dir:lower():match("/nvimrc%-cmd$") then
            local shell = dir:match("^(.*)/") .. "/msys2_shell.cmd"
            if readable(shell) then return shell end
        end
    end
end

if wezterm.target_triple:find("windows", 1, true) then
    local shell = msys2_shell()
    if shell then
        default_prog = { "cmd.exe", "/d", "/c", "call", shell, "-defterm", "-here", "-no-start", "-mingw64" }
        table.insert(launch_menu, { label = "MINGW64 / MSYS2", args = default_prog })
    else
        default_prog = { "cmd.exe" }
    end
    table.insert(launch_menu, { label = "CMD", args = { "cmd.exe" } })
    table.insert(launch_menu, { label = "PowerShell", args = { "powershell.exe", "-NoLogo" } })
end

-- Read aliases locally. Never pass SSH config text to a command shell.
local ssh_config = io.open(wezterm.home_dir .. "/.ssh/config", "r")
if ssh_config then
    local seen = {}
    for line in ssh_config:lines() do
        local hosts = line:match("^%s*[Hh][Oo][Ss][Tt][%s=]+([^#]+)")
        if hosts then
            for host in hosts:gmatch("%S+") do
                if host:match("^[%w_][%w_.-]*$") and not seen[host] then
                    seen[host] = true
                    table.insert(launch_menu, { label = "SSH " .. host, args = { "ssh", host } })
                end
            end
        end
    end
    ssh_config:close()
end

local mouse_bindings = {
    -- 右键粘贴
    {
        event = {Down = {streak = 1, button = "Right"}},
        mods = "NONE",
        action = wezterm.action {PasteFrom = "Clipboard"}
    },
    -- Change the default click behavior so that it only selects
    -- text and doesn't open hyperlinks
    {
        event = {Up = {streak = 1, button = "Left"}},
        mods = "NONE",
        action = wezterm.action {CompleteSelection = "PrimarySelection"}
    },
    -- and make CTRL-Click open hyperlinks
    {
        event = {Up = {streak = 1, button = "Left"}},
        mods = "CTRL",
        action = "OpenLinkAtMouseCursor"
    }
}

wezterm.on( "update-right-status", function(window)
    local date = wezterm.strftime("%Y-%m-%d %H:%M:%S ")
    window:set_right_status(
        wezterm.format(
            {
                {Text = date}
            }
        )
    )
end)

local mux = wezterm.mux
-- parameter cmd is need to prevent open wezterm here unexpected.
wezterm.on('gui-startup', function(cmd)
  local tab, pane, window = mux.spawn_window(cmd or {})
  window:gui_window():maximize()
end)

local window_padding = {
    left = '1.2cell',
    right = '0.5cell',
    top = '0.5cell',
    bottom = '0.5cell',
}

local catppuccin = dofile(wezterm.config_dir .. "/lua/catppuccin.lua").select("mocha")
local wallpaper = wezterm.config_dir .. "/wez1_bg.jpg"
local background
if readable(wallpaper) then
    background = {
        {
            source = { File = wallpaper },
            repeat_x = "Mirror",
            hsb = { brightness = 0.1 },
            opacity = 1.0,
            attachment = { Parallax = 0.2 },
        },
    }
end

return {
    use_fancy_tab_bar = false,
    detect_password_input = true,
    colors = catppuccin,
    -- color_scheme = "Batman",
    font_dirs = { "fonts" },
    font = wezterm.font "Hack Nerd Font",
    --window_decorations = "TITLE | RESIZE",
    -- window_decorations = "None",
    window_decorations = "INTEGRATED_BUTTONS|RESIZE",
    window_padding = window_padding,
    launch_menu = launch_menu,
    mouse_bindings = mouse_bindings,
    default_prog = default_prog,
    harfbuzz_features = {"calt=0", "clig=0", "liga=0"},
    keys = mykeys,
    background = background,
    front_end = "WebGpu",
    -- front_end = "OpenGL",
    window_background_opacity = 1.0
}
