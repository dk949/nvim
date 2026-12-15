local utils = require("utils")

utils.withAugroup("hlyank", function(grp)
    return vim.api.nvim_create_autocmd("TextYankPost", {
        callback = function()
            vim.hl.hl_op { timeout = 1000 }
        end,
        group = grp,
    })
end)
