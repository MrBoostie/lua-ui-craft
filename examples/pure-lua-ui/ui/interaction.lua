local layout = require("ui.layout")
local M = {}

-- Pointer capture. Activation needs a press and a release on the same visible,
-- enabled control whose action did not change in between. A press inside the
-- surface is always claimed (even on blank space), and the matching release is
-- always consumed, so the host never receives half of a click.
function M.new_pointer()
    return { owner = nil }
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

function M.press(pointer, surface, x, y)
    if surface.hidden or not layout.contains(surface, x, y) then
        return { consumed = false }
    end
    local target = hit(surface.controls, x, y)
    pointer.owner = {
        id = target and target.id,
        action = target and target.action,
        cancelled = false,
    }
    return { consumed = true, target = target and target.id }
end

function M.release(pointer, surface, x, y)
    local owner = pointer.owner
    if not owner then return { consumed = false, clicked = false } end
    pointer.owner = nil

    local c = owner.id and not owner.cancelled and find(surface.controls, owner.id)
    local clicked = c ~= nil and c ~= false
        and not surface.hidden and not c.hidden and not c.disabled
        and c.action ~= nil and c.action == owner.action
        and layout.contains(c, x, y)
    return { consumed = true, clicked = clicked, action = clicked and c.action or nil }
end

-- Hiding or destroying mid-press: keep ownership so the release is still
-- consumed, but make sure nothing fires.
function M.cancel(pointer)
    if pointer.owner then pointer.owner.cancelled = true end
end

return M
