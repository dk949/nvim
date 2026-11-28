local M = {}

---Run `fn` once startup is done, so that it doesn't delay the first screen update
---@param fn fun():nil
function M.after(fn)
    if vim.v.vim_did_enter == 1 then
        vim.schedule(fn)
    else
        vim.api.nvim_create_autocmd("VimEnter", { once = true, callback = function() vim.schedule(fn) end })
    end
end

return M
