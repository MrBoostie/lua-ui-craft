local layout = require("ui.layout")
local M = {}

function M.button(button, input)
    local inside = layout.contains(button, input.x, input.y)
    return {
        hovered = inside,
        clicked = inside and input.pressed and not button.disabled or false,
    }
end

return M
