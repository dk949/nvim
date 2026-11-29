require "utils".ftplugin(
    require "config.common".json:with {
        formatprg = require("config.common.formatting").jsonPrg,
    },
    function()
        require "utils.lsp".enableLspTools { config = "jsonls", mason = "json-lsp" }
    end
)
