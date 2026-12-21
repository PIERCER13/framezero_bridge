--[[
    FRAMEZERO BRIDGE - OUTROS INVENTÁRIOS / OTHER INVENTORIES

    [PT] Adaptadores para codem-inventory, core_inventory, ak47_inventory, mInventory, bs-inventory e
         similares.
    [EN] Adapters for codem-inventory, core_inventory, ak47_inventory, mInventory, bs-inventory and
         similar.
]]
local function safe(fn, fallback)
    local ok, result = pcall(fn)
    if ok and result ~= nil then return result end
    return fallback
end

-- Resultado em 3 estados / Three-state result: true = ok, false = falhou, nil = o export não devolveu nada
local function tri(fn)
    local ok, res = pcall(fn)
    if not ok or res == false then return false end
    if res == nil then return nil end
    return true
end

-- Quando o export não devolve nada, confirma pela contagem do item em vez de assumir falha.
-- When the export returns nothing, confirms through the item count instead of assuming failure.
local function guard(def)
    local count, rawAdd, rawRemove = def.getItemCount, def.addItem, def.removeItem
    if not (count and rawAdd and rawRemove) then return def end
    def.addItem = function(src, item, amount, ...)
        local before = tonumber(count(src, item)) or 0
        local res = rawAdd(src, item, amount, ...)
        if res ~= nil then return res end
        return (tonumber(count(src, item)) or 0) >= before + (tonumber(amount) or 0)
    end
    def.removeItem = function(src, item, amount, ...)
        local before = tonumber(count(src, item)) or 0
        local res = rawRemove(src, item, amount, ...)
        if res ~= nil then return res end
        return (tonumber(count(src, item)) or 0) <= before - (tonumber(amount) or 0)
    end
    return def
end

local function normalize(items, amountKey)
    local list = {}
    for slot, it in pairs(items or {}) do
        if type(it) == "table" and it.name then
            list[#list + 1] = {
                name = it.name, label = it.label, amount = tonumber(it[amountKey] or it.amount or it.count) or 0,
                slot = it.slot or tonumber(slot), metadata = it.info or it.metadata,
            }
        end
    end
    return list
end

-- codem-inventory
local codem = function() return exports["codem-inventory"] end

framezero.RegisterAdapter("inventory", "codem-inventory", guard({
    priority = 22,
    detect = function() return framezero.IsStarted("codem-inventory") end,
    init = function() return true end,

    getItemCount = function(src, item) return tonumber(safe(function() return codem():GetItemsTotalAmount(src, item) end, 0)) or 0 end,
    canCarry = function() return true end,
    addItem = function(src, item, amount, metadata) return tri(function() return codem():AddItem(src, item, amount, nil, metadata) end) end,
    removeItem = function(src, item, amount) return tri(function() return codem():RemoveItem(src, item, amount) end) end,
    getInventory = function(src) return normalize(safe(function() return codem():GetInventory(nil, src) end, {}), "amount") end,
    getItemLabel = function(item)
        local list = safe(function() return codem():GetItemList() end, {})
        return list[item] and list[item].label or item
    end,
    getItemWeight = function(item)
        local list = safe(function() return codem():GetItemList() end, {})
        return list[item] and list[item].weight or 0
    end,
}))

-- core_inventory
local core = function() return exports.core_inventory end
local function coreInv(src) return "content-" .. tostring(src) end

framezero.RegisterAdapter("inventory", "core_inventory", guard({
    priority = 21,
    detect = function() return framezero.IsStarted("core_inventory") end,
    init = function() return true end,

    getItemCount = function(src, item) return tonumber(safe(function() return core():getItemCount(coreInv(src), item) end, 0)) or 0 end,
    canCarry = function(src, item, amount) return safe(function() return core():canCarry(coreInv(src), item, amount) end, true) == true end,
    addItem = function(src, item, amount, metadata) return tri(function() return core():addItem(coreInv(src), item, amount, metadata) end) end,
    removeItem = function(src, item, amount) return tri(function() return core():removeItem(coreInv(src), item, amount) end) end,
    getInventory = function(src) return normalize(safe(function() return core():getInventory(coreInv(src)) end, {}), "count") end,
}))

-- ak47_inventory
local ak = function() return exports["ak47_inventory"] end

framezero.RegisterAdapter("inventory", "ak47_inventory", guard({
    priority = 21,
    detect = function() return framezero.IsStarted("ak47_inventory") end,
    init = function() return true end,

    getItemCount = function(src, item) return tonumber(safe(function() return ak():GetAmount(src, item) end, 0)) or 0 end,
    canCarry = function(src, item, amount) return safe(function() return ak():CanCarryItem(src, item, amount) end, true) == true end,
    addItem = function(src, item, amount, metadata) return tri(function() return ak():AddItem(src, item, amount, nil, metadata) end) end,
    removeItem = function(src, item, amount) return tri(function() return ak():RemoveItem(src, item, amount) end) end,
    getInventory = function(src) return normalize(safe(function() return ak():GetInventoryItems(src) end, {}), "count") end,
}))

-- ak47_qb_inventory
local akqb = function() return exports["ak47_qb_inventory"] end

framezero.RegisterAdapter("inventory", "ak47_qb_inventory", guard({
    priority = 21,
    detect = function() return framezero.IsStarted("ak47_qb_inventory") end,
    init = function() return true end,

    getItemCount = function(src, item) return tonumber(safe(function() return akqb():GetAmount(src, item) end, 0)) or 0 end,
    canCarry = function(src, item, amount) return safe(function() return akqb():CanCarryItem(src, item, amount) end, true) == true end,
    addItem = function(src, item, amount, metadata) return tri(function() return akqb():AddItem(src, item, amount, nil, metadata) end) end,
    removeItem = function(src, item, amount) return tri(function() return akqb():RemoveItem(src, item, amount) end) end,
    getInventory = function(src) return normalize(safe(function() return akqb():GetInventoryItems(src) end, {}), "amount") end,
}))

-- mInventory / bs-inventory
local function registerQbInvAdapter(name)
    local res = function() return exports[name] end
    framezero.RegisterAdapter("inventory", name, {
        priority = 20,
        detect = function() return framezero.IsStarted(name) end,
        init = function() return true end,

        getItemCount = function(src, item)
            local c = safe(function()
                if res().GetItemTotalAmount then return res():GetItemTotalAmount(src, item) end
                if res().GetItemCount then return res():GetItemCount(src, item) end
                return nil
            end, nil)
            if type(c) == "number" then return c end
            return framezero.Call("framework", "getItemCount", src, item) or 0
        end,
        canCarry = function(src, item, amount)
            local ok = safe(function()
                if res().CanAddItem then return res():CanAddItem(src, item, amount) end
                return nil
            end, nil)
            if ok ~= nil then return ok == true end
            return true
        end,
        addItem = function(src, item, amount, metadata)
            local ok = safe(function()
                if res().AddItem then return res():AddItem(src, item, amount, nil, metadata) ~= false end
                return nil
            end, nil)
            if ok ~= nil then return ok end
            return framezero.Call("framework", "addItem", src, item, amount, metadata) == true
        end,
        removeItem = function(src, item, amount)
            local ok = safe(function()
                if res().RemoveItem then return res():RemoveItem(src, item, amount) ~= false end
                return nil
            end, nil)
            if ok ~= nil then return ok end
            return framezero.Call("framework", "removeItem", src, item, amount) == true
        end,
        getInventory = function(src)
            local items = safe(function()
                if res().GetInventory then return res():GetInventory(src) end
                return nil
            end, nil)
            if type(items) == "table" then return normalize(items, "amount") end
            return framezero.Call("framework", "getInventory", src) or {}
        end,
    })
end

registerQbInvAdapter("mInventory")
registerQbInvAdapter("bs-inventory")
