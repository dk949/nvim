require "utils".ftplugin(
    require "config.common".json:with {
    },
    function()
        require "utils.lsp".enableLspTools { config = "jsonls", mason = "json-lsp" }
    end
)
