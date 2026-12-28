local M = {}

local pi = math.pi
local tau = pi * 2

local function atan2(y, x)
    if x > 0 then return math.atan(y / x) end
    if x < 0 and y >= 0 then return math.atan(y / x) + pi end
    if x < 0 and y < 0 then return math.atan(y / x) - pi end
    if y > 0 then return pi / 2 end
    if y < 0 then return -pi / 2 end
    return 0
end

local function normalize(angle)
    angle = angle % tau
    return angle < 0 and angle + tau or angle
end

local function angle_between(angle, start_angle, end_angle)
    angle = normalize(angle)
    start_angle = normalize(start_angle)
    end_angle = normalize(end_angle)
    if start_angle <= end_angle then
        return angle >= start_angle and angle < end_angle
    end
    return angle >= start_angle or angle < end_angle
end

local function distance_squared(wheel, x, y)
    local dx, dy = x - wheel.x, y - wheel.y
    return dx * dx + dy * dy
end

-- Build paint and hit-test geometry from the same segments. `gap` is an
-- angular gap in radians on each side of a segment.
function M.layout(items, x, y, inner_radius, outer_radius, start_angle, gap)
    local segments = {}
    if #items == 0 then return segments end
    local step = tau / #items
    start_angle = start_angle or -pi / 2
    gap = math.max(0, gap or 0)
    for i = 1, #items do
        local item = items[i]
        local collapsed = gap >= step
        local a0 = start_angle + (i - 1) * step + gap / 2
        local a1 = start_angle + i * step - gap / 2
        segments[i] = {
            id = item.id,
            action = item.action,
            x = x, y = y,
            inner_radius = inner_radius,
            outer_radius = outer_radius,
            start_angle = collapsed and nil or a0,
            end_angle = collapsed and nil or a1,
            disabled = collapsed,
            full_turn = not collapsed and #items == 1 and gap == 0,
        }
    end
    return segments
end

function M.hit(segments, x, y)
    for i = 1, #segments do
        local segment = segments[i]
        local d2 = distance_squared(segment, x, y)
        if not segment.disabled
            and d2 >= segment.inner_radius * segment.inner_radius
            and d2 < segment.outer_radius * segment.outer_radius
            and (segment.full_turn
                or angle_between(atan2(y - segment.y, x - segment.x), segment.start_angle, segment.end_angle)) then
            return segment
        end
    end
end

-- Pointer capture for a radial surface. Interactive surfaces claim their
-- whole outer circle, including gaps. Passive surfaces do not claim presses,
-- but an already-owned release remains consumed by the original owner. Call
-- cancel when transitioning an existing wheel into passive mode so a later
-- unlock cannot revive a stale action.
function M.new_pointer()
    return { owners = {} }
end

local function wheel_contains(wheel, x, y)
    return distance_squared(wheel, x, y) < wheel.outer_radius * wheel.outer_radius
end

function M.press(pointer, wheel, x, y, button)
    button = button or 1
    if wheel.hidden or wheel.pass_through or not wheel_contains(wheel, x, y) then
        return { consumed = false }
    end
    local target = M.hit(wheel.segments, x, y)
    pointer.owners[button] = {
        id = target and target.id,
        action = target and target.action,
        cancelled = false,
    }
    return { consumed = true, target = target and target.id, button = button }
end

function M.cancel(pointer)
    for _, owner in pairs(pointer.owners) do owner.cancelled = true end
end

local function find(segments, id)
    for i = 1, #segments do
        if segments[i].id == id then return segments[i] end
    end
end

function M.release(pointer, wheel, x, y, button)
    button = button or 1
    local owner = pointer.owners[button]
    if not owner then return { consumed = false, clicked = false, button = button } end
    pointer.owners[button] = nil
    if owner.cancelled then
        return { consumed = true, clicked = false, button = button }
    end
    local current = owner.id and not owner.cancelled and find(wheel.segments, owner.id)
    local target = M.hit(wheel.segments, x, y)
    local clicked = current ~= nil
        and not wheel.hidden and not wheel.pass_through and not owner.cancelled
        and current.action ~= nil and current.action == owner.action
        and target ~= nil and target.id == owner.id
        and target.action == owner.action
    return {
        consumed = true, clicked = clicked, button = button,
        action = clicked and current.action or nil,
    }
end

return M
