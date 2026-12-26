local layout = require("ui.layout")
local M = {}

-- Pointer capture. Activation needs a press and a release on the same visible,
-- enabled control whose action did not change in between. A press inside the
-- interactive surface is claimed even on blank space. Always consume the matching
-- release so the host never receives half a click. Each button is captured
-- independently. `button` defaults to 1.
function M.new_pointer()
    return { owners = {} }
end

local function find(controls, id)
    for i = 1, #controls do
        if controls[i].id == id then return controls[i] end
    end
end

local function hit(controls, x, y)
    -- controls are ordered topmost first
    for i = 1, #controls do
        local c = controls[i]
        if not c.hidden and layout.contains(c, x, y) then return c end
    end
end

function M.press(pointer, surface, x, y, button)
    button = button or 1
    if surface.hidden or surface.pass_through or not layout.contains(surface, x, y) then
        return { consumed = false }
    end
    local target = hit(surface.controls, x, y)
    pointer.owners[button] = {
        id = target and target.id,
        action = target and target.action,
        cancelled = false,
    }
    return { consumed = true, target = target and target.id, button = button }
end

function M.release(pointer, surface, x, y, button)
    button = button or 1
    local owner = pointer.owners[button]
    if not owner then return { consumed = false, clicked = false, button = button } end
    pointer.owners[button] = nil

    local c = owner.id and not owner.cancelled and find(surface.controls, owner.id)
    local clicked = c ~= nil and c ~= false
        and not surface.hidden and not surface.pass_through and not c.hidden and not c.disabled
        and c.action ~= nil and c.action == owner.action
        and layout.contains(c, x, y)
    return {
        consumed = true, clicked = clicked, button = button,
        action = clicked and c.action or nil,
    }
end

-- Call on hide, teardown or entry into pass-through mode. Cancel all buttons
-- without losing ownership, even if the surface is interactive again by release.
function M.cancel(pointer)
    for _, owner in pairs(pointer.owners) do owner.cancelled = true end
end

return M
