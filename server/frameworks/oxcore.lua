--[[
    FRAMEZERO BRIDGE - FRAMEWORK OX_CORE / OX_CORE FRAMEWORK

    [PT] Adaptador do ox_core.
    [EN] Adapter for ox_core.
]]
local function player(src)
    local ok, p = pcall(function() return exports.ox_core:GetPlayer(src) end)
    return ok and p or nil
end

framezero.RegisterAdapter("framework", "oxcore", {
    priority = 33,

    detect = function() return framezero.IsStarted("ox_core") end,

    init = function()
        AddEventHandler("ox:playerLoaded", function(src) framezero.Internal.PlayerLoaded(src) end)
        AddEventHandler("ox:playerLogout", function(src) framezero.Internal.PlayerUnloaded(src) end)
        return true
    end,

    getId = function(src)
        local p = player(src)
        return p and p.charId and tostring(p.charId) or nil
    end,

    getSource = function(id)
        local ok, p = pcall(function() return exports.ox_core:GetPlayerFromCharId(tonumber(id)) end)
        return ok and p and p.source or nil
    end,

    getPlayers = function()
        local list = {}
        local ok, players = pcall(function() return exports.ox_core:GetPlayers() end)
        for _, p in pairs(ok and players or {}) do list[#list + 1] = p.source end
        return list
    end,

    getName = function(src)
        local p = player(src)
        if not p then return nil end
        return framezero.Trim((p.get("firstName") or "") .. " " .. (p.get("lastName") or ""))
    end,

    hasPermission = function(src, permission)
        if IsPlayerAceAllowed(src, permission) then return true end
        local p = player(src)
        return p ~= nil and p.getGroup(permission) ~= nil
    end,

    getJob = function(src)
        local p = player(src)
        if not p then return nil end
        local name, grade
        if p.getGroupByType then
            name, grade = p.getGroupByType("job")
        end
        if not name and p.get then
            name = p.get("activeGroup")
            if name then grade = p.getGroup and p.getGroup(name) or 0 end
        end
        if not name or name == "" then return nil end
        local gData = p.getGroupInfo and p.getGroupInfo(name) or nil
        return {
            name = name,
            label = (type(gData) == "table" and gData.label) or name,
            grade = tonumber(grade) or 0,
            gradeLabel = type(gData) == "table" and gData.grades and gData.grades[grade] or nil,
            onDuty = p.get and p.get("inService") ~= false or true,
        }
    end,

    getGang = function(src)
        local p = player(src)
        if not p or not p.getGroupByType then return nil end
        local name, grade = p.getGroupByType("gang")
        if not name or name == "" then return nil end
        local gData = p.getGroupInfo and p.getGroupInfo(name) or nil
        return {
            name = name,
            label = (type(gData) == "table" and gData.label) or name,
            grade = tonumber(grade) or 0,
            gradeLabel = type(gData) == "table" and gData.grades and gData.grades[grade] or nil,
        }
    end,

    -- Dinheiro em carteira = item "money" do ox_inventory
    -- Cash in wallet = "money" item of ox_inventory
    getMoney = function(src, acc)
        if acc == "cash" then return exports.ox_inventory:GetItemCount(src, "money") or 0 end
        local p = player(src)
        local account = p and p.getAccount and p.getAccount()
        return account and account.get and account.get("balance") or 0
    end,

    addMoney = function(src, amount, acc)
        if acc == "cash" then return exports.ox_inventory:AddItem(src, "money", amount) == true end
        local p = player(src)
        local account = p and p.getAccount and p.getAccount()
        if not account then return false end
        local result = account.addBalance({ amount = amount, message = "framezero" })
        return result == nil or result == true or (type(result) == "table" and result.success ~= false)
    end,

    removeMoney = function(src, amount, acc)
        if acc == "cash" then return exports.ox_inventory:RemoveItem(src, "money", amount) == true end
        local p = player(src)
        local account = p and p.getAccount and p.getAccount()
        if not account then return false end
        local result = account.removeBalance({ amount = amount, message = "framezero" })
        return result == nil or result == true or (type(result) == "table" and result.success ~= false)
    end,

    notify = function(src, kind, message, duration)
        if framezero.IsStarted("ox_lib") then
            TriggerClientEvent("ox_lib:notify", src, { description = message, type = kind == "info" and "inform" or kind, duration = duration })
            return
        end
        TriggerClientEvent("framezero_bridge:client:notify", src, kind, message, duration)
    end,
})
