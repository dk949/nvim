local M = {}

function M.confirm()
    if vim.fn.complete_info({ "selected" }).selected == -1 then
        return "<C-n><C-y>"
    end
    return "<C-y>"
end

---@param lhs string
---@param direction 1|-1
local function jump(lhs, direction)
    return function()
        if vim.snippet.active({ direction = direction }) then
            vim.snippet.jump(direction)
            return
        end
        local ok, ls = pcall(require, "luasnip")
        if ok and ls.locally_jumpable(direction) then
            ls.jump(direction)
            return
        end
        vim.api.nvim_feedkeys(vim.keycode(lhs), "n", false)
    end
end

M.jump_fwd = jump("<C-i>", 1)
M.jump_back = jump("<C-S-i>", -1)

return M
