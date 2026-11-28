-- Limit history. By default up to 'history' (10000) items are stored for each kind, all read on startup.
vim.opt.shada:append({ ":1000", "/1000", "@1000" })
