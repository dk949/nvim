vim.g.mapleader      = " "
vim.g.maplocalleader = ","

vim.opt.updatetime   = 2000
vim.opt.showmode     = false
vim.opt.splitbelow   = true
vim.opt.splitright   = true
vim.opt.foldenable   = false
vim.opt.scrolloff    = 4
vim.opt.diffopt:append("vertical")
-- When reading in file with :r, don't set read file as alt
vim.opt.cpoptions:remove('a')
vim.opt.exrc = true
-- Would be nice to set this to rounded by default, but that messes with some plugins (vimspector).
vim.opt.winborder = "none"

require("config.options.spell")
require("config.options.shada")
require("config.options.stdin")
require("config.options.line_numbers")
require("config.options.tabs")
require("config.options.search")
require("config.options.mouse")
require("config.options.diag")
require("config.options.complete")
require("config.options.yank")
require("config.options.qfix")
require("config.keymap").global:defaultApply()
require("config.keymap").telescope_builtin:defaultApply()
require("config.keymap").lsp:defaultApplyOn("LspAttach")
