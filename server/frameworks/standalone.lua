--[[
    FRAMEZERO BRIDGE - FRAMEWORK STANDALONE / STANDALONE FRAMEWORK

    [PT] Adaptador de último recurso, usado quando nenhum framework é detectado.
    [EN] Last-resort adapter, used when no framework is detected.
]]
framezero.RegisterAdapter("framework", "standalone", {
    priority = -1,

    detect = function() return true end,
    init = function()
        AddEventHandler("playerJoining", function() framezero.Internal.PlayerLoaded(source) end)
        AddEventHandler("playerDropped", function() framezero.Internal.PlayerUnloaded(source) end)
        return true
    end,

    getId = function(src)
        return GetPlayerIdentifierByType(src, "license")
    end,

    getSource = function(id)
        for _, src in ipairs(GetPlayers()) do
            if GetPlayerIdentifierByType(src, "license") == id then return tonumber(src) end
        end
    end,

    getPlayers = function()
        local list = {}
        for _, src in ipairs(GetPlayers()) do list[#list + 1] = tonumber(src) end
        return list
    end,

    getName = function(src)
        return GetPlayerName(src)
    end,

    hasPermission = function(src, permission)
        return IsPlayerAceAllowed(src, permission)
    end,

    notify = function(src, kind, message, duration)
        TriggerClientEvent(framezero.Resource .. ":notify", src, kind, message, duration)
    end,
})
