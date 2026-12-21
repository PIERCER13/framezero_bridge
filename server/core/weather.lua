--[[
    FRAMEZERO BRIDGE - CLIMA E HORA (SERVIDOR) / WEATHER & TIME (SERVER)

    [PT] Clima e hora unificados. Suporta av_weather, cd_easytime, qb-weathersync, Renewed-Weathersync e
         vSync.
    [EN] Unified weather and time. Supports av_weather, cd_easytime, qb-weathersync, Renewed-Weathersync
         and vSync.
]]

framezero = framezero or {}
framezero.Weather = framezero.Weather or {}

local function active()
    local forced = framezero.GetProviderOverride("server", "weather") or Config.Weather or "auto"
    if forced == "none" then return nil end
    for _, res in ipairs({ "av_weather", "cd_easytime", "qb-weathersync", "Renewed-Weathersync", "vSync" }) do
        if not framezero.IsProviderDisabled("server", "weather", res) then
            if (forced == "auto" or forced == res) and framezero.IsStarted(res) then
                return res
            end
        end
    end
    return nil
end

function framezero.Weather.GetName()
    return active() or "none"
end

function framezero.Weather.SetWeather(weatherType, transition)
    if type(weatherType) ~= "string" or weatherType == "" then return false end
    local res = active()
    if res == "qb-weathersync" then
        return pcall(function() exports["qb-weathersync"]:setWeather(weatherType:upper()) end)
    elseif res == "Renewed-Weathersync" then
        GlobalState.weather = { weather = weatherType:upper(), time = tonumber(transition) or 15 }
        return true
    elseif res == "cd_easytime" then
        TriggerEvent("cd_easytime:ForceUpdate", { weather = weatherType:upper(), instantweather = true })
        return true
    elseif res == "av_weather" then
        TriggerEvent("av_weather:setWeather", weatherType:upper())
        return true
    elseif res == "vSync" then
        TriggerEvent("vSync:requestSync")
        return true
    end
    return false
end

function framezero.Weather.SetTime(hour, minute)
    hour = math.max(0, math.min(23, math.floor(tonumber(hour) or 12)))
    minute = math.max(0, math.min(59, math.floor(tonumber(minute) or 0)))
    local res = active()
    if res == "qb-weathersync" then
        return pcall(function() exports["qb-weathersync"]:setTime(hour, minute) end)
    elseif res == "Renewed-Weathersync" then
        GlobalState.currentTime = { hour = hour, minute = minute }
        return true
    elseif res == "cd_easytime" then
        TriggerEvent("cd_easytime:ForceUpdate", { hours = hour, mins = minute, instanttime = true })
        return true
    elseif res == "av_weather" then
        TriggerEvent("av_weather:setTime", hour, minute)
        return true
    end
    return false
end

function framezero.Weather.SetFreeze(frozen)
    frozen = frozen == true
    local res = active()
    if res == "qb-weathersync" then
        return pcall(function() exports["qb-weathersync"]:setTimeFreeze(frozen) end)
    elseif res == "Renewed-Weathersync" then
        GlobalState.freezeTime = frozen
        return true
    elseif res == "cd_easytime" then
        TriggerEvent("cd_easytime:ForceUpdate", { freeze = frozen })
        return true
    end
    return false
end
