--[[
    FRAMEZERO BRIDGE - PRISÃO / CADEIA / JAIL

    [PT] Adaptador unificado de prisão para scripts policiais e MDT. Suporta ai-core, qbx_prison,
         qb-prison, xt-prison, p_policejob, pickle_prisons, tk_jail, esx_tk_jail, qb-policejob,
         ps-policejob, esx_jail, esx-qalle-jail e rcore_prison.
    [EN] Unified jail adapter for police scripts and MDT. Supports ai-core, qbx_prison, qb-prison,
         xt-prison, p_policejob, pickle_prisons, tk_jail, esx_tk_jail, qb-policejob, ps-policejob,
         esx_jail, esx-qalle-jail and rcore_prison.
]]

framezero.Jail = framezero.Jail or {}

local ADAPTERS = {
    { resource = "ai-core",        apply = function(src, t, o) return exports["ai-core"]:JailPlayer(src, t, tonumber(o)) == true end },
    -- heyy_mdt: arrestPlayer({ user_id, arrestTime, officers_id, reason }); a doc dá o tempo em "meses" do vRP, então 1 minuto = 1 unidade
    -- heyy_mdt: arrestPlayer({ user_id, arrestTime, officers_id, reason }); the docs give the time in vRP "months", so 1 minute = 1 unit
    { resource = "heyy_mdt",       apply = function(src, t, o, r)
        local uid = framezero.API.GetPlayerId(src)
        local officer = o and framezero.API.GetPlayerId(o) or nil
        return pcall(function()
            exports["heyy_mdt"]:arrestPlayer({ user_id = tonumber(uid) or uid, arrestTime = t, officers_id = officer and (tonumber(officer) or officer) or nil, reason = r })
        end)
    end },
    -- frkn-prison: JailPlayer(copSource, targetSource, minutos, motivo)
    -- frkn-prison: JailPlayer(copSource, targetSource, minutes, reason)
    { resource = "frkn-prison",    apply = function(src, t, o, r) return pcall(function() exports["frkn-prison"]:JailPlayer(o or 0, src, t, r or "MDT") end) end },
    { resource = "qbx_prison",     apply = function(src, t) return pcall(function() return exports["qbx_prison"]:JailPlayer(src, t) end) end },
    { resource = "qb-prison",      apply = function(src, t) TriggerClientEvent("prison:client:Enter", src, t) return true end },
    { resource = "xt-prison",      apply = function(src, t) return pcall(function() return exports["xt-prison"]:JailPlayer(src, t) end) end },
    { resource = "p_policejob",    apply = function(src, t, o, r) return pcall(function() return exports["p_policejob"]:sendToJail(o, src, t, r or "MDT", false) end) end },
    { resource = "pickle_prisons", apply = function(src, t) return pcall(function() return exports["pickle_prisons"]:JailPlayer(src, t) end) end },
    { resource = "tk_jail",        apply = function(src, t) return pcall(function() return exports["tk_jail"]:jail(src, t) end) end },
    { resource = "esx_tk_jail",    apply = function(src, t) return pcall(function() return exports["esx_tk_jail"]:jail(src, t) end) end },
    { resource = "qb-policejob",   apply = function(src, t, _, r) return pcall(function() return exports["qb-policejob"]:JailPlayer(src, t, r or "MDT") end) end },
    { resource = "ps-policejob",   apply = function(src, t, _, r) return pcall(function() return exports["ps-policejob"]:JailPlayer(src, t, r or "MDT") end) end },
    { resource = "esx_jail",       apply = function(src, t) TriggerEvent("esx_jail:sendToJail", src, t, true) return true end },
    { resource = "esx-qalle-jail", apply = function(src, t) TriggerEvent("esx-qalle-jail:jailPlayer", src, t) return true end },
    { resource = "rcore_prison",   apply = function(src, t) return pcall(function() return exports["rcore_prison"]:JailPlayer(src, t) end) end },
}

function framezero.Jail.Detect()
    for _, adp in ipairs(ADAPTERS) do
        if framezero.IsStarted(adp.resource) then return adp end
    end
    return nil
end

function framezero.Jail.IsAvailable()
    if framezero.Jail.Detect() then return true end
    local fw = framezero.ActiveName("framework")
    return fw == "qbcore" or fw == "qbox" or fw == "aicore"
end

function framezero.Jail.SendToJail(targetSrc, minutes, reason, officerSrc)
    targetSrc = tonumber(targetSrc) or targetSrc
    local time = math.floor(tonumber(minutes) or 0)
    if time <= 0 or not targetSrc or not GetPlayerName(targetSrc) then return false end

    local adp = framezero.Jail.Detect()
    if adp then
        local ok, res = pcall(adp.apply, targetSrc, time, officerSrc, reason)
        if ok and res ~= false then return true end
    end

    local fw = framezero.ActiveName("framework")
    if fw == "qbcore" or fw == "qbox" or fw == "aicore" then
        TriggerClientEvent("prison:client:Enter", targetSrc, time)
        return true
    end
    return false
end
