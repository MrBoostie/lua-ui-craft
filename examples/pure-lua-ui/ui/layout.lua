local M = {}

function M.row(widths, start_x, gap)
    local result = {}
    local x = start_x or 0
    gap = gap or 0
    for i, width in ipairs(widths) do
        result[i] = { x = x, width = width }
        x = x + width + gap
    end
    return result
end

function M.contains(rect, x, y)
    return x >= rect.x and y >= rect.y
        and x < rect.x + rect.width
        and y < rect.y + rect.height
end

function M.clamp(value, minimum, maximum)
    if value < minimum then return minimum end
    if value > maximum then return maximum end
    return value
end

return M
