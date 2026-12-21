--[[
    FRAMEZERO BRIDGE - LIMPEZA POR RESOURCE / PER-RESOURCE CLEANUP

    [PT] Limpeza segura de entidades, props e blips rastreados por resource.
    [EN] Safe cleanup of entities, props and blips tracked per resource.
]]

framezero = framezero or {}
framezero.Cleanup = framezero.Cleanup or {}

local tracked = {}

local function bucket(res)
    res = res or GetInvokingResource() or framezero.Resource
    tracked[res] = tracked[res] or { entities = {}, blips = {} }
    return tracked[res]
end

function framezero.Cleanup.TrackEntity(entity, res)
    if not entity or entity == 0 then return false end
    local b = bucket(res)
    b.entities[#b.entities + 1] = entity
    return true
end

function framezero.Cleanup.TrackBlip(blip, res)
    if not blip then return false end
    local b = bucket(res)
    b.blips[#b.blips + 1] = blip
    return true
end

function framezero.Cleanup.Release(res)
    res = res or GetInvokingResource() or framezero.Resource
    local b = tracked[res]
    if not b then return end
    tracked[res] = nil
    for _, ent in ipairs(b.entities) do
        if DoesEntityExist(ent) then DeleteEntity(ent) end
    end
    for _, blip in ipairs(b.blips) do
        if DoesBlipExist(blip) then RemoveBlip(blip) end
    end
end

AddEventHandler("onResourceStop", function(res)
    if tracked[res] then
        framezero.Cleanup.Release(res)
    end
end)
