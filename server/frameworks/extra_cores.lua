--[[
    FRAMEZERO BRIDGE - FRAMEWORKS EXTRAS / EXTRA FRAMEWORKS

    [PT] Adaptadores extras de framework FiveM: kora_core e whip_core.
    [EN] Extra FiveM framework adapters: kora_core and whip_core.
]]

local function safe(fn, fb)
    local ok, res = pcall(fn)
    if ok and res ~= nil then return res end
    return fb
end

-- kora_core
framezero.RegisterAdapter("framework", "kora_core", {
    priority = 10,
    detect = function() return framezero.IsStarted("kora_core") end,
    init = function() return true end,

    getId = function(src)
        return safe(function()
            local p = exports.kora_core:GetPlayer(src)
            return p and (p.citizenid or p.identifier or p.id) or nil
        end, nil)
    end,
    getSource = function(id)
        return safe(function()
            local p = exports.kora_core:GetPlayerByCitizenId(id)
            return p and (p.source or p.src) or nil
        end, nil)
    end,
    getPlayers = function()
        local list = {}
        for _, sid in ipairs(GetPlayers()) do list[#list + 1] = tonumber(sid) end
        return list
    end,
    getName = function(src)
        return safe(function()
            local p = exports.kora_core:GetPlayer(src)
            return p and (p.name or (p.charinfo and ((p.charinfo.firstname or "") .. " " .. (p.charinfo.lastname or "")))) or GetPlayerName(src)
        end, GetPlayerName(src))
    end,
    hasPermission = function(src, perm)
        return safe(function() return exports.kora_core:HasPermission(src, perm) == true end, false)
    end,
    getJob = function(src)
        return safe(function()
            local p = exports.kora_core:GetPlayer(src)
            local j = p and p.job
            if not j then return nil end
            return { name = j.name, label = j.label or j.name, grade = tonumber(j.grade and j.grade.level or j.grade) or 0, onDuty = j.onduty ~= false }
        end, nil)
    end,
    getMoney = function(src, account)
        return tonumber(safe(function()
            local p = exports.kora_core:GetPlayer(src)
            return p and p.Functions and p.Functions.GetMoney(account or "cash") or 0
        end, 0)) or 0
    end,
    addMoney = function(src, amount, account)
        return safe(function()
            local p = exports.kora_core:GetPlayer(src)
            return p and p.Functions and p.Functions.AddMoney(account or "cash", amount) ~= false
        end, false) == true
    end,
    removeMoney = function(src, amount, account)
        return safe(function()
            local p = exports.kora_core:GetPlayer(src)
            return p and p.Functions and p.Functions.RemoveMoney(account or "cash", amount) ~= false
        end, false) == true
    end,
    notify = function(src, kind, message, duration)
        TriggerClientEvent("framezero_bridge:notify", src, kind, message, duration)
    end,
    revive = function(src)
        TriggerClientEvent("framezero_bridge:client:heal", src, 200)
    end,
})

-- whip_core
framezero.RegisterAdapter("framework", "whip_core", {
    priority = 10,
    detect = function() return framezero.IsStarted("whip_core") end,
    init = function() return true end,

    getId = function(src)
        return safe(function()
            local p = exports.whip_core:GetPlayer(src)
            return p and (p.citizenid or p.identifier or p.id) or nil
        end, nil)
    end,
    getSource = function(id)
        return safe(function()
            local p = exports.whip_core:GetPlayerByIdentifier(id)
            return p and (p.source or p.src) or nil
        end, nil)
    end,
    getPlayers = function()
        local list = {}
        for _, sid in ipairs(GetPlayers()) do list[#list + 1] = tonumber(sid) end
        return list
    end,
    getName = function(src)
        return safe(function()
            local p = exports.whip_core:GetPlayer(src)
            return p and p.name or GetPlayerName(src)
        end, GetPlayerName(src))
    end,
    hasPermission = function(src, perm)
        return safe(function() return exports.whip_core:HasPermission(src, perm) == true end, false)
    end,
    getJob = function(src)
        return safe(function()
            local p = exports.whip_core:GetPlayer(src)
            local j = p and p.job
            if not j then return nil end
            return { name = j.name, label = j.label or j.name, grade = tonumber(j.grade) or 0, onDuty = j.onduty ~= false }
        end, nil)
    end,
    getMoney = function(src, account)
        return tonumber(safe(function() return exports.whip_core:GetMoney(src, account or "cash") end, 0)) or 0
    end,
    addMoney = function(src, amount, account)
        return safe(function() return exports.whip_core:AddMoney(src, amount, account or "cash") ~= false end, false) == true
    end,
    removeMoney = function(src, amount, account)
        return safe(function() return exports.whip_core:RemoveMoney(src, amount, account or "cash") ~= false end, false) == true
    end,
    notify = function(src, kind, message, duration)
        TriggerClientEvent("framezero_bridge:notify", src, kind, message, duration)
    end,
    revive = function(src)
        TriggerClientEvent("framezero_bridge:client:heal", src, 200)
    end,
})
