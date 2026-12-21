--[[
    FRAMEZERO BRIDGE - APARÊNCIA / ROUPAS (SERVIDOR) / APPEARANCE & CLOTHING (SERVER)

    [PT] Aparência e roupas unificadas. Suporta illenium-appearance, fivem-appearance, rcore_clothing,
         tgiann-clothing, qb-clothing e esx_skin.
    [EN] Unified appearance and clothing. Supports illenium-appearance, fivem-appearance,
         rcore_clothing, tgiann-clothing, qb-clothing and esx_skin.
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
    local forced = framezero.GetProviderOverride("server", "appearance") or Config.Appearance or "auto"
    if forced == "none" then return nil end
    for _, res in ipairs(ADAPTERS) do
        if not framezero.IsProviderDisabled("server", "appearance", res) then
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

function framezero.Appearance.Get(src)
    src = tonumber(src)
    if not src or not GetPlayerName(src) then return nil end
    local res = active()
    if res == "illenium-appearance" and exports["illenium-appearance"].getPlayerAppearance then
        local ok, data = pcall(function() return exports["illenium-appearance"]:getPlayerAppearance(src) end)
        return ok and data or nil
    elseif res == "fivem-appearance" and exports["fivem-appearance"].getPlayerAppearance then
        local ok, data = pcall(function() return exports["fivem-appearance"]:getPlayerAppearance(src) end)
        return ok and data or nil
    elseif res == "rcore_clothing" and exports["rcore_clothing"].getSkinByIdentifier then
        local id = framezero.API and framezero.API.GetPlayerId(src)
        if id then
            local ok, data = pcall(function() return exports["rcore_clothing"]:getSkinByIdentifier(id) end)
            return ok and data or nil
        end
    end
    return nil
end

function framezero.Appearance.Save(src, data)
    src = tonumber(src)
    if not src or not GetPlayerName(src) or type(data) ~= "table" then return false end
    local res = active()
    if res == "illenium-appearance" and exports["illenium-appearance"].setPlayerAppearance then
        return pcall(function() exports["illenium-appearance"]:setPlayerAppearance(src, data) end)
    elseif res == "fivem-appearance" and exports["fivem-appearance"].setPlayerAppearance then
        return pcall(function() exports["fivem-appearance"]:setPlayerAppearance(src, data) end)
    end
    TriggerClientEvent("framezero_bridge:client:setAppearance", src, data)
    return true
end
