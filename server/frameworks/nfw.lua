--[[
    FRAMEZERO BRIDGE - FRAMEWORK NYO (NFW) / NYO FRAMEWORK (NFW)

    [PT] Adaptador para o framework brasileiro Nyo Framework (nfw / nyofw).
    [EN] Adapter for the Brazilian Nyo Framework (nfw / nyofw).
]]

local function safe(fn, fb)
    local ok, res = pcall(fn)
    if ok and res ~= nil then return res end
    return fb
end

local function nfwRes()
    if framezero.IsStarted("nfw") then return "nfw" end
    if framezero.IsStarted("nyo_modules") then return "nyo_modules" end
    return nil
end

local function exp()
    local r = nfwRes()
    return r and exports[r] or nil
end

local function charId(src)
    local e = exp()
    if not e then return nil end
    return safe(function()
        if e.getCharId then return e:getCharId(src) end
        if e.getUserId then return e:getUserId(src) end
        return nil
    end, nil)
end

framezero.RegisterAdapter("framework", "nfw", {
    priority = 12,
    detect = function() return framezero.IsStarted("nfw") end,
    init = function()
        AddEventHandler("nfw:playerSpawn", function(_, src) framezero.Internal.PlayerLoaded(src) end)
        AddEventHandler("nfw:playerLeave", function(_, src) framezero.Internal.PlayerUnloaded(src) end)
        return true
    end,

    getId = function(src)
        local id = charId(src)
        return id and tostring(id) or nil
    end,
    getSource = function(id)
        local e = exp()
        if not e then return nil end
        return safe(function()
            if e.getUserSource then return e:getUserSource(tonumber(id) or id) end
            return nil
        end, nil)
    end,
    getPlayers = function()
        local list = {}
        for _, sid in ipairs(GetPlayers()) do list[#list + 1] = tonumber(sid) end
        return list
    end,
    getName = function(src)
        local e = exp()
        local id = charId(src)
        if e and id and e.getCharacterIdentity then
            local ident = safe(function() return e:getCharacterIdentity(id) end, nil)
            if type(ident) == "table" then
                local full = framezero.Trim((ident.name or "") .. " " .. (ident.last_name or ident.firstname or ""))
                if full ~= "" then return full end
            end
        end
        return GetPlayerName(src)
    end,
    hasPermission = function(src, perm)
        local e = exp()
        local id = charId(src)
        if not e or not id then return false end
        return safe(function()
            if e.hasPermission then return e:hasPermission(id, perm) == true end
            return false
        end, false)
    end,
    getJob = function(src)
        local e = exp()
        local id = charId(src)
        if not e or not id then return nil end
        return safe(function()
            if e.getUserGroupByType then
                local g = e:getUserGroupByType(id, "job")
                if g and g ~= "" then return { name = g, label = g, grade = 0, onDuty = true } end
            end
            return nil
        end, nil)
    end,

    -- Dinheiro / Money (exports verificados: getMoney, tryPayment, giveMoney, getBankMoney, setBankMoney, giveBankMoney)
    getMoney = function(src, account)
        local e = exp()
        local id = charId(src)
        if not e or not id then return 0 end
        if account == "bank" then
            return tonumber(safe(function() return e:getBankMoney(id) end, 0)) or 0
        end
        return tonumber(safe(function() return e:getMoney(id) end, 0)) or 0
    end,
    addMoney = function(src, amount, account)
        local e = exp()
        local id = charId(src)
        if not e or not id then return false end
        if account == "bank" then
            return safe(function() e:giveBankMoney(id, amount); return true end, false) == true
        end
        return safe(function() e:giveMoney(id, amount); return true end, false) == true
    end,
    removeMoney = function(src, amount, account)
        local e = exp()
        local id = charId(src)
        if not e or not id then return false end
        if account == "bank" then
            local bal = tonumber(safe(function() return e:getBankMoney(id) end, 0)) or 0
            if bal < amount then return false end
            return safe(function() e:setBankMoney(id, bal - amount); return true end, false) == true
        end
        return safe(function() return e:tryPayment(id, amount) == true end, false) == true
    end,

    -- Itens / Items (exports verificados: getInventoryItemAmount, giveInventoryItem, tryGetInventoryItem)
    getItemCount = function(src, item)
        local e = exp()
        local id = charId(src)
        if not e or not id then return 0 end
        return tonumber(safe(function() return e:getInventoryItemAmount(id, item) end, 0)) or 0
    end,
    canCarry = function(src, item, amount)
        local e = exp()
        local id = charId(src)
        if not e or not id then return true end
        return safe(function()
            local w = tonumber(e:getInventoryWeight(id)) or 0
            local mw = tonumber(e:getInventoryMaxWeight(id)) or 0
            local iw = tonumber(e:getItemWeight(item)) or 0
            if mw <= 0 then return true end
            return (w + iw * amount) <= mw
        end, true) == true
    end,
    addItem = function(src, item, amount)
        local e = exp()
        local id = charId(src)
        if not e or not id then return false end
        return safe(function() e:giveInventoryItem(id, item, amount); return true end, false) == true
    end,
    removeItem = function(src, item, amount)
        local e = exp()
        local id = charId(src)
        if not e or not id then return false end
        return safe(function() return e:tryGetInventoryItem(id, item, amount) == true end, false) == true
    end,

    notify = function(src, kind, message, duration)
        local tipo = (kind == "success" and "sucesso") or (kind == "error" and "erro") or "importante"
        TriggerClientEvent("Notify", src, tipo, tostring(message), tonumber(duration) or 5000)
    end,
    revive = function(src)
        TriggerClientEvent("framezero_bridge:client:heal", src, 200)
    end,
})
