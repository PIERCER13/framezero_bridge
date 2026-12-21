-- Adaptadores extras de inventário: wasabi_inventory, devix-inventory, bp_inventory.
-- Inspirado em r_bridge, Newb_Bridge e dirk_lib.

local function safe(fn, fallback)
    local ok, res = pcall(fn)
    if ok and res ~= nil then return res end
    return fallback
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
        return safe(function() return exports.wasabi_inventory:GetInventory(src) end, {})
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
        return safe(function() return exports["devix-inventory"]:GetInventory(src) end, {})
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
        return safe(function() return exports["bp_inventory"]:GetInventory(src) end, {})
    end,
    getItemLabel = function(item) return item end,
    getItemWeight = function() return 0 end,
})
