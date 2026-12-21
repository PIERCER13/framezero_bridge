--[[
    FRAMEZERO BRIDGE - EMOTES (CLIENTE) / EMOTES (CLIENT)

    [PT] Emotes unificados. Suporta rpemotes, rpemotes-reborn, dpemotes e scully_emotemenu.
    [EN] Unified emotes. Supports rpemotes, rpemotes-reborn, dpemotes and scully_emotemenu.
]]

framezero = framezero or {}
framezero.Emotes = framezero.Emotes or {}

local function active()
    for _, res in ipairs({ "rpemotes-reborn", "rpemotes", "scully_emotemenu", "dpemotes" }) do
        if framezero.IsStarted(res) then return res end
    end
    return nil
end

function framezero.Emotes.GetName()
    return active() or "none"
end

function framezero.Emotes.Play(emoteName)
    if type(emoteName) ~= "string" or emoteName == "" then return false end
    local res = active()
    if res == "rpemotes-reborn" or res == "rpemotes" then
        if exports[res] and exports[res].EmoteCommandStart then
            return pcall(function() exports[res]:EmoteCommandStart(emoteName) end)
        end
        ExecuteCommand("e " .. emoteName)
        return true
    elseif res == "scully_emotemenu" and exports.scully_emotemenu.playEmoteByCommand then
        return pcall(function() exports.scully_emotemenu:playEmoteByCommand(emoteName) end)
    elseif res == "dpemotes" then
        TriggerEvent("animations:client:EmoteCommandStart", { emoteName })
        return true
    end
    ExecuteCommand("e " .. emoteName)
    return false
end

function framezero.Emotes.Cancel()
    local res = active()
    if res == "rpemotes-reborn" or res == "rpemotes" then
        if exports[res] and exports[res].EmoteCancel then
            return pcall(function() exports[res]:EmoteCancel() end)
        end
        ExecuteCommand("e c")
        return true
    elseif res == "scully_emotemenu" and exports.scully_emotemenu.cancelEmote then
        return pcall(function() exports.scully_emotemenu:cancelEmote() end)
    elseif res == "dpemotes" then
        TriggerEvent("animations:client:EmoteCommandStart", { "c" })
        return true
    end
    ClearPedTasks(PlayerPedId())
    return true
end
