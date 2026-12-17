-- Native insert mode completion
local M = {}

local SNIPPET_KIND = "Snippet"

---Words before the cursor, as `complete-functions` findstart expects
---@return integer
local function keywordStart()
    local line = vim.api.nvim_get_current_line():sub(1, vim.api.nvim_win_get_cursor(0)[2])
    local prefix = vim.fn.matchstr(line, [[\k*$]])
    return #line - #prefix
end

---@type table<integer, string>
local info_cache = {}

---@param snip LuaSnip.Snippet
---@return string
local function snippetInfo(snip)
    if info_cache[snip.id] then return info_cache[snip.id] end
    local parts = {}
    local desc = snip.description
    if type(desc) == "table" then desc = table.concat(desc, "\n") end
    if desc and desc ~= "" and desc ~= snip.trigger then table.insert(parts, desc) end
    local ok, doc = pcall(snip.get_docstring, snip)
    if ok and doc then
        if type(doc) == "table" then doc = table.concat(doc, "\n") end
        table.insert(parts, doc)
    end
    info_cache[snip.id] = table.concat(parts, "\n\n")
    return info_cache[snip.id]
end

---'completefunc' providing LuaSnip snippets for the current filetype.
---@param findstart integer
---@param base string
---@return integer|table
function M.luasnip_completefunc(findstart, base)
    if findstart == 1 then return keywordStart() end
    if base == "" then return {} end
    local ok, ls = pcall(require, "luasnip")
    if not ok then return {} end

    local items = {}
    for _, ft in ipairs(require("luasnip.util.util").get_snippet_filetypes()) do
        for _, snip in ipairs(ls.get_snippets(ft, { type = "snippets" })) do
            if not snip.hidden and not snip.regTrig and vim.startswith(snip.trigger, base) then
                table.insert(items, {
                    word = snip.trigger,
                    abbr = snip.trigger,
                    menu = snip.name ~= snip.trigger and snip.name or nil,
                    kind = SNIPPET_KIND,
                    info = snippetInfo(snip),
                    dup = 1,
                    user_data = { luasnip_id = snip.id },
                })
            end
        end
    end
    return items
end

---Expand LuaSnip snippet
local function expandAcceptedSnippet()
    if vim.v.event.reason ~= "accept" then return end
    local item = vim.v.completed_item
    local data = item and item.user_data
    if type(data) ~= "table" or not data.luasnip_id then return end

    local ls = require("luasnip")
    local snip = ls.get_id_snippet(data.luasnip_id)
    if not snip then return end
    local row, col = unpack(vim.api.nvim_win_get_cursor(0))
    vim.schedule(function()
        ls.snip_expand(snip, {
            clear_region = { from = { row - 1, col - #item.word }, to = { row - 1, col } },
        })
    end)
end

---@param item table complete-item
---@return integer
local function sourceRank(item)
    local data = item.user_data
    if type(data) ~= "table" then return 3 end
    if vim.tbl_get(data, "nvim", "lsp") then return 1 end
    if data.luasnip_id then return 2 end
    return 3
end

---Order: LSP, snippets, everything else
---@param a table
---@param b table
---@return boolean
local function compareItems(a, b)
    local rank_a, rank_b = sourceRank(a), sourceRank(b)
    if rank_a ~= rank_b then return rank_a < rank_b end
    if rank_a == 1 then
        local score_a, score_b = a._fuzzy_score or 0, b._fuzzy_score or 0
        if score_a ~= score_b then return score_a > score_b end
        local item_a, item_b = a.user_data.nvim.lsp.completion_item, b.user_data.nvim.lsp.completion_item
        local key_a = (item_a.sortText ~= "" and item_a.sortText) or item_a.label
        local key_b = (item_b.sortText ~= "" and item_b.sortText) or item_b.label
        return key_a < key_b
    end
    return a.word < b.word
end

---Use the LSP completion integration (snippet expansion, additional text
---edits such as auto-imports, docs in the popup) for a client in a buffer.
---@param client_id integer
---@param bufnr integer
local function enableLsp(client_id, bufnr)
    local client = vim.lsp.get_client_by_id(client_id)
    if client and client:supports_method("textDocument/completion") then
        vim.lsp.completion.enable(true, client_id, bufnr, { cmp = compareItems })
    end
end

local did_setup = false

function M.setup()
    if did_setup then return end
    did_setup = true

    -- Turned on by the first typed character, see the InsertCharPre autocmd below
    vim.o.autocomplete = false
    vim.o.completeopt = "menuone,noselect,popup,fuzzy"
    vim.o.completefunc = "v:lua.require'config.completion'.luasnip_completefunc"
    vim.o.complete = "o,F,.^10,w^5,b^5"
    vim.o.pumheight = 15

    local group = vim.api.nvim_create_augroup("native_completion", { clear = true })
    vim.api.nvim_create_autocmd("LspAttach", {
        group = group,
        callback = function(ev) enableLsp(ev.data.client_id, ev.buf) end,
    })
    vim.api.nvim_create_autocmd("CompleteDone", { group = group, callback = expandAcceptedSnippet })

    vim.api.nvim_create_autocmd("InsertCharPre", {
        group = group,
        callback = function() if not vim.o.autocomplete then vim.o.autocomplete = true end end,
    })
    vim.api.nvim_create_autocmd("InsertLeave", {
        group = group,
        callback = function() vim.o.autocomplete = false end,
    })

    for _, client in ipairs(vim.lsp.get_clients()) do
        for bufnr in pairs(client.attached_buffers) do enableLsp(client.id, bufnr) end
    end

    require("config.keymap").cmp:defaultApply()
end

return M
