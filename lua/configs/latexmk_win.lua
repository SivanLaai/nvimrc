-- Run with nvim -l. Join the job BEFORE spawning latexmk so its children
-- (including the Perl process started by MiKTeX) cannot escape on editor exit.
local ffi = require("ffi")
ffi.cdef[[
  typedef struct {
    int64_t process_time, job_time;
    uint32_t flags;
    size_t min_working_set, max_working_set;
    uint32_t active_processes;
    uintptr_t affinity;
    uint32_t priority, scheduling;
    uint64_t io_counters[6];
    size_t process_memory, job_memory, peak_process, peak_job;
  } TexJobLimits;
  void * __stdcall CreateJobObjectA(void *, const char *);
  uint32_t __stdcall GetLastError(void);
  int __stdcall SetInformationJobObject(void *, int, void *, uint32_t);
  int __stdcall AssignProcessToJobObject(void *, void *);
  void * __stdcall GetCurrentProcess(void);
  void * __stdcall OpenProcess(uint32_t, int, uint32_t);
  uint32_t __stdcall WaitForSingleObject(void *, uint32_t);
]]
local win = ffi.load("kernel32")
local owner, name, program = tonumber(arg[1]), arg[2], arg[3]
local function check(ok, operation)
  if not ok then
    error(operation .. " failed (Windows error " .. win.GetLastError() .. ")")
  end
end

-- Keep non-inheritable handles for this script's lifetime. Watching both
-- handles also covers a shell being stopped independently of Neovim.
local editor = win.OpenProcess(0x100000, 0, owner) -- SYNCHRONIZE
local shell = win.OpenProcess(0x100000, 0, vim.uv.os_getppid())
local function alive()
  return editor ~= nil and shell ~= nil
    and win.WaitForSingleObject(editor, 0) == 258 -- WAIT_TIMEOUT
    and win.WaitForSingleObject(shell, 0) == 258
end
if not alive() then
  os.exit(1)
end

local last_error = win.GetLastError
local job = win.CreateJobObjectA(nil, name)
local err = last_error()
check(job ~= nil, "CreateJobObject")
if err == 183 then -- ERROR_ALREADY_EXISTS: another editor won the start race.
  io.stderr:write("VimTeX: this document is already being compiled in another editor.\n")
  os.exit(1)
end
local limits = ffi.new("TexJobLimits")
limits.flags = 0x2000 -- JOB_OBJECT_LIMIT_KILL_ON_JOB_CLOSE
check(win.SetInformationJobObject(job, 9, limits, ffi.sizeof(limits)) ~= 0, "SetInformationJobObject")
check(win.AssignProcessToJobObject(job, win.GetCurrentProcess()) ~= 0, "AssignProcessToJobObject")

-- Inherit VimTeX's output pipes so its progress, errors and viewer still work.
local result
local child, why = vim.uv.spawn(program, {
  args = vim.list_slice(arg, 4),
  stdio = { nil, 1, 2 },
  hide = true,
}, function(code) result = code end)
assert(child, why)
while not result and alive() do
  vim.wait(250, function() return result ~= nil end, 250)
end
os.exit(result or 1)
