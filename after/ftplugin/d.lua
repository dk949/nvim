require "utils".ftplugin(
    require "config.common".prog:with {
        formatprg = require("config.common.formatting").dPrg,
        ["@treesitter"] = { "highlight" },
    },
    function()
        require "utils.lsp".enableLspTools { config = "serve_d", mason = "serve-d" }
    end
)
