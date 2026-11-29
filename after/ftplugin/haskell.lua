require "utils".ftplugin(
    require "config.common".prog:with {
        formatprg = require("config.common.formatting").haskellPrg,
        ["@treesitter"] = { "highlight" },
    },
    function()
        -- hls has to match the project's GHC version, so it's managed outside of mason
        require "utils.lsp".enableLspTools { config = "hls", mason = false }
    end
)
