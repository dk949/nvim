local M = {}

local ns_id = vim.api.nvim_create_namespace("notes_comment")
local group = vim.api.nvim_create_augroup("NotesCommentHighlight", { clear = true })

local DEBOUNCE_MS = 100
---@type table<integer, uv.uv_timer_t> map: bufnr -> pending highlight
local timers = {}

---@class NotesComment.Opts
---@field hl_group string
local default_opts = {
    hl_group = "Comment",
}

local _q = nil
local function get_ts_query()
    if _q then return _q end

    local ok, q = pcall(vim.treesitter.query.parse, "markdown", "(paragraph) @para")
    if ok and q then
        _q = q

        return q
    end

    return nil
end

---@param bufnr integer
---@return TSNode?
local function get_root(bufnr)
    local ok, parser = pcall(vim.treesitter.get_parser, bufnr, "markdown")
    if not ok or not parser then return nil end
    local trees = parser:parse()
    return trees and trees[1] and trees[1]:root()
end

---Make sure that `row` starts a paragraph, i.e. it's not inside of a code block, etc.
---@param bufnr integer
---@param root TSNode
---@param ts_query vim.treesitter.Query
---@param row integer
---@return boolean
local function starts_paragraph(bufnr, root, ts_query, row)
    for _, node in ts_query:iter_captures(root, bufnr, row, row + 1) do
        if node:start() == row then return true end
    end
    return false
end

---@param bufnr integer
---@param opts NotesComment.Opts
local function highlight_buffer(bufnr, opts)
    vim.api.nvim_buf_clear_namespace(bufnr, ns_id, 0, -1)

    local lines = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
    ---@type vim.treesitter.Query?, TSNode?
    local ts_query, root

    for i, first_line in ipairs(lines) do
        local open = first_line:match("^(:::+)[ \t]*notes[ \t]*$")
        if not open then goto continue end

        -- Most buffers have no notes, only parse if there is something to check
        if not root then
            ts_query, root = get_ts_query(), get_root(bufnr)
            if not ts_query or not root then return end
        end
        ---@cast ts_query -?
        if not starts_paragraph(bufnr, root, ts_query, i - 1) then goto continue end

        local closing_pat = "^" .. open .. "[ \t]*$"
        for j = i + 1, #lines do
            if lines[j]:match(closing_pat) then
                vim.api.nvim_buf_set_extmark(bufnr, ns_id, i - 1, 0, {
                    hl_group = opts.hl_group,
                    end_row = j,
                    end_col = 0,
                    priority = vim.hl.priorities.user,
                    strict = false, -- the block may end on the last line
                })
                break
            end
        end
        ::continue::
    end
end

---@param bufnr integer
local function cancel(bufnr)
    local timer = timers[bufnr]
    timers[bufnr] = nil
    if timer and not timer:is_closing() then timer:close() end
end

---Parsing is too slow to do on every key press. Existing highlights move with the text in the meantime.
---@param bufnr integer
---@param opts NotesComment.Opts
local function highlight_debounced(bufnr, opts)
    cancel(bufnr)
    local timer
    timer = vim.defer_fn(function()
        if timers[bufnr] ~= timer then return end
        timers[bufnr] = nil
        if vim.api.nvim_buf_is_loaded(bufnr) then pcall(highlight_buffer, bufnr, opts) end
    end, DEBOUNCE_MS)
    timers[bufnr] = timer
end

---@param buf integer
---@param user_opts NotesComment.Opts?
---@return string
function M.setup(buf, user_opts)
    local opts = vim.tbl_deep_extend("force", default_opts, user_opts or {})

    vim.api.nvim_clear_autocmds({ group = group, buffer = buf })
    vim.b.notes_comment_highlight_buf = buf

    vim.api.nvim_create_autocmd(
        { "BufReadPost", "BufWritePost", "InsertLeave", "BufEnter" },
        {
            group = group,
            buffer = buf,
            callback = function(args)
                cancel(args.buf)
                pcall(highlight_buffer, args.buf, opts)
            end,
        })

    vim.api.nvim_create_autocmd({ "TextChanged", "TextChangedI" }, {
        group = group,
        buffer = buf,
        callback = function(args) highlight_debounced(args.buf, opts) end,
    })

    return [[call v:lua.require("config.common.notes_comment").undo()]]
end

---@param buf integer?
function M.clear(buf)
    vim.api.nvim_buf_clear_namespace(buf or 0, ns_id, 0, -1)
end

function M.undo()
    local buf = vim.b.notes_comment_highlight_buf
    if not buf then return end
    vim.api.nvim_clear_autocmds({ group = group, buffer = buf })
    cancel(buf)
    M.clear(buf)
    vim.b.notes_comment_highlight_buf = nil
end

return M
