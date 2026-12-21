--[[
    FRAMEZERO BRIDGE - FONES (AIRPODS) / AIRPODS

    [PT] Suporte ao ecossistema de fones framezero_airpods, exposto em framezero.Airpods.* e na API do
         servidor.
    [EN] Support for the framezero_airpods ecosystem, exposed as framezero.Airpods.* and in the server
         API.
]]

framezero.Airpods = framezero.Airpods or {}

local safe = framezero.SafeCall

function framezero.Airpods.ActiveResource()
    local setting = Config.Airpods
    if setting == "none" then return nil end
    if setting and setting ~= "auto" then
        return framezero.IsStarted(setting) and setting or nil
    end
    if framezero.IsStarted("framezero_airpods") then
        return "framezero_airpods"
    end
    return nil
end

function framezero.Airpods.IsWearing(src)
    local resName = framezero.Airpods.ActiveResource()
    if not resName or not src then return false end
    return safe(function()
        return exports[resName]:IsWearingEarbuds(tonumber(src) or src) == true
    end, false)
end

function framezero.Airpods.GetState(src)
    local resName = framezero.Airpods.ActiveResource()
    if not resName or not src then return nil end
    return safe(function()
        return exports[resName]:GetEarbudsState(tonumber(src) or src)
    end, nil)
end

function framezero.Airpods.SetState(src, modelKind, equipped)
    local resName = framezero.Airpods.ActiveResource()
    if not resName or not src then return false end
    return safe(function()
        return exports[resName]:SetEarbudsState(tonumber(src) or src, modelKind, equipped) ~= false
    end, false)
end

function framezero.Airpods.UseItem(src, kind)
    local resName = framezero.Airpods.ActiveResource()
    if not resName or not src then return false end
    return safe(function()
        return exports[resName]:UseInventoryItem(tonumber(src) or src, kind or "airpods") ~= false
    end, false)
end
