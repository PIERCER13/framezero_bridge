--[[
    FRAMEZERO BRIDGE - INVENTÁRIOS ESTENDIDOS / EXTENDED INVENTORIES

    [PT] Adaptadores para ai-inventory, one_inventory, tgiann-inventory, jaksam_inventory,
         origen_inventory, qs-inventory-pro, codem-inventory e qb/ps/lj-inventory.
    [EN] Adapters for ai-inventory, one_inventory, tgiann-inventory, jaksam_inventory, origen_inventory,
         qs-inventory-pro, codem-inventory and qb/ps/lj-inventory.
]]

local function safe(fn, fb)
    local ok, res = pcall(fn)
    if ok and res ~= nil then return res end
    return fb
end

local function normalizeList(raw)
    local list = {}
    if type(raw) ~= "table" then return list end
    for slot, it in pairs(raw) do
        if type(it) == "table" and it.name then
            local amt = tonumber(it.count or it.amount) or 0
            if amt > 0 then
                list[#list + 1] = {
                    name = it.name,
                    label = it.label or it.name,
                    amount = amt,
                    slot = it.slot or tonumber(slot),
                    metadata = it.metadata or it.info,
                }
            end
        end
    end
    return list
end

-- 1. AI Core Inventory Layer (ai-core / ai-inventory)
framezero.RegisterAdapter("inventory", "ai-inventory", {
    priority = 32,
    detect = function() return framezero.IsStarted("ai-core") end,
    init = function() return true end,

    getItemCount = function(src, item)
        return tonumber(safe(function() return exports["ai-core"]:GetItemCount(src, item) end, 0)) or 0
    end,
    canCarry = function(src, item, amount)
        return safe(function()
            if exports["ai-core"].CanCarryItem then return exports["ai-core"]:CanCarryItem(src, item, amount) == true end
            return true
        end, true) == true
    end,
    addItem = function(src, item, amount, metadata)
        return safe(function() return exports["ai-core"]:AddItem(src, item, amount, metadata) == true end, false) == true
    end,
    removeItem = function(src, item, amount)
        return safe(function() return exports["ai-core"]:RemoveItem(src, item, amount) == true end, false) == true
    end,
    getInventory = function(src)
        return normalizeList(safe(function() return exports["ai-core"]:GetItems(src) end, {}))
    end,
    getItemLabel = function(item)
        return safe(function()
            local def = exports["ai-core"]:GetItemDefinition(item)
            return type(def) == "table" and def.label or item
        end, item)
    end,
    getItemWeight = function(item)
        return tonumber(safe(function()
            local def = exports["ai-core"]:GetItemDefinition(item)
            return type(def) == "table" and def.weight or 0
        end, 0)) or 0
    end,
    registerUsable = function(item, cb)
        return pcall(function() exports["ai-core"]:RegisterUsableItem(item, cb) end)
    end,
})

-- 2. one_inventory
framezero.RegisterAdapter("inventory", "one_inventory", {
    priority = 24,
    detect = function() return framezero.IsStarted("one_inventory") end,
    init = function() return true end,

    getItemCount = function(src, item)
        return tonumber(safe(function() return exports["one_inventory"]:GetItemCount(src, item) end, 0)) or 0
    end,
    canCarry = function(src, item, amount)
        return safe(function() return exports["one_inventory"]:CanCarryItem(src, item, amount) ~= false end, true) == true
    end,
    addItem = function(src, item, amount, metadata)
        local ok = safe(function() return exports["one_inventory"]:AddItem(src, item, amount, metadata) end, false)
        return ok == true
    end,
    removeItem = function(src, item, amount)
        local ok = safe(function() return exports["one_inventory"]:RemoveItem(src, item, amount) end, false)
        return ok == true
    end,
    getInventory = function(src)
        return normalizeList(safe(function()
            if exports["one_inventory"].GetInventoryItems then return exports["one_inventory"]:GetInventoryItems(src) end
            return {}
        end, {}))
    end,
    getItemLabel = function(item)
        return safe(function()
            local def = exports["one_inventory"]:GetItemDefinition(item)
            return type(def) == "table" and def.label or item
        end, item)
    end,
    getItemWeight = function() return 0 end,
})

-- 3. tgiann-inventory
framezero.RegisterAdapter("inventory", "tgiann-inventory", {
    priority = 24,
    detect = function() return framezero.IsStarted("tgiann-inventory") end,
    init = function() return true end,

    getItemCount = function(src, item)
        return tonumber(safe(function() return exports["tgiann-inventory"]:GetItemCount(src, item) end, 0)) or 0
    end,
    canCarry = function(src, item, amount)
        return safe(function() return exports["tgiann-inventory"]:CanCarryItem(src, item, amount) == true end, true) == true
    end,
    addItem = function(src, item, amount, metadata)
        return safe(function() return exports["tgiann-inventory"]:AddItem(src, item, amount, nil, metadata) == true end, false) == true
    end,
    removeItem = function(src, item, amount)
        return safe(function() return exports["tgiann-inventory"]:RemoveItem(src, item, amount) == true end, false) == true
    end,
    getInventory = function(src)
        return normalizeList(safe(function() return exports["tgiann-inventory"]:GetPlayerItems(src) end, {}))
    end,
    getItemLabel = function(item)
        return safe(function()
            local def = exports["tgiann-inventory"]:Items(item)
            return type(def) == "table" and def.label or item
        end, item)
    end,
    getItemWeight = function() return 0 end,
})

-- 4. jaksam_inventory
framezero.RegisterAdapter("inventory", "jaksam_inventory", {
    priority = 24,
    detect = function() return framezero.IsStarted("jaksam_inventory") end,
    init = function() return true end,

    getItemCount = function(src, item)
        return tonumber(safe(function() return exports["jaksam_inventory"]:getTotalItemAmount(src, item) end, 0)) or 0
    end,
    canCarry = function(src, item, amount)
        return safe(function() return exports["jaksam_inventory"]:canCarryItem(src, item, amount) == true end, true) == true
    end,
    addItem = function(src, item, amount, metadata)
        return safe(function() return exports["jaksam_inventory"]:addItem(src, item, amount, metadata) ~= false end, false) == true
    end,
    removeItem = function(src, item, amount)
        return safe(function() return exports["jaksam_inventory"]:removeItem(src, item, amount) ~= false end, false) == true
    end,
    getInventory = function(src)
        return normalizeList(safe(function() return exports["jaksam_inventory"]:getInventory(src) end, {}))
    end,
    getItemLabel = function(item)
        return safe(function() return exports["jaksam_inventory"]:getItemLabel(item) end, item)
    end,
    getItemWeight = function() return 0 end,
})

-- 5. origen_inventory
framezero.RegisterAdapter("inventory", "origen_inventory", {
    priority = 22,
    detect = function() return framezero.IsStarted("origen_inventory") end,
    init = function() return true end,

    getItemCount = function(src, item)
        return tonumber(safe(function() return exports["origen_inventory"]:getItemCount(src, item, false, false) end, 0)) or 0
    end,
    canCarry = function(src, item, amount)
        return safe(function() return exports["origen_inventory"]:CanCarryItems(src, item, amount) == true end, true) == true
    end,
    addItem = function(src, item, amount, metadata)
        return safe(function() return exports["origen_inventory"]:addItem(src, item, amount, metadata) == true end, false) == true
    end,
    removeItem = function(src, item, amount)
        return safe(function() return exports["origen_inventory"]:removeItem(src, item, amount) == true end, false) == true
    end,
    getInventory = function(src)
        local snap = safe(function() return exports["origen_inventory"]:GetPlayerInventory(src) end, {})
        local rows = type(snap) == "table" and (snap.inventory or snap.items or snap) or {}
        return normalizeList(rows)
    end,
    getItemLabel = function(item)
        return safe(function() return exports["origen_inventory"]:GetItemLabel(item) end, item)
    end,
    getItemWeight = function() return 0 end,
    registerUsable = function(item, cb)
        return pcall(function() exports["origen_inventory"]:CreateUseableItem(item, cb) end)
    end,
})

-- 6. qs-inventory-pro
framezero.RegisterAdapter("inventory", "qs-inventory-pro", {
    priority = 22,
    detect = function() return framezero.IsStarted("qs-inventory-pro") end,
    init = function() return true end,

    getItemCount = function(src, item)
        return tonumber(safe(function() return exports["qs-inventory-pro"]:GetItemTotalAmount(src, item) end, 0)) or 0
    end,
    canCarry = function(src, item, amount)
        return safe(function() return exports["qs-inventory-pro"]:CanCarryItem(src, item, amount) == true end, true) == true
    end,
    addItem = function(src, item, amount, metadata)
        return safe(function() return exports["qs-inventory-pro"]:AddItem(src, item, amount, nil, metadata) == true end, false) == true
    end,
    removeItem = function(src, item, amount)
        return safe(function() return exports["qs-inventory-pro"]:RemoveItem(src, item, amount) == true end, false) == true
    end,
    getInventory = function(src)
        return normalizeList(safe(function() return exports["qs-inventory-pro"]:GetInventory(src) end, {}))
    end,
    getItemLabel = function(item)
        return safe(function() return exports["qs-inventory-pro"]:GetItemLabel(item) end, item)
    end,
    getItemWeight = function() return 0 end,
    registerUsable = function(item, cb)
        return pcall(function() exports["qs-inventory-pro"]:CreateUsableItem(item, cb) end)
    end,
})

-- 7. codem-inventory
framezero.RegisterAdapter("inventory", "codem-inventory", {
    priority = 18,
    detect = function() return framezero.IsStarted("codem-inventory") end,
    init = function() return true end,

    getItemCount = function(src, item)
        return tonumber(safe(function() return exports["codem-inventory"]:GetItemsTotalAmount(src, item) end, 0)) or 0
    end,
    canCarry = function(src, item, amount)
        return safe(function() return exports["codem-inventory"]:CanCarryItem(src, item, amount) == true end, true) == true
    end,
    addItem = function(src, item, amount, metadata)
        return safe(function() return exports["codem-inventory"]:AddItem(src, item, amount, nil, metadata) == true end, false) == true
    end,
    removeItem = function(src, item, amount)
        return safe(function() return exports["codem-inventory"]:RemoveItem(src, item, amount) == true end, false) == true
    end,
    getInventory = function(src)
        local cid = framezero.API.GetPlayerId(src)
        if not cid then return {} end
        return normalizeList(safe(function() return exports["codem-inventory"]:GetInventory(cid, src) end, {}))
    end,
    getItemLabel = function(item) return item end,
    getItemWeight = function() return 0 end,
})

-- 8. qb-inventory / ps-inventory / lj-inventory
local function qbInvName()
    for _, n in ipairs({ "qb-inventory", "ps-inventory", "lj-inventory" }) do
        if framezero.IsStarted(n) then return n end
    end
    return nil
end

framezero.RegisterAdapter("inventory", "qb-inventory", {
    priority = 12,
    detect = function() return qbInvName() ~= nil end,
    init = function() return true end,

    getItemCount = function(src, item)
        local res = qbInvName()
        if res and exports[res].GetItemCount then
            local n = safe(function() return exports[res]:GetItemCount(src, item) end, nil)
            if type(n) == "number" then return n end
        end
        return framezero.Call("framework", "getItemCount", src, item) or 0
    end,
    canCarry = function(src, item, amount)
        local res = qbInvName()
        if res and exports[res].CanAddItem then
            local can = safe(function() return exports[res]:CanAddItem(src, item, amount) end, nil)
            if can ~= nil then return can == true end
        end
        return true
    end,
    addItem = function(src, item, amount, metadata)
        local res = qbInvName()
        if res and exports[res].AddItem then
            return safe(function() return exports[res]:AddItem(src, item, amount, nil, metadata) == true end, false) == true
        end
        return framezero.Call("framework", "addItem", src, item, amount, metadata) == true
    end,
    removeItem = function(src, item, amount)
        local res = qbInvName()
        if res and exports[res].RemoveItem then
            return safe(function() return exports[res]:RemoveItem(src, item, amount) == true end, false) == true
        end
        return framezero.Call("framework", "removeItem", src, item, amount) == true
    end,
    getInventory = function(src)
        return framezero.Call("framework", "getInventory", src) or {}
    end,
    getItemLabel = function(item) return item end,
    getItemWeight = function() return 0 end,
})
