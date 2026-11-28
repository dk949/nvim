return function()
    local ts = require("nvim-treesitter")
    ts.install({"comment", "doxygen", "regex"})
end
