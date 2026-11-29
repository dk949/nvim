require "utils".ftplugin(
    require "config.common".json:with {
        formatexpr = require("config.common.formatting").lspExpr,
    },
    function()
        require "utils.lsp".enableLspTools { config = "jsonls", mason = "json-lsp" }
    end
)
