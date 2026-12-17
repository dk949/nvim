return {
    {
        "neovim/nvim-lspconfig",
        lazy = true
    },
    {
        "SmiteshP/nvim-navic",
        lazy = true,
        opts = require("config.plugins.navic"),
    },
    {
        "mason-org/mason.nvim",
        lazy = true,
        config = require("config.plugins.mason"),
        cmd = "Mason",
    },
    {
        "L3MON4D3/LuaSnip",
        lazy = true,
        version = "v2.*",
        build = "make install_jsregexp",
        config = require("config.plugins.luasnip"),
        dependencies = { "rafamadriz/friendly-snippets" },
    },
    {
        "folke/lazydev.nvim",
        ft = "lua",
        opts = require("config.plugins.lazydev").opts,
        cond = require("config.plugins.lazydev").cond
    }
}
