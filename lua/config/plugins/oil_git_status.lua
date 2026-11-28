---Groups to link each status to, first one that exists is used (not all themes define gitsigns groups)
local added = { "GitSignsAdd", "Added" }
local changed = { "GitSignsChange", "Changed" }
local deleted = { "GitSignsDelete", "Removed" }
---@type table<string, string[]>
local links = {
    ["A"] = added,
    ["C"] = added,
    ["?"] = added,
    ["M"] = changed,
    ["R"] = changed,
    ["T"] = changed,
    ["D"] = deleted,
    ["U"] = { "DiagnosticError" },
    ["!"] = { "Comment" },
}

local function setHighlights()
    for _, group in ipairs(require("oil-git-status").highlight_groups) do
        for _, target in ipairs(links[group.status_code] or {}) do
            if not vim.tbl_isempty(vim.api.nvim_get_hl(0, { name = target })) then
                vim.api.nvim_set_hl(0, group.hl_group, { link = target })
                break
            end
        end
    end
end

return function()
    require('oil-git-status').setup {
        symbols = {
            index = {
                ["!"] = " ",
                ["?"] = "?",
                ["A"] = "",
                ["C"] = "󰆏",
                ["D"] = "",
                ["M"] = "",
                ["R"] = "",
                ["T"] = "T",
                ["U"] = "",
                [" "] = " ",
            },
            working_tree = {
                ["!"] = "",
                ["?"] = "?",
                ["A"] = "A",
                ["C"] = "󰆏",
                ["D"] = "",
                ["M"] = "",
                ["R"] = "R",
                ["T"] = "T",
                ["U"] = "",
                [" "] = " ",
            },
        }
    }
    setHighlights()
    -- Colorschemes reset highlight groups
    require("utils").withAugroup("oil_git_status_hl", function(grp)
        return vim.api.nvim_create_autocmd("ColorScheme", { group = grp, callback = setHighlights })
    end)
end
