--[[
    FRAMEZERO BRIDGE - VOZ (CLIENTE) / VOICE (CLIENT)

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

function framezero.Voice.SetCallChannel(channel)
    channel = tonumber(channel) or 0
    local res = active()
    if res == "pma-voice" then
        return pcall(function() exports["pma-voice"]:setCallChannel(channel) end)
    elseif res == "saltychat" then
        return pcall(function() exports.saltychat:SetCallChannel(tostring(channel), true) end)
    elseif res == "mumble-voip" then
        return pcall(function() exports["mumble-voip"]:SetCallChannel(channel) end)
    end
    return false
end

function framezero.Voice.SetRadioChannel(channel)
    channel = tonumber(channel) or 0
    local res = active()
    if res == "pma-voice" then
        return pcall(function() exports["pma-voice"]:setRadioChannel(channel) end)
    elseif res == "saltychat" then
        return pcall(function() exports.saltychat:SetRadioChannel(tostring(channel), true) end)
    elseif res == "mumble-voip" then
        return pcall(function() exports["mumble-voip"]:SetRadioChannel(channel) end)
    end
    return false
end

function framezero.Voice.GetVoiceRange()
    local res = active()
    if res == "saltychat" then
        local ok, r = pcall(function() return exports.saltychat:GetVoiceRange() end)
        return ok and tonumber(r) or nil
    end
    local st = LocalPlayer and LocalPlayer.state
    if st and st.proximity and tonumber(st.proximity.distance) then
        return tonumber(st.proximity.distance)
    end
    return nil
end

function framezero.Voice.SetMute(muted)
    muted = muted == true
    local res = active()
    if res == "pma-voice" then
        return pcall(function() exports["pma-voice"]:toggleMutePlayer(PlayerId()) end)
    elseif res == "saltychat" then
        return pcall(function() exports.saltychat:SetMicrophoneMuted(muted) end)
    end
    return false
end
