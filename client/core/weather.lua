--[[
    FRAMEZERO BRIDGE - CLIMA E HORA LOCAL / LOCAL WEATHER & TIME

    [PT] Clima e hora locais por jogador; úteis para instâncias, eventos privados e cutscenes.
    [EN] Per-player local weather and time; useful for instances, private events and cutscenes.
]]

framezero = framezero or {}
framezero.Weather = framezero.Weather or {}

local syncPaused = false

function framezero.Weather.SetSyncEnabled(enabled)
    enabled = enabled ~= false
    syncPaused = not enabled
    if framezero.IsStarted("qb-weathersync") then
        TriggerEvent(enabled and "qb-weathersync:client:EnableSync" or "qb-weathersync:client:DisableSync")
    elseif framezero.IsStarted("cd_easytime") then
        TriggerEvent("cd_easytime:PauseSync", not enabled)
    elseif framezero.IsStarted("Renewed-Weathersync") then
        LocalPlayer.state:set("syncWeather", enabled, false)
    elseif framezero.IsStarted("vSync") then
        TriggerEvent(enabled and "vSync:enableSync" or "vSync:disableSync")
    end
    return true
end

function framezero.Weather.SetLocalWeather(weatherType)
    if type(weatherType) ~= "string" then return false end
    SetWeatherTypeOvertimePersist(weatherType:upper(), 2.0)
    return true
end

function framezero.Weather.SetLocalTime(hour, minute)
    NetworkOverrideClockTime(math.floor(tonumber(hour) or 12), math.floor(tonumber(minute) or 0), 0)
    return true
end

function framezero.Weather.IsSyncPaused()
    return syncPaused
end
