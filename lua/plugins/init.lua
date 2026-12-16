local plugutils = require "utils.plugins"
return {
    {
        "folke/tokyonight.nvim",
        laze = false,
        priority = 1000,
        config = { style = require("config.theme").style },
    },
    {
        "dk949/flatten.nvim",
        lazy = false,
        opts = require("config.plugins.flatten"),
        priority = 1000,
    },
    {
        "nvim-tree/nvim-web-devicons",
        lazy = true,
        opts = {}
    },
    {
        'stevearc/oil.nvim',
        lazy = false,
        opts = require("config.plugins.oil")
    },
    {
        "dk949/telescope-oil-columns",
        lazy = true,
        dependencies = { "nvim-lua/plenary.nvim" },
    },
    {
        "dk949/oil-git-status.nvim",
        config = require("config.plugins.oil_git_status")
    },
    {
        "lewis6991/gitsigns.nvim",
        lazy = true,
        opts = require("config.plugins.gitsigns")
    },
    {
        "godlygeek/tabular",
        lazy = true,
        cmd = "Tabularize"
    },
    {
        "tpope/vim-surround",
        lazy = false,
    },
    {
        "lukas-reineke/indent-blankline.nvim",
        lazy = true,
        opts = require("config.plugins.indent_blankline"),
        main = "ibl"
    },
    {
        "nvim-telescope/telescope.nvim",
        lazy = true,
        opts = require("config.plugins.telescope"),
        cmd = "Telescope"
    },
    plugutils.dirPlug {
        dir = "~/src/mlir-vim/mlir/utils/vim/",
        name = "mlir-vim",
        ft = "mlir",
    },
    plugutils.dirPlug {
        dir = "~/src/mlir-vim/llvm/utils/vim",
        name = "tablegen-vim",
    },
    plugutils.dirPlug {
        dir = "~/code/vim/lwn.nvim",
        opts = {},
        lazy = true, -- loaded by after/ftplugin/markdown.lua
        name = "lwn.nvim",
    },
    plugutils.dirPlug {
        dir = "~/code/vim/textographer.nvim",
        name = "textographer.nvim",
    },
    plugutils.dirPlug {
        dir = "~/code/cxx/atteva/tooling/editors/vim/",
    },
    {
        "bullets-vim/bullets.vim",
        lazy = true, -- loaded by after/ftplugin/markdown.lua
        init = require("config.plugins.bullets"),
    },
    {
        "dk949/remember-where",
        lazy = false,
        config = require("config.plugins.remember-where"),
    },
    {
        "catgoose/nvim-colorizer.lua",
        ft = { "css", "html" },
        cmd = { "ColorizerAttachToBuffer", "ColorizerToggle" },
        opts = require("config.plugins.colorizer"),
    },
    {
        "RaafatTurki/hex.nvim",
        cmd = { "HexDump", "HexAssemble", "HexToggle" },
        opts = require("config.plugins.hex"),
    },
    {
        "dk949/ast-search.nvim",
        opts = {},
        cmd = "Sg",
    },
    {
        "puremourning/vimspector",
        keys = {
            { "<F5>", ft = { "cpp", "c", "python" } },
            { "<F9>", ft = { "cpp", "c", "python" } }
        },
        init = require("config.plugins.vimspector"),
    },
    {
        "dk949/file_line.nvim",
        main = "file_line",
        opts = require("config.plugins.file_line"),
        lazy = false,
    },
    {
        "nvim-treesitter/nvim-treesitter",
        branch = 'main',
        lazy = false,
        build = ":TSUpdate",
        config = require("config.plugins.treesitter")
    },
    {
        "3rd/image.nvim",
        lazy = true, -- also loaded by after/ftplugin/markdown.lua
        event = { "BufRead *.jpg,*.png", "BufNewFile *.jpg,*.png", },
        opts = require("config.plugins.image").opts,
        cond = require("config.plugins.image").cond,
    },
    { "dk949/pegged.vim", },
    {
        "mattn/emmet-vim",
        ft = { "html", "xml", "svg", "css", "javascriptreact", "typescriptreact", "mail", "templ" },
        init = require("config.plugins.emmet"),
    },
    {
        "dense-analysis/ale",
        ft = "sh",
        init = require("config.plugins.ale"),
    },
    plugutils.optPlug {
        "direnv/direnv.vim",
        init = require("config.plugins.direnv"),
        req = { exe = "direnv" },
    },
    {
        "coder/claudecode.nvim",
        dependencies = { "folke/snacks.nvim" },
        opts = require("config.plugins.claude"),
        cmd = { "ClaudeCode" },
    },
    {
        "dk949/pdf.vim",
        ft = "pdf",
    },
    {
        "lark-parser/vim-lark-syntax"
    },
    {
        "aklt/plantuml-syntax"
    },
    {
        "rickhowe/diffchar.vim",
        init = require("config.plugins.diffchar")
    },
    {
        "rickhowe/wrapfiller"
    },
    { import = "plugins.lsp" },
}
