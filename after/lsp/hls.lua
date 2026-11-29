-- Shared by after/ftplugin/{haskell,cabal}.lua, only the first one to run configures hls
---@type vim.lsp.Config
return {
    -- nvim-lspconfig doesn't include cabal
    filetypes = { "haskell", "lhaskell", "cabal" },
}
