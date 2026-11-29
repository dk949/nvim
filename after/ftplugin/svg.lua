require "utils".ftplugin(
    require "config.common".prog:with {
        formatprg = require("config.common.formatting").xmlPrg,
        -- Default ftplugin sets formatexpr, which takes precedence over formatprg
        formatexpr = "",
        ["@treesitter"] = { { "highlight" }, install = "xml" },
    }
)
