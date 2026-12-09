local M = {}

function M.visualEval()
    return function()
        local lines = vim.fn.getregion(vim.fn.getpos('v'), vim.fn.getpos('.'), { type = vim.fn.mode() })
        vim.api.nvim_feedkeys(vim.keycode("<Esc>"), "nx", false)
        local expr = vim.trim(table.concat(vim.tbl_map(vim.trim, lines), " "))
        if expr ~= "" then vim.cmd("VimspectorEval " .. expr) end
    end
end

return M
