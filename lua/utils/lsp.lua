local lazy = require("lazy")
local pkg = require("utils.pkg")
local M = {}
local lsp = vim.lsp

local enabled_lsps = {}
local enabled_snippets = {}
local NONE_LSP = "@none"

---@alias Override vim.lsp.Config|fun(_:vim.lsp.Config?):vim.lsp.Config
---@alias SnippetFn fun():nil
---@alias LspSpec {config:string, mason:MasonSpec?}

---@class Config
---@field override Override?
---@field snippets SnippetFn?
---@field version string?
---@field force_mason boolean?

---Run `fn` once startup is done, so that it doesn't delay the first screen update
---@param fn fun():nil
local function afterStartup(fn)
    if vim.v.vim_did_enter == 1 then
        vim.schedule(fn)
    else
        vim.api.nvim_create_autocmd("VimEnter", { once = true, callback = function() vim.schedule(fn) end })
    end
end

---Snippet functions waiting for LuaSnip to be loaded
---@type SnippetFn[]
local pending_snippets = {}
---@type "unloaded"|"waiting"|"loaded"
local completion_state = "unloaded"

---@param ev vim.api.keyset.create_autocmd.callback_args
local function loadCompletion(ev)
    completion_state = "loaded"
    lazy.load({
        plugins = {
            "LuaSnip",
            "nvim-cmp",
            "cmp_luasnip",
            "cmp-nvim-lsp",
        }
    })
    -- XXX: has to happen before load_lazy_loaded, snippet functions may call filetype_extend
    for _, snippets in ipairs(pending_snippets) do snippets() end
    pending_snippets = {}
    -- LuaSnip loads snippets on FileType and BufWinEnter, which it missed for buffers that are already open
    for _, buf in ipairs(vim.api.nvim_list_bufs()) do
        if vim.api.nvim_buf_is_loaded(buf) then require("luasnip.loaders").load_lazy_loaded(buf) end
    end
    -- Autocmds created during an event don't run for that event
    for _, group in ipairs({ "cmp_nvim_lsp", "___cmp___" }) do
        vim.api.nvim_exec_autocmds("InsertEnter", { group = group, buffer = ev.buf, modeline = false })
    end
end

---Load completion and snippet plugins when insert mode is first entered
local function setupCompletion()
    if completion_state ~= "unloaded" then return end
    completion_state = "waiting"
    vim.api.nvim_create_autocmd("InsertEnter", { once = true, callback = loadCompletion })
end

---@param snippets SnippetFn
local function addSnippets(snippets)
    if completion_state == "loaded" then
        snippets()
    else
        table.insert(pending_snippets, snippets)
    end
end

---Load all required plugins and ensure the LSP is installed
---@param spec LspSpec
---@param conf Config
local function setupLSP(spec, conf)
    if spec.config ~= NONE_LSP then
        if conf.override then
            if type(conf.override) == "table" then
                vim.lsp.config(spec.config, conf.override)
            else
                vim.lsp.config[spec.config] = conf.override(vim.lsp.config[spec.config])
            end
        end
        vim.lsp.config(spec.config, {
            capabilities = require('cmp_nvim_lsp').default_capabilities()
        })
        lazy.load({ plugins = { "nvim-lspconfig", "mason.nvim", "nvim-navic" } })
        -- Also attaches to buffers which are already open
        vim.lsp.enable(spec.config)
    end
    if spec.config ~= NONE_LSP and spec.mason ~= false then
        local name_list
        if type(spec.mason) == "string" then
            name_list = { spec.mason --[[@as string]] }
        else
            name_list = spec.mason --[[@as (string[])]]
        end
        if not conf.force_mason then
            name_list = vim.iter(name_list):filter(function(name)
                return vim.fn.executable(name) == 0
            end):totable() --[[@as (string[])]]
        end
        if #name_list ~= 0 then pkg.ensureInstalled(name_list, conf.version) end
    end
end


---The LSP is set up after startup, completion and snippets when insert mode is first entered.
---@param lsp_name (LspSpec|string)?
---@param conf Config?
function M.enableLspTools(lsp_name, conf)
    if not lsp_name then lsp_name = NONE_LSP end
    if type(lsp_name) == "string" then lsp_name = { config = lsp_name, mason = lsp_name } end
    if not conf then conf = {} end
    setupCompletion()
    if not enabled_lsps[lsp_name.config] then
        enabled_lsps[lsp_name.config] = true
        if lsp_name.mason == nil then lsp_name.mason = lsp_name.config end
        afterStartup(function() setupLSP(lsp_name, conf) end)
    end
    if conf.snippets then
        local id = M.getFtpluginId(conf.snippets)
        if not enabled_snippets[id] then
            addSnippets(conf.snippets)
            enabled_snippets[id] = true
        end
    end
end

function M.toggleInlay()
    return function()
        lsp.inlay_hint.enable(not lsp.inlay_hint.is_enabled())
    end
end

function M.hover()
    return function()
        lsp.buf.hover({
            border = "rounded",
        })
    end
end

function M.getEnabledLSPs()
    return vim.tbl_keys(enabled_lsps)
end

---comment
---@param bufnr integer?
---@return boolean
function M.bufHasLSP(bufnr)
    if not bufnr then bufnr = vim.fn.bufnr() end
    return not vim.tbl_isempty(vim.lsp.get_clients { bufnr = bufnr })
end

---@param func function
---@return string
function M.getFtpluginId(func)
    local info = debug.getinfo(func, "S")
    if not info or not info.source then error("Could not get function source") end

    local source = info.source
    if source:sub(1, 1) ~= "@" then error("Expected function to be defined in a file!") end

    local path = source:sub(2)
    local name = path:match("([^/\\]+)$")
    return name:match("^(.*)%.%w+$") or name
end

return M
