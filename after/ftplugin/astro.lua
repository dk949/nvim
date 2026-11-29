local enableLspTools = require "utils.lsp".enableLspTools

---astro-ls doesn't start without a typescript SDK. Use the one from the project, or the one mason
---installs alongside the server
---@param root_dir string?
---@return string
local function findTsdk(root_dir)
    local tsdk = require("lspconfig.util").get_typescript_server_path(root_dir)
    -- Typescript 7 doesn't have the JS API
    for _, file in ipairs { "typescript.js", "tsserverlibrary.js" } do
        if tsdk ~= "" and vim.uv.fs_stat(vim.fs.joinpath(tsdk, file)) then return tsdk end
    end
    return vim.fn.expand("$MASON/packages/astro-language-server/node_modules/typescript/lib")
end

require "utils".ftplugin(
    require "config.common".prog:with({
        ["@treesitter"] = { "highlight" },
        formatexpr = require("config.common.formatting").lspExpr,
    }),
    function()
        enableLspTools({ config = "astro", mason = "astro-language-server" }, {
            override = {
                before_init = function(_, config)
                    config.init_options.typescript.tsdk = findTsdk(config.root_dir)
                end,
            }
        })
        enableLspTools({ config = "eslint", mason = "eslint-lsp" }, {
            override = { settings = { format = false } }
        })
        enableLspTools { config = "tailwindcss", mason = "tailwindcss-language-server" }
    end
)
