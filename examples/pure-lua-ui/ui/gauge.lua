local M = {}

-- The snapshot supplies a count or the best single observation, never a
-- running sum for a threshold. Widths are nonnegative whole pixels.
function M.objective(kind, value, goal, width)
    assert(kind == "count" or kind == "threshold", "unknown objective kind")
    if value == nil or goal == nil or goal <= 0 then return "unknown", nil end
    if value >= goal then return "met", width end
    if kind == "threshold" then return "unmet", 0 end

    -- Even if rounding would fill the track, keep the last pixel for "met".
    local pixels = math.floor(value / goal * width + 0.5)
    return "progress", math.max(0, math.min(pixels, width - 1))
end

-- Left cap, stretched center, right cap. Skip or hide zero-width pieces.
function M.slices(width, cap)
    local edge = math.min(cap, math.floor(width / 2))
    return edge, width - 2 * edge, edge
end

return M
