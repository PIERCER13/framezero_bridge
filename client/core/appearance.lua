--[[
    FRAMEZERO BRIDGE - APARÊNCIA / ROUPAS (CLIENTE) / APPEARANCE & CLOTHING (CLIENT)

    [PT] Aparência e roupas unificadas. Suporta illenium-appearance, fivem-appearance, esx_skin,
         qb-clothing, rcore_clothing, tgiann-clothing e dirk_charCreator.
    [EN] Unified appearance and clothing. Supports illenium-appearance, fivem-appearance, esx_skin,
         qb-clothing, rcore_clothing, tgiann-clothing and dirk_charCreator.
]]

framezero = framezero or {}
framezero.Appearance = framezero.Appearance or {}

local ADAPTERS = {
    "illenium-appearance",
    "fivem-appearance",
    "rcore_clothing",
    "tgiann-clothing",
    "dirk_charCreator",
    "qb-clothing",
    "esx_skin",
}

local function active()
    local forced = framezero.GetProviderOverride("client", "appearance") or Config.Appearance or "auto"
    if forced == "none" then return nil end
    for _, res in ipairs(ADAPTERS) do
        if not framezero.IsProviderDisabled("client", "appearance", res) then
            if (forced == "auto" or forced == res) and framezero.IsStarted(res) then
                return res
            end
        end
    end
    return nil
end

function framezero.Appearance.GetName()
    return active() or "none"
end

function framezero.Appearance.Get(ped)
    ped = ped or PlayerPedId()
    local res = active()
    if res == "illenium-appearance" then
        local ok, data = pcall(function() return exports["illenium-appearance"]:getPedAppearance(ped) end)
        return ok and data or nil
    elseif res == "fivem-appearance" then
        local ok, data = pcall(function() return exports["fivem-appearance"]:getPedAppearance(ped) end)
        return ok and data or nil
    elseif res == "tgiann-clothing" and exports["tgiann-clothing"].GetPedAppearance then
        local ok, data = pcall(function() return exports["tgiann-clothing"]:GetPedAppearance(ped) end)
        return ok and data or nil
    elseif res == "esx_skin" then
        local p = promise.new()
        TriggerEvent("skinchanger:getSkin", function(skin) p:resolve(skin) end)
        return Citizen.Await(p)
    end
    return nil
end

function framezero.Appearance.Set(data, ped)
    if type(data) ~= "table" then return false end
    ped = ped or PlayerPedId()
    local res = active()
    if framezero.Anticheat and framezero.Anticheat.PedModel and data.model then
        framezero.Anticheat.PedModel(data.model)
    end
    if res == "illenium-appearance" then
        return pcall(function() exports["illenium-appearance"]:setPedAppearance(ped, data) end)
    elseif res == "fivem-appearance" then
        return pcall(function() exports["fivem-appearance"]:setPedAppearance(ped, data) end)
    elseif res == "tgiann-clothing" and exports["tgiann-clothing"].SetPedAppearance then
        return pcall(function() exports["tgiann-clothing"]:SetPedAppearance(ped, data) end)
    elseif res == "qb-clothing" then
        TriggerEvent("qb-clothing:client:loadPlayerClothing", data, ped)
        return true
    elseif res == "esx_skin" then
        TriggerEvent("skinchanger:loadSkin", data)
        return true
    elseif res == "rcore_clothing" and exports["rcore_clothing"].setPedSkin then
        return pcall(function() exports["rcore_clothing"]:setPedSkin(ped, data) end)
    elseif res == "dirk_charCreator" and exports["dirk_charCreator"].setPedAppearance then
        return pcall(function() exports["dirk_charCreator"]:setPedAppearance(ped, data) end)
    end
    return false
end

RegisterNetEvent("framezero_bridge:client:setAppearance", function(data)
    framezero.Appearance.Set(data)
end)
