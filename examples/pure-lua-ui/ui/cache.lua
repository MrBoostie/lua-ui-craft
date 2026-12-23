-- Write cache in front of a host renderer: forwards a property only when it
-- changes, so an unchanged settled frame costs zero host calls.
local M = {}

function M.new(sink)
    return { sink = sink, last = {} }
end

function M.set(cache, id, prop, value)
    local props = cache.last[id]
    if not props then
        props = {}
        cache.last[id] = props
    end
    if props[prop] == value then return false end
    props[prop] = value
    cache.sink(id, prop, value)
    return true
end

-- Call when the host resource is destroyed so a recreated one is written fully.
function M.forget(cache, id)
    cache.last[id] = nil
end

return M
