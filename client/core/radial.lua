--[[
    FRAMEZERO BRIDGE - MENU RADIAL / RADIAL MENU

    [PT] Menu radial unificado. Suporta ox_lib e qb-radialmenu.
    [EN] Unified radial menu. Supports ox_lib and qb-radialmenu.
]]

framezero = framezero or {}
framezero.Radial = framezero.Radial or {}

local registered = {}

function framezero.Radial.Add(id, item)
    if type(id) ~= "string" or type(item) ~= "table" then return false end
    if framezero.IsStarted("ox_lib") and exports.ox_lib.addRadialItem then
        exports.ox_lib:addRadialItem({
            id = id,
            label = item.label or id,
            icon = item.icon or "circle",
            onSelect = item.onSelect,
            menu = item.menu,
        })
        registered[id] = "ox_lib"
        return true
    elseif framezero.IsStarted("qb-radialmenu") and exports["qb-radialmenu"].AddOption then
        local handle = exports["qb-radialmenu"]:AddOption({
            id = id,
            title = item.label or id,
            icon = item.icon or "circle",
            type = "client",
            shouldClose = item.shouldClose ~= false,
            action = item.onSelect,
        }, id)
        registered[id] = { mode = "qb-radialmenu", handle = handle }
        return true
    end
    return false
end

function framezero.Radial.Remove(id)
    local entry = registered[id]
    if not entry then return false end
    registered[id] = nil
    if entry == "ox_lib" and framezero.IsStarted("ox_lib") then
        pcall(function() exports.ox_lib:removeRadialItem(id) end)
        return true
    elseif type(entry) == "table" and entry.mode == "qb-radialmenu" and framezero.IsStarted("qb-radialmenu") then
        pcall(function() exports["qb-radialmenu"]:RemoveOption(entry.handle or id) end)
        return true
    end
    return false
end
