---@param predicate any[] {name, capture, type...}
---@param type string
local function isOneOf(predicate, type)
    for i = 3, #predicate do
        if predicate[i] == type then return true end
    end
    return false
end

-- `(#qualified-child-of? @capture "type"...)`
--
-- True when the captured node sits in a (possibly nested) `qualified_identifier` chain, and the parent of the
-- outermost `qualified_identifier` (ignoring parentheses) is one of the listed node types.
--
-- Used by queries/cpp/highlights.scm to handle any nesting depth with one pattern. Upstream has a pattern per
-- depth, and compiling those is most of the (blocking) cost of opening the first C++ file.
vim.treesitter.query.add_predicate("qualified-child-of?", function(match, _, _, predicate)
    local nodes = match[predicate[2]]
    if not nodes or #nodes == 0 then return true end
    for _, node in ipairs(nodes) do
        local parent = node:parent()
        if parent and parent:type() == "template_function" then parent = parent:parent() end
        if not parent or parent:type() ~= "qualified_identifier" then return false end
        while parent and parent:type() == "qualified_identifier" do parent = parent:parent() end
        -- `(std::min)(a, b)`
        while parent and parent:type() == "parenthesized_expression" do parent = parent:parent() end
        if not parent or not isOneOf(predicate, parent:type()) then return false end
    end
    return true
end, { force = true })
