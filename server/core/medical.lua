--[[
    FRAMEZERO BRIDGE - MÉDICO / AMBULÂNCIA (SERVIDOR) / MEDICAL & AMBULANCE (SERVER)

    [PT] Módulo médico. Suporta qbx_medical, wasabi_ambulance, qb-ambulancejob e esx_ambulancejob, com
         fallback no framework.
    [EN] Medical module. Supports qbx_medical, wasabi_ambulance, qb-ambulancejob and esx_ambulancejob,
         with a framework fallback.
]]

framezero = framezero or {}
framezero.Medical = framezero.Medical or {}

local deathHandlers = {}
local reviveHandlers = {}

local function active()
    local forced = framezero.GetProviderOverride("server", "medical") or Config.Medical or "auto"
    if forced == "framework" or forced == "none" then return "framework" end
    for _, res in ipairs({ "qbx_medical", "wasabi_ambulance", "qb-ambulancejob", "esx_ambulancejob" }) do
        if not framezero.IsProviderDisabled("server", "medical", res) then
            if (forced == "auto" or forced == res) and framezero.IsStarted(res) then
                return res
            end
        end
    end
    return "framework"
end

function framezero.Medical.GetName()
    return active()
end

function framezero.Medical.Revive(src)
    src = tonumber(src)
    if not src or not GetPlayerName(src) then return false end
    local res = active()
    local ok = false
    if res == "qbx_medical" then
        ok = pcall(function() exports.qbx_medical:Revive(src) end)
    elseif res == "wasabi_ambulance" then
        ok = pcall(function() exports.wasabi_ambulance:RevivePlayer(src) end)
    elseif res == "qb-ambulancejob" then
        TriggerClientEvent("hospital:client:Revive", src)
        ok = true
    elseif res == "esx_ambulancejob" then
        TriggerClientEvent("esx_ambulancejob:revive", src)
        ok = true
    else
        framezero.API.Revive(src)
        ok = true
    end
    if ok then
        for _, h in ipairs(reviveHandlers) do pcall(h.cb, src) end
    end
    return ok
end

function framezero.Medical.Heal(src, amount)
    src = tonumber(src)
    if not src or not GetPlayerName(src) then return false end
    local res = active()
    if res == "wasabi_ambulance" and exports.wasabi_ambulance.HealPlayer then
        return pcall(function() exports.wasabi_ambulance:HealPlayer(src) end)
    elseif res == "qb-ambulancejob" then
        TriggerClientEvent("hospital:client:HealInjuries", src, "full")
        return true
    elseif res == "esx_ambulancejob" then
        TriggerClientEvent("esx_ambulancejob:heal", src, "big", true)
        return true
    end
    TriggerClientEvent("framezero_bridge:client:heal", src, tonumber(amount) or 200)
    return true
end

function framezero.Medical.OnPlayerDeath(cb)
    if type(cb) ~= "function" then return false end
    deathHandlers[#deathHandlers + 1] = { cb = cb, res = GetInvokingResource() }
    return true
end

function framezero.Medical.OnPlayerRevive(cb)
    if type(cb) ~= "function" then return false end
    reviveHandlers[#reviveHandlers + 1] = { cb = cb, res = GetInvokingResource() }
    return true
end

-- Normaliza eventos vindos do cliente (baseevents / fivemevents / bridge)
RegisterNetEvent("baseevents:onPlayerDied", function(killerType, pos)
    local src = source
    for _, h in ipairs(deathHandlers) do pcall(h.cb, src, { killerType = killerType, coords = pos }) end
end)

RegisterNetEvent("baseevents:onPlayerKilled", function(killerId, data)
    local src = source
    for _, h in ipairs(deathHandlers) do pcall(h.cb, src, { killerId = killerId, data = data }) end
end)

RegisterNetEvent("framezero_bridge:server:playerRevived", function()
    local src = source
    for _, h in ipairs(reviveHandlers) do pcall(h.cb, src) end
end)

AddEventHandler("onResourceStop", function(res)
    for _, list in ipairs({ deathHandlers, reviveHandlers }) do
        for i = #list, 1, -1 do
            if list[i].res == res then table.remove(list, i) end
        end
    end
end)
