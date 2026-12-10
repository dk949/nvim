require "utils".ftplugin(
    require "config.common".text:with {
        formatexpr = "",
        ["@treesitter"] = { "highlight" },
        ["@notesComment"] = true,
        ["@logicalLines"] = vim.NIL,
    },
    function() require "utils.lsp".enableLspTools() end
)

require "utils.plugins".loadInFtplugin { "lwn.nvim", "bullets.vim", "image.nvim" }
