--[[
    FRAMEZERO BRIDGE - SOM 3D (SERVIDOR) / 3D SOUND (SERVER)

    [PT] Som posicional 3D. Suporta xsound e interact-sound, com fallback no cliente.
    [EN] Positional 3D sound. Supports xsound and interact-sound, with a client fallback.
]]

framezero = framezero or {}
framezero.Sound = framezero.Sound or {}

function framezero.Sound.Play(target, soundName, volume, coords, distance)
    if type(soundName) ~= "string" or soundName == "" then return false end
    volume = math.max(0.0, math.min(1.0, tonumber(volume) or 0.5))
    distance = tonumber(distance) or 15.0

    if target == -1 then
        if framezero.IsStarted("interact-sound") and not coords then
            TriggerClientEvent("InteractSound_CL:PlayOnAll", -1, soundName, volume)
            return true
        end
        TriggerClientEvent("framezero_bridge:client:playSound", -1, soundName, volume, coords, distance)
        return true
    end

    local src = tonumber(target)
    if not src or not GetPlayerName(src) then return false end
    if framezero.IsStarted("interact-sound") and not coords then
        TriggerClientEvent("InteractSound_CL:PlayOnOne", src, soundName, volume)
        return true
    end
    TriggerClientEvent("framezero_bridge:client:playSound", src, soundName, volume, coords, distance)
    return true
end

function framezero.Sound.PlayWithin(coords, radius, soundName, volume)
    if not coords or type(soundName) ~= "string" then return false end
    radius = tonumber(radius) or 15.0
    if framezero.IsStarted("interact-sound") then
        TriggerClientEvent("InteractSound_CL:PlayWithinDistance", -1, radius, soundName, tonumber(volume) or 0.5)
        return true
    end
    TriggerClientEvent("framezero_bridge:client:playSound", -1, soundName, volume, coords, radius)
    return true
end
