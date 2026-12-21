--[[
    FRAMEZERO BRIDGE - INVENTÁRIOS EXTRAS / EXTRA INVENTORIES

    [PT] Adaptadores para wasabi_inventory, devix-inventory, bp_inventory, codem-inventoryv2,
         hex_4_inventory e jpr-inventory. Retorna o inventário normalizado.
    [EN] Adapters for wasabi_inventory, devix-inventory, bp_inventory, codem-inventoryv2,
         hex_4_inventory and jpr-inventory. Returns the normalized inventory.
]]

local function safe(fn, fallback)
    local ok, res = pcall(fn)
    if ok and res ~= nil then return res end
    return fallback
end

-- Normaliza para {name,label,amount,slot,metadata} / Normalizes to the bridge's standard item list (same as others.lua)
local function normalize(items)
    local list = {}
    for slot, it in pairs(items or {}) do
        if type(it) == "table" and it.name then
            list[#list + 1] = {
                name = it.name, label = it.label, amount = tonumber(it.amount or it.count) or 0,
                slot = it.slot or tonumber(slot), metadata = it.info or it.metadata,
            }
        end
    end
    return list
end

-- wasabi_inventory
framezero.RegisterAdapter("inventory", "wasabi_inventory", {
    priority = 22,
    detect = function() return framezero.IsStarted("wasabi_inventory") end,
    init = function() return true end,
    getItemCount = function(src, item)
        return tonumber(safe(function() return exports.wasabi_inventory:GetItemCount(src, item) end, 0)) or 0
    end,
    canCarry = function(src, item, amount)
        return safe(function() return exports.wasabi_inventory:CanCarryItem(src, item, amount) end, true) ~= false
    end,
    addItem = function(src, item, amount, metadata)
        return safe(function() return exports.wasabi_inventory:AddItem(src, item, amount, metadata) end, false) ~= false
    end,
    removeItem = function(src, item, amount, metadata)
        return safe(function() return exports.wasabi_inventory:RemoveItem(src, item, amount, metadata) end, false) ~= false
    end,
    getInventory = function(src)
        return normalize(safe(function() return exports.wasabi_inventory:GetInventory(src) end, {}))
    end,
    getItemLabel = function(item) return item end,
    getItemWeight = function() return 0 end,
})

-- devix-inventory
framezero.RegisterAdapter("inventory", "devix-inventory", {
    priority = 21,
    detect = function() return framezero.IsStarted("devix-inventory") end,
    init = function() return true end,
    getItemCount = function(src, item)
        return tonumber(safe(function() return exports["devix-inventory"]:GetItemCount(src, item) end, 0)) or 0
    end,
    canCarry = function(src, item, amount)
        return safe(function() return exports["devix-inventory"]:CanCarryItem(src, item, amount) end, true) ~= false
    end,
    addItem = function(src, item, amount, metadata)
        return safe(function() return exports["devix-inventory"]:AddItem(src, item, amount, metadata) end, false) ~= false
    end,
    removeItem = function(src, item, amount)
        return safe(function() return exports["devix-inventory"]:RemoveItem(src, item, amount) end, false) ~= false
    end,
    getInventory = function(src)
        return normalize(safe(function() return exports["devix-inventory"]:GetInventory(src) end, {}))
    end,
    getItemLabel = function(item) return item end,
    getItemWeight = function() return 0 end,
})

-- bp_inventory
framezero.RegisterAdapter("inventory", "bp_inventory", {
    priority = 21,
    detect = function() return framezero.IsStarted("bp_inventory") end,
    init = function() return true end,
    getItemCount = function(src, item)
        return tonumber(safe(function() return exports["bp_inventory"]:GetItemCount(src, item) end, 0)) or 0
    end,
    canCarry = function(src, item, amount)
        return safe(function() return exports["bp_inventory"]:CanCarryItem(src, item, amount) end, true) ~= false
    end,
    addItem = function(src, item, amount, metadata)
        return safe(function() return exports["bp_inventory"]:AddItem(src, item, amount, metadata) end, false) ~= false
    end,
    removeItem = function(src, item, amount)
        return safe(function() return exports["bp_inventory"]:RemoveItem(src, item, amount) end, false) ~= false
    end,
    getInventory = function(src)
        return normalize(safe(function() return exports["bp_inventory"]:GetInventory(src) end, {}))
    end,
    getItemLabel = function(item) return item end,
    getItemWeight = function() return 0 end,
})

-- codem-inventoryv2
framezero.RegisterAdapter("inventory", "codem-inventoryv2", {
    priority = 22,
    detect = function() return framezero.IsStarted("codem-inventoryv2") end,
    init = function() return true end,
    getItemCount = function(src, item)
        return tonumber(safe(function() return exports["codem-inventoryv2"]:GetItemsTotalAmount(src, item) end, 0)) or 0
    end,
    canCarry = function() return true end,
    addItem = function(src, item, amount, metadata)
        return safe(function() return exports["codem-inventoryv2"]:AddItem(src, item, amount, nil, metadata) end, false) ~= false
    end,
    removeItem = function(src, item, amount)
        return safe(function() return exports["codem-inventoryv2"]:RemoveItem(src, item, amount) end, false) ~= false
    end,
    getInventory = function(src)
        return normalize(safe(function() return exports["codem-inventoryv2"]:GetInventory(nil, src) end, {}))
    end,
    getItemLabel = function(item) return item end,
    getItemWeight = function() return 0 end,
})

-- hex_4_inventory
framezero.RegisterAdapter("inventory", "hex_4_inventory", {
    priority = 21,
    detect = function() return framezero.IsStarted("hex_4_inventory") end,
    init = function() return true end,
    getItemCount = function(src, item)
        return tonumber(safe(function() return exports["hex_4_inventory"]:GetItemCount(src, item) end, 0)) or 0
    end,
    canCarry = function(src, item, amount)
        return safe(function() return exports["hex_4_inventory"]:CanCarryItem(src, item, amount) end, true) ~= false
    end,
    addItem = function(src, item, amount, metadata)
        return safe(function() return exports["hex_4_inventory"]:AddItem(src, item, amount, metadata) end, false) ~= false
    end,
    removeItem = function(src, item, amount)
        return safe(function() return exports["hex_4_inventory"]:RemoveItem(src, item, amount) end, false) ~= false
    end,
    getInventory = function(src)
        return normalize(safe(function() return exports["hex_4_inventory"]:GetInventory(src) end, {}))
    end,
    getItemLabel = function(item) return item end,
    getItemWeight = function() return 0 end,
})

-- jpr-inventory
framezero.RegisterAdapter("inventory", "jpr-inventory", {
    priority = 21,
    detect = function() return framezero.IsStarted("jpr-inventory") end,
    init = function() return true end,
    getItemCount = function(src, item)
        local it = safe(function() return exports["jpr-inventory"]:GetItemByName(src, item) end, nil)
        return it and tonumber(it.amount or it.count) or 0
    end,
    canCarry = function() return true end,
    addItem = function(src, item, amount, metadata)
        return safe(function() return exports["jpr-inventory"]:AddItem(src, item, amount, nil, metadata) end, false) ~= false
    end,
    removeItem = function(src, item, amount)
        return safe(function() return exports["jpr-inventory"]:RemoveItem(src, item, amount) end, false) ~= false
    end,
    getInventory = function(src)
        return normalize(safe(function() return exports["jpr-inventory"]:GetInventory(src) end, {}))
    end,
    getItemLabel = function(item) return item end,
    getItemWeight = function() return 0 end,
})
