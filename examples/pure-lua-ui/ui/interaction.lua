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
        cancelled = target ~= nil and not not target.disabled,
    }
    return { consumed = true, target = target and target.id, button = button }
end

function M.release(pointer, surface, x, y, button)
    button = button or 1
    local owner = pointer.owners[button]
    if not owner then return { consumed = false, clicked = false, button = button } end
    pointer.owners[button] = nil

    -- Re-hit the current clipped stack. Finding the old ID alone would
    -- activate through a popup or outside a scrolled viewport.
    local c
    if not owner.cancelled and owner.id ~= nil and owner.action ~= nil
        and not surface.hidden and not surface.pass_through and layout.contains(surface, x, y) then
        c = hit(surface.controls, x, y)
    end
    local clicked = c ~= nil and not c.disabled and c.id == owner.id and c.action == owner.action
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
