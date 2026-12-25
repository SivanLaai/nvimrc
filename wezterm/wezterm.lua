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

-- On Windows the reported foreground process can be a child such as texlab.
-- Walk its parents only when the PID changes, outside the title callbacks.
local windows = wezterm.target_triple:find("windows", 1, true)
local function update_editor(pane)
    local key = "nvimrc_pane_" .. pane:pane_id()
    local proc = pane:get_foreground_process_info()
    if not proc then
        wezterm.GLOBAL[key] = nil
        return
    end
    local cached = wezterm.GLOBAL[key]
    if cached and cached.pid == proc.pid then return end

    local current = proc
    local in_nvim = false
    for _ = 1, 8 do
        if not current then break end
        if current.name:lower() == "nvim.exe" then
            in_nvim = true
            break
        end
        if current.ppid == 0 or current.ppid == wezterm.procinfo.pid() then break end
        current = wezterm.procinfo.get_info_for_pid(current.ppid)
    end
    wezterm.GLOBAL[key] = { pid = proc.pid, in_nvim = in_nvim }
end

local function program_name(pane)
    local cached = windows and wezterm.GLOBAL["nvimrc_pane_" .. pane.pane_id]
    if cached and cached.in_nvim then return "nvim" end
    local name = (pane.foreground_process_name or ""):match("[^/\\]+$") or ""
    return (name:gsub("%.[Ee][Xx][Ee]$", ""))
end

-- Use the active pane in each tab, including when focus moves between splits.
local function folder_title(tab)
    if tab.tab_title and tab.tab_title ~= "" then
        return tab.tab_title
    end

    local pane = tab.active_pane
    local cwd = pane.current_working_dir
    if cwd then
        -- Url.file_path decodes spaces and UTF-8. Older builds pass a URI string.
        local path = cwd.file_path or tostring(cwd):gsub("%%(%x%x)", function(hex)
            return string.char(tonumber(hex, 16))
        end)
        local name = path:match("([^/\\]+)[/\\]*$") or "/"
        if name:match("^%a:$") then return name .. "\\" end
        return (name:gsub("%c", " "))
    end
end

local function pane_title(tab)
    local folder = folder_title(tab)
    local program = program_name(tab.active_pane)
    if not folder then return program ~= "" and program or "Terminal" end
    if program == "" or folder == program then return folder end
    return folder .. " · " .. program
end

wezterm.on("format-tab-title", function(tab, _, _, _, _, max_width)
    local title = tab.tab_title
    if not title or title == "" then title = pane_title(tab) end
    local text = string.format(" %d · %s ", tab.tab_index + 1, title)
    if wezterm.column_width(text) > max_width then
        text = wezterm.truncate_right(text, math.max(0, max_width - 1)) .. "…"
    end
    return { { Text = text } }
end)

wezterm.on("format-window-title", function(tab)
    return pane_title(tab)
end)

wezterm.on("update-status", function(window, pane)
    if windows then pcall(update_editor, pane) end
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
    tab_max_width = 32,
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
