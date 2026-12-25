-- Reuses VSCodium's tasks.json and launch configurations inside Neovim.
local M = {}

local user_dir = vim.fn.expand("~/.config/VSCodium/User")

local function warn(msg)
  vim.notify(msg, vim.log.levels.WARN)
end

-- VSCodium's JSON allows comments and trailing commas
local function read_json(path)
  if vim.fn.filereadable(path) == 0 then return nil end
  local text = table.concat(vim.fn.readfile(path), "\n")
  local out, i, n = {}, 1, #text
  while i <= n do
    local c, two = text:sub(i, i), text:sub(i, i + 1)
    if c == '"' then
      local j = i + 1
      while j <= n and text:sub(j, j) ~= '"' do
        j = j + (text:sub(j, j) == "\\" and 2 or 1)
      end
      out[#out + 1] = text:sub(i, j)
      i = j + 1
    elseif two == "//" then
      i = text:find("\n", i, true) or n + 1
    elseif two == "/*" then
      local _, e = text:find("*/", i + 2, true)
      i = (e or n) + 1
    else
      if c == "}" or c == "]" then
        -- drop a trailing comma before a closing bracket
        for k = #out, 1, -1 do
          if not out[k]:match("^%s$") then
            if out[k] == "," then table.remove(out, k) end
            break
          end
        end
      end
      out[#out + 1] = c
      i = i + 1
    end
  end
  local ok, data = pcall(vim.json.decode, table.concat(out), { luanil = { object = true, array = true } })
  if not ok then
    warn("Could not parse " .. path .. ": " .. data)
    return nil
  end
  return data
end

local function expand(value)
  if type(value) == "table" then
    local t = {}
    for k, v in pairs(value) do t[k] = expand(v) end
    return t
  end
  if type(value) ~= "string" then return value end
  local cwd = vim.fn.getcwd()
  local vars = {
    workspaceFolder = cwd,
    workspaceFolderBasename = vim.fn.fnamemodify(cwd, ":t"),
    file = vim.fn.expand("%:p"),
    fileDirname = vim.fn.expand("%:p:h"),
    fileBasename = vim.fn.expand("%:t"),
    fileBasenameNoExtension = vim.fn.expand("%:t:r"),
  }
  return (value:gsub("%${(%w+)}", function(name) return vars[name] end))
end

-- Project entries come first and replace global ones with the same name
local function merge(project, global, key)
  local result, seen = {}, {}
  for _, list in ipairs({ project or {}, global or {} }) do
    for _, item in ipairs(list) do
      local name = item[key]
      if name and not seen[name] then
        seen[name] = true
        result[#result + 1] = item
      end
    end
  end
  return result
end

local function tasks()
  local project = read_json(vim.fn.getcwd() .. "/.vscode/tasks.json") or {}
  local global = read_json(user_dir .. "/tasks.json") or {}
  return merge(project.tasks, global.tasks, "label")
end

local function configurations()
  local project = read_json(vim.fn.getcwd() .. "/.vscode/launch.json") or {}
  local settings = read_json(user_dir .. "/settings.json") or {}
  return merge(project.configurations, (settings.launch or {}).configurations, "name")
end

---------------------------------------------------------------- tasks

local function run_task(task, on_success)
  task = expand(task)
  if not task.command then
    return warn("Task '" .. task.label .. "' has no command (unsupported task type)")
  end
  local cmd
  if task.args then
    cmd = { task.command }
    vim.list_extend(cmd, task.args)
  else
    cmd = { "sh", "-c", task.command }
  end

  vim.cmd("silent! wall")
  vim.notify("Running task: " .. task.label)
  local cwd = (task.options or {}).cwd or vim.fn.getcwd()

  local ok, err = pcall(vim.system, cmd, { cwd = cwd, text = true }, vim.schedule_wrap(function(r)
    local output = (r.stdout or "") .. (r.stderr or "")
    vim.fn.setqflist({}, " ", {
      title = task.label,
      lines = vim.split(output, "\n", { trimempty = true }),
      efm = "%f:%l:%c: %trror: %m,%f:%l:%c: fatal %trror: %m,%f:%l:%c: %tarning: %m,%f:%l:%c: %m,%+G%.%#",
    })
    local has_messages = vim.iter(vim.fn.getqflist()):any(function(e) return e.valid == 1 and e.bufnr > 0 end)
    if r.code ~= 0 then
      vim.cmd("botright copen")
      warn("Task failed: " .. task.label)
    else
      if has_messages then vim.notify("Built with warnings (:copen to see them)") end
      if on_success then on_success() end
    end
  end))
  if not ok then warn("Could not start task: " .. err) end
end

local function find_task(label)
  for _, task in ipairs(tasks()) do
    if task.label == label then return task end
  end
end

function M.build()
  local list = tasks()
  for _, task in ipairs(list) do
    if type(task.group) == "table" and task.group.isDefault then
      return run_task(task)
    end
  end
  M.pick_task()
end

function M.pick_task()
  vim.ui.select(tasks(), {
    prompt = "Run task",
    format_item = function(t) return t.label end,
  }, function(task)
    if task then run_task(task) end
  end)
end

---------------------------------------------------------------- debugging

local last

local function start(config)
  last = config
  local c = expand(config)
  c.program = c.program or c.target -- "target" is the gdb extension's name
  local args = c.args or c.arguments
  if type(args) == "string" then args = vim.split(args, "%s+", { trimempty = true }) end
  c.args = args
  c.cwd = c.cwd or vim.fn.getcwd()
  local label = c.preLaunchTask
  c.target, c.arguments, c.preLaunchTask, c.valuesFormatting = nil, nil, nil, nil

  local function launch() require("dap").run(c) end
  if not label then return launch() end
  local task = find_task(label)
  if not task then return warn("No task called '" .. label .. "'") end
  run_task(task, launch)
end

function M.pick_config()
  vim.ui.select(configurations(), {
    prompt = "Debug",
    format_item = function(c) return c.name end,
  }, function(config)
    if config then start(config) end
  end)
end

-- F5: continue if paused, otherwise rerun the last configuration or pick one
function M.continue()
  if require("dap").session() then
    require("dap").continue()
  elseif last then
    start(last)
  else
    M.pick_config()
  end
end

---------------------------------------------------------------- templates

local function write_if_missing(path, data)
  if not data or vim.fn.filereadable(path) == 1 then return false end
  vim.fn.mkdir(vim.fn.fnamemodify(path, ":h"), "p")
  vim.fn.writefile(vim.split(vim.json.encode(data, { indent = "  " }), "\n"), path)
  return true
end

function M.init_project()
  local dir = vim.fn.getcwd() .. "/.vscode/"
  local settings = read_json(user_dir .. "/settings.json") or {}
  local a = write_if_missing(dir .. "tasks.json", read_json(user_dir .. "/tasks.json"))
  local b = write_if_missing(dir .. "launch.json", settings.launch)
  if a or b then vim.notify("Copied global VSCodium config into .vscode/") end
end

local function looks_like_c_project()
  local cwd = vim.fn.getcwd()
  if cwd == vim.env.HOME then return false end
  for name, kind in vim.fs.dir(cwd) do
    if kind == "file" and (name == "Makefile" or name == "CMakeLists.txt" or name:match("%.c$") or name:match("%.cpp$")) then
      return true
    end
  end
  return false
end

function M.setup()
  vim.api.nvim_create_user_command("VscodeInit", M.init_project, {})
  local function auto()
    if looks_like_c_project() then M.init_project() end
  end
  if vim.v.vim_did_enter == 1 then auto() else
    vim.api.nvim_create_autocmd("VimEnter", { once = true, callback = auto })
  end
end

return M
