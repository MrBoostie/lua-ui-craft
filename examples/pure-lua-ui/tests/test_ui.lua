package.path = "./?.lua;./?/init.lua;" .. package.path

local layout = require("ui.layout")
local interaction = require("ui.interaction")

local function check(condition, message)
    if not condition then error(message or "assertion failed", 2) end
end

local row = layout.row({ 20, 30 }, 10, 4)
check(row[1].x == 10 and row[1].width == 20, "first item layout")
check(row[2].x == 34 and row[2].width == 30, "gap is applied once")

local rect = { x = 4, y = 8, width = 10, height = 12 }
check(layout.contains(rect, 4, 8), "top-left edge is inside")
check(not layout.contains(rect, 14, 8), "right edge is exclusive")
check(layout.clamp(-2, 0, 10) == 0, "lower clamp")
check(layout.clamp(12, 0, 10) == 10, "upper clamp")

local button = { x = 0, y = 0, width = 20, height = 20 }
check(interaction.button(button, { x = 5, y = 5, pressed = true }).clicked, "button click")
check(not interaction.button(button, { x = 25, y = 5, pressed = true }).clicked, "miss is not click")
button.disabled = true
check(not interaction.button(button, { x = 5, y = 5, pressed = true }).clicked, "disabled button never clicks")

print("lua-ui-craft example tests: ok")
