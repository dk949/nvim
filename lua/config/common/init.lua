local format = require("config.common.format")
local utils = require("utils")

local prog = utils.newWithTable {
    signcolumn = "yes",
    formatoptions = format.prog,
    colorcolumn = "+1",
    textwidth = 110,
    wrap = false,
    ["@indentBlankline"] = true,
    ["@trailingWS"] = true,
}
local M = {
    prog = prog,
    json = prog:with {
        signcolumn           = "no",
        colorcolumn          = vim.NIL,
        ["@indentBlankline"] = false,
        tabstop              = 2,
        shiftwidth           = 2,
        softtabstop          = 2,
        expandtab            = true,
        ["@treesitter"]      = { { "highlight" }, install = "json" },
    },
    text = utils.newWithTable {
        formatoptions = format.text,
        textwidth = 80,
        wrap = true,
        linebreak = true,
        ["@trailingWS"] = true,
        ["@logicalLines"] = true,
    }
}

return M
