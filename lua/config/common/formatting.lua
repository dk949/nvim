local M = {}

M.pythonPrg = "uv tool run ruff format --color never  -"
M.cmakePrg = "cmake-format - -o -"
M.fortranProg = "fprettify --silent"
M.zigPrg = "zig fmt --stdin"
M.rustPrg = "rustfmt --emit stdout"
M.lspExpr = "v:lua.vim.lsp.buf.format()"
M.prettierExpr = "v:lua.require'config.common.prettier'.formatexpr()"
M.goPrg = "goimports"
M.dPrg = "dfmt"
M.haskellPrg = "fourmolu -q --no-cabal"
M.jsonPrg = "jq --indent 2"
M.xmlPrg = "xmllint --format -"
M.shExpr =[[execute("norm! " .. v:lnum .. "G=" .. v:count .. "j")]]


return M
