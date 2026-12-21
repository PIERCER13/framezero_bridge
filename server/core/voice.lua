--[[
    FRAMEZERO BRIDGE - VOZ (SERVIDOR) / VOICE (SERVER)

    [PT] Voz unificada. Suporta pma-voice, saltychat e mumble-voip.
    [EN] Unified voice. Supports pma-voice, saltychat and mumble-voip.
]]

framezero = framezero or {}
framezero.Voice = framezero.Voice or {}

local function active()
    for _, res in ipairs({ "pma-voice", "saltychat", "mumble-voip" }) do
        if framezero.IsStarted(res) then return res end
    end
    return nil
end

function framezero.Voice.GetName()
    return active() or "none"
end

function framezero.Voice.SetCallChannel(src, channel)
    src = tonumber(src)
    channel = tonumber(channel) or 0
    if not src or not GetPlayerName(src) then return false end
    local res = active()
    if res == "pma-voice" then
        return pcall(function() exports["pma-voice"]:setPlayerCall(src, channel) end)
    elseif res == "mumble-voip" then
        return pcall(function() exports["mumble-voip"]:SetCallChannel(src, channel) end)
    end
    return false
end

function framezero.Voice.SetRadioChannel(src, channel)
    src = tonumber(src)
    channel = tonumber(channel) or 0
    if not src or not GetPlayerName(src) then return false end
    local res = active()
    if res == "pma-voice" then
        return pcall(function() exports["pma-voice"]:setPlayerRadio(src, channel) end)
    elseif res == "mumble-voip" then
        return pcall(function() exports["mumble-voip"]:SetRadioChannel(src, channel) end)
    end
    return false
end

function framezero.Voice.SetMute(src, muted)
    src = tonumber(src)
    if not src or not GetPlayerName(src) then return false end
    muted = muted == true
    local res = active()
    if res == "pma-voice" then
        return pcall(function() exports["pma-voice"]:setPlayerMuted(src, muted) end)
    elseif res == "saltychat" then
        return pcall(function() exports.saltychat:SetPlayerMuted(src, muted) end)
    end
    return false
end
