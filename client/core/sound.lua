--[[
    FRAMEZERO BRIDGE - SOM 3D (CLIENTE) / 3D SOUND (CLIENT)

    [PT] Som posicional 3D. Suporta xsound e interact-sound, com fallback nativo.
    [EN] Positional 3D sound. Supports xsound and interact-sound, with a native fallback.
]]

framezero = framezero or {}
framezero.Sound = framezero.Sound or {}

function framezero.Sound.Play(soundName, volume, coords, distance)
    if type(soundName) ~= "string" or soundName == "" then return false end
    volume = math.max(0.0, math.min(1.0, tonumber(volume) or 0.5))
    distance = tonumber(distance) or 15.0

    if framezero.IsStarted("xsound") then
        local id = "fz_snd_" .. soundName .. "_" .. tostring(math.random(1000, 9999))
        if coords then
            return pcall(function()
                exports.xsound:PlayUrlPos(id, soundName, volume, coords, false)
                exports.xsound:Distance(id, distance)
            end)
        end
        return pcall(function() exports.xsound:PlayUrl(id, soundName, volume, false) end)
    elseif framezero.IsStarted("interact-sound") then
        TriggerEvent("InteractSound_CL:PlayOnOne", soundName, volume)
        return true
    end
    PlaySoundFrontend(-1, soundName, "HUD_FRONTEND_DEFAULT_SOUNDSET", true)
    return true
end

function framezero.Sound.Stop(id)
    if framezero.IsStarted("xsound") and type(id) == "string" then
        return pcall(function() exports.xsound:Destroy(id) end)
    end
    return false
end

RegisterNetEvent("framezero_bridge:client:playSound", function(soundName, volume, coords, distance)
    framezero.Sound.Play(soundName, volume, coords, distance)
end)
