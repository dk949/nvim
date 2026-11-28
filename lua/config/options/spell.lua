-- Setting both 'spell' and 'spelllang' loads the spell file, which is slow. 'spell' can be set straight away
-- (so that ftplugins can override it), as long as 'spelllang' is empty until startup is done.
local LANG = "en_gb"

vim.o.spelllang = ""
vim.o.spell = true

vim.api.nvim_create_autocmd("VimEnter", {
    once = true,
    callback = vim.schedule_wrap(function()
        vim.go.spelllang = LANG
        for _, buf in ipairs(vim.api.nvim_list_bufs()) do
            if vim.bo[buf].spelllang == "" then vim.bo[buf].spelllang = LANG end
        end
    end),
})
