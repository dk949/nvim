local enableLspTools = require "utils.lsp".enableLspTools
require "utils".ftplugin(
    require "config.common".prog:with({
        ["@treesitter"] = { "highlight" },
        formatexpr = require("config.common.formatting").prettierExpr,
    }),
    function()
        require("config.common.prettier").warmUp()
        enableLspTools { config = "html", mason = "html-lsp" }
        enableLspTools { config = "tailwindcss", mason = "tailwindcss-language-server" }
    end
)
