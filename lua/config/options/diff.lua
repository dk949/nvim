local ut = require("utils")
vim.opt.diffopt:append("vertical")
vim.opt.diffopt:append("followwrap")

local function wrap_diff_windows()
    for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
        if vim.wo[win].diff then vim.wo[win].wrap = true end
    end
end

ut.withAugroup("diff_wrap", function(grp)
    local opt_set = vim.api.nvim_create_autocmd("OptionSet", {
        group = grp,
        pattern = "diff",
        callback = wrap_diff_windows,
    })
    -- nvim -d / git difftool (OptionSet doesn't fire at startup),
    -- and BufWinEnter runs after FileType, so it wins over ftplugins
    local startup = vim.api.nvim_create_autocmd({ "VimEnter", "BufWinEnter", "DiffUpdated" }, {
        group = grp,
        callback = wrap_diff_windows,
    })
    return opt_set, startup
end)
