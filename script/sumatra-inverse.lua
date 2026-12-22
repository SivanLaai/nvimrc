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

-- VimTeX compares full source paths case-sensitively. On Windows, project.nvim
-- may store e:\... while SyncTeX reports E:\... for the very same file.
local function project_source(channel)
  local projects = vim.rpcrequest(channel, "nvim_eval",
    "map(vimtex#state#list_all(), {_, p -> [p.root, p.get_sources()]})")
  local target = vim.fn.tolower(vim.fn.resolve(file))
  for _, project in ipairs(projects) do
    local root, sources = unpack(project)
    for _, relative in ipairs(sources) do
      local source = vim.fn["vimtex#paths#join"](root, relative)
      if vim.fn.tolower(source) == target then
        return source
      end
    end
  end
end

local function jump(channel)
  local function inverse(path)
    return vim.rpcrequest(channel, "nvim_call_function", "vimtex#view#inverse_search", { line, path, 0 })
  end

  local result = inverse(file)
  if result == -2 and vim.fn.has("win32") == 1 then
    -- Retry only a complete path found in this instance's own project list.
    local source = project_source(channel)
    if source then
      result = inverse(source)
    end
  end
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

-- Prefer the most recently registered instance. Ignore closed server pipes.
for _, server in ipairs(vim.fn.reverse(vim.fn.readfile(servers))) do
  local ok, channel = pcall(vim.fn.sockconnect, "pipe", server, { rpc = true })
  if ok and channel > 0 then
    local success, matched = pcall(jump, channel)
    vim.fn.chanclose(channel)
    if success and matched then
      break
    end
  end
end
