local log = require("utils.log")
local M = {}

local TIMEOUT_MS = 10000
-- Anything in $HOME itself doesn't belong to a project
local HOME = vim.fs.normalize("~")
local WORKER = vim.fs.joinpath(vim.fs.dirname(debug.getinfo(1, "S").source:sub(2)), "prettier_worker.mjs")

---@class Prettier
---@field dir string where the prettier package is installed
---@field cwd string project root
---@field need_config boolean only use prettier if it's configured

---@class PrettierResponse
---@field id integer
---@field output string?
---@field skip ("ignored"|"parser"|"unconfigured")?
---@field error string?
---@field restart boolean?

---@class PrettierWorker
---@field proc vim.SystemObj
---@field responses table<integer, PrettierResponse>
---@field exited boolean
---@field stderr string

---@type table<string, PrettierWorker>
local workers = {}
local last_id = 0

---Is prettier listed as a dependency in any of the parent package.json files
---@param dir string
---@return boolean
local function isDependency(dir)
    local files = vim.fs.find("package.json", {
        path = dir,
        upward = true,
        stop = HOME,
        type = "file",
        limit = math.huge,
    })
    return vim.iter(files):any(function(file)
        local ok, pkg = pcall(function()
            return vim.json.decode(require("utils.fs").readFile(file))
        end)
        if not ok or type(pkg) ~= "table" then return false end
        return vim.iter({ "dependencies", "devDependencies" }):any(function(key)
            return type(pkg[key]) == "table" and pkg[key].prettier ~= nil
        end)
    end)
end

---Prettier installed in the project the file belongs to
---@param file string
---@return Prettier?
local function findLocal(file)
    for parent in vim.fs.parents(file) do
        if parent == HOME then return nil end
        local dir = vim.fs.joinpath(parent, "node_modules", "prettier")
        if vim.uv.fs_stat(vim.fs.joinpath(dir, "package.json")) then
            return { dir = dir, cwd = parent, need_config = false }
        end
    end
end

---Prettier in $PATH, as long as the project is set up to use it
---@param file string
---@return Prettier?
local function findGlobal(file)
    local exe = vim.fn.exepath("prettier")
    local real = exe ~= "" and vim.uv.fs_realpath(exe)
    if not real then return nil end
    local pkg = vim.fs.root(real, "package.json")
    if not pkg then return nil end
    local dir = vim.fs.dirname(file)
    -- .prettierignore is looked up in the cwd
    local cwd = vim.fs.root(dir, { ".prettierignore", "package.json", ".git" }) or dir
    return { dir = pkg, cwd = cwd, need_config = not isDependency(dir) }
end

---@param buf integer
---@return Prettier? prettier nil if prettier is not available for this buffer
---@return string file
local function find(buf)
    local file = vim.api.nvim_buf_get_name(buf)
    if file == "" or vim.bo[buf].buftype ~= "" then return nil, file end
    file = vim.fs.normalize(vim.fs.abspath(file))
    -- File might be in a directory which hasn't been created yet
    if vim.fn.isdirectory(vim.fs.dirname(file)) == 0 then return nil, file end
    if vim.fn.executable("node") == 0 then return nil, file end
    return findLocal(file) or findGlobal(file), file
end

---@param prettier Prettier
---@return string
local function workerKey(prettier)
    return table.concat({ prettier.dir, prettier.cwd, tostring(prettier.need_config) }, "\n")
end

---Get the running worker for the project, or start one
---@param prettier Prettier
---@return PrettierWorker
local function getWorker(prettier)
    local key = workerKey(prettier)
    local worker = workers[key]
    if worker and not worker.exited then return worker end

    worker = { responses = {}, exited = false, stderr = "" }
    local pending = ""
    worker.proc = vim.system({ "node", WORKER, prettier.dir, tostring(prettier.need_config) }, {
        cwd = prettier.cwd,
        stdin = true,
        env = { NO_COLOR = "1" },
        stdout = function(_, data)
            if not data then return end
            local lines = vim.split(pending .. data, "\n", { plain = true })
            pending = table.remove(lines)
            for _, line in ipairs(lines) do
                local res = vim.json.decode(line)
                worker.responses[res.id] = res
            end
        end,
        -- Only used if the worker crashes
        stderr = function(_, data)
            if data then worker.stderr = (worker.stderr .. data):sub(-2000) end
        end,
    }, function() worker.exited = true end)
    workers[key] = worker
    return worker
end

---@param worker PrettierWorker
---@param file string
---@param text string
---@return integer id
local function send(worker, file, text)
    last_id = last_id + 1
    worker.proc:write(vim.json.encode({ id = last_id, file = file, text = text }) .. "\n")
    return last_id
end

---@param prettier Prettier
local function stop(prettier)
    local key = workerKey(prettier)
    if workers[key] then workers[key].proc:kill("sigterm") end
    workers[key] = nil
end

---@param prettier Prettier
---@param file string
---@param text string
---@return PrettierResponse
local function request(prettier, file, text)
    local worker = getWorker(prettier)
    local id = send(worker, file, text)
    -- fast_only, so that nothing can change the buffer in the meantime
    local ok, reason = vim.wait(TIMEOUT_MS, function()
        return worker.responses[id] ~= nil or worker.exited
    end, 2, true)
    local res = worker.responses[id]
    -- Responses to warmUp are never read
    worker.responses = {}
    if res then return res end
    stop(prettier)
    if not ok then return { id = id, error = reason == -2 and "interrupted" or "timed out" } end
    return { id = id, error = worker.stderr ~= "" and worker.stderr or "worker exited" }
end

---@param buf integer
---@param new string[]
local function replaceLines(buf, new)
    local old = vim.api.nvim_buf_get_lines(buf, 0, -1, true)
    local hunks = vim.text.diff(
        table.concat(old, "\n") .. "\n",
        table.concat(new, "\n") .. "\n",
        { result_type = "indices" }
    ) --[[@as integer[][] ]]
    -- Only touch what changed, to preserve marks. Bottom up, so that line numbers stay valid
    for _, hunk in ipairs(vim.iter(hunks):rev():totable()) do
        local old_start, old_count, new_start, new_count = unpack(hunk)
        -- With no old lines, hunk is an insertion *after* old_start
        local first = old_count == 0 and old_start or old_start - 1
        local lines = vim.list_slice(new, new_start, new_start + new_count - 1)
        vim.api.nvim_buf_set_lines(buf, first, first + old_count, true, lines)
    end
end

---@param buf integer
---@return boolean handled false if prettier is not available for this buffer
local function format(buf)
    local prettier, file = find(buf)
    if not prettier then return false end

    local text = table.concat(vim.api.nvim_buf_get_lines(buf, 0, -1, true), "\n") .. "\n"
    local res = request(prettier, file, text)
    if res.restart then
        stop(prettier)
        res = request(prettier, file, text)
    end
    if res.skip == "ignored" then return true end
    if res.skip then return false end
    if not res.output then
        -- Not falling back to LSP, it would format the file in a different style
        log.warn("Prettier failed: ", vim.trim(res.error or "unknown error"))
        return true
    end
    local output = res.output:gsub("\r\n", "\n"):gsub("\n$", "")
    replaceLines(buf, vim.split(output, "\n", { plain = true }))
    return true
end

---Start prettier for the current buffer in the background, so that the first format is fast
function M.warmUp()
    local buf = vim.api.nvim_get_current_buf()
    require("utils.startup").after(function()
        if not vim.api.nvim_buf_is_valid(buf) then return end
        local prettier, file = find(buf)
        -- Formatting also loads the parser and plugins
        if prettier then send(getWorker(prettier), file, "\n") end
    end)
end

---Format the whole buffer with prettier if the project uses it, otherwise with LSP
---@return integer
function M.formatexpr()
    -- Automatic formatting while typing, use the internal formatter
    if vim.fn.mode():match("^[iR]") then return 1 end
    if not format(vim.api.nvim_get_current_buf()) then vim.lsp.buf.format() end
    return 0
end

return M
