-- The SumatraPDF launcher runs this with nvim -l. Keep filenames out of Ex commands.
local file, line = arg[1], tonumber(arg[2])
if not file or not line or line < 1 then
  return
end

vim.opt.runtimepath:prepend(vim.fn.stdpath("data") .. "/lazy/vimtex")
local servers = vim.fn["vimtex#cache#path"]("nvim_servernames.log")
if vim.fn.filereadable(servers) == 0 then
  return
end

local function wezterm_parent(pid)
  for _ = 1, 12 do
    local proc = vim.api.nvim_get_proc(pid)
    if not proc or not proc.name then
      return
    end
    if proc.name:lower() == "wezterm-gui.exe" then
      return pid
    end
    pid = proc.ppid
    if not pid or pid == 0 then
      return
    end
  end
end

-- SumatraPDF and the editor can disagree on both case and separators.
-- Compare full paths, then give VimTeX the exact spelling it uses locally.
local function key(path)
  return vim.fn.tolower(vim.fs.normalize(path, { expand_env = false }))
end

local target = key(vim.fn.resolve(file))
local function project_source(channel)
  -- Run paths#join in the editor: MSYS2 Bash and CMD have different 'shellslash'.
  local query = "map(vimtex#state#list_all(), {_, p -> ["
    .. "has_key(get(p, 'compiler', {}), 'is_running') && p.compiler.is_running(),"
    .. "map(p.get_sources(#{refresh: v:true}), {_, x -> vimtex#paths#join(p.root, x)})]})"
  local projects = vim.rpcrequest(channel, "nvim_eval", query)
  local fallback
  for _, project in ipairs(projects) do
    local running, sources = unpack(project)
    for _, source in ipairs(sources) do
      if key(source) == target then
        if running == 1 then
          return source, true
        end
        fallback = source
      end
    end
  end
  return fallback, false
end

local function jump(channel, source)
  local result = vim.rpcrequest(channel, "nvim_call_function", "vimtex#view#inverse_search", { line, source, 0 })
  if result ~= 0 then
    return false
  end
  local pid, pane, socket = unpack(vim.rpcrequest(channel, "nvim_eval",
    "[getpid(), $WEZTERM_PANE, $WEZTERM_UNIX_SOCKET]"))
  local gui = wezterm_parent(pid)
  if gui then
    local cli = vim.fn.exepath("wezterm.exe")
    if pane:match("^%d+$") and socket ~= "" and cli ~= "" then
      local ok, task = pcall(vim.system, { cli, "cli", "activate-pane", "--pane-id", pane }, {
        env = { WEZTERM_UNIX_SOCKET = socket },
      })
      if ok then
        task:wait(1000)
      end
    end
    -- Only the launcher, a direct child of SumatraPDF, requests window focus.
    io.stdout:write(tostring(gui), "\n")
  end
  return true
end

-- A second editor can have the same project open without owning its watcher.
-- Try running compilers first, then idle matches in reverse registration order.
local idle = {}
local function try_server(server, source)
  local ok, channel = pcall(vim.fn.sockconnect, "pipe", server, { rpc = true })
  if not ok or channel <= 0 then
    return false
  end
  local success, matched = pcall(function()
    if not source then
      local path, running = project_source(channel)
      if not path then
        return false
      end
      if not running then
        table.insert(idle, { server, path })
        return false
      end
      source = path
    end
    return jump(channel, source)
  end)
  vim.fn.chanclose(channel)
  return success and matched
end

for _, server in ipairs(vim.fn.reverse(vim.fn.readfile(servers))) do
  if try_server(server) then return end
end
for _, match in ipairs(idle) do
  if try_server(unpack(match)) then return end
end
