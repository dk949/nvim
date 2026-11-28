local M = {}

---@module "lazy"

---@alias PluginReq {exe:string}

---@param spec LazyPluginSpec
---@return LazySpec
function M.dirPlug(spec)
    local dir = assert(spec.dir)
    return vim.tbl_extend("error", vim.deepcopy(spec), {
        cond = vim.uv.fs_stat(vim.fs.abspath(dir)) ~= nil,
    })
end

---@param spec table
---@return LazySpec
function M.optPlug(spec)
    ---@type PluginReq
    local req = assert(spec.req)
    spec.req = nil
    return vim.tbl_extend("error", vim.deepcopy(spec), {
        cond = vim.fn.executable(req.exe) == 1
    })
end

---Load plugins for the current buffer, for use in after/ftplugin files.
---
---Unlike `ft` in the plugin spec, this does not run all FileType autocmds again, only the ones added by the plugins.
---Running all of them undoes and redoes every ftplugin, including restarting treesitter (and loading regex syntax
---in between). Not suitable for plugins which have their own ftplugin, indent or syntax files.
---@param names string[]
function M.loadInFtplugin(names)
    local plugins = require("lazy.core.config").plugins
    -- Plugins disabled by `cond` are not in the list
    names = vim.tbl_filter(function(name) return plugins[name] and not plugins[name]._.loaded end, names)
    if #names == 0 then return end

    ---@type table<string, true>
    local seen = {}
    for _, au in ipairs(vim.api.nvim_get_autocmds({ event = "FileType" })) do
        if au.group_name then seen[au.group_name] = true end
    end
    require("lazy").load({ plugins = names })
    for _, au in ipairs(vim.api.nvim_get_autocmds({ event = "FileType" })) do
        if au.group_name and not seen[au.group_name] then
            seen[au.group_name] = true
            vim.api.nvim_exec_autocmds("FileType", {
                group = au.group_name,
                buffer = vim.api.nvim_get_current_buf(),
                modeline = false,
            })
        end
    end
end

return M
