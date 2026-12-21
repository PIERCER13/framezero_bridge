--[[
    FRAMEZERO BRIDGE - BAÚS / STASHES / STASHES

    [PT] Gerenciamento de baús compartilhados no servidor. Suporta ox_inventory, qs-inventory,
         snt-inventory e qb-inventory.
    [EN] Server-side shared stash management. Supports ox_inventory, qs-inventory, snt-inventory and
         qb-inventory.
]]

framezero = framezero or {}
framezero.Stashes = framezero.Stashes or {}

local function safe(fn, fallback)
    local ok, res = pcall(fn)
    if ok and res ~= nil then return res end
    return fallback
end

-- Registro guardado: stashes registrados ficam na memória da bridge e são reaplicados quando o
-- inventário (re)inicia, pois a maioria dos inventários perde os baús registrados ao reiniciar.
-- Stored registry: registered stashes stay in the bridge memory and are reapplied when the
-- inventory (re)starts, since most inventories lose registered stashes on restart.
framezero.Stashes.registry = framezero.Stashes.registry or {}

local INVENTORY_RESOURCES = {
    "ox_inventory", "qs-inventory", "qs-inventory-pro", "snt-inventory", "snt-inventory-pro",
    "ai-core", "ai-inventory",
}

local function applyStash(id, label, slots, weight, groups, coords)
    -- 0. ai-core (guarda os registros sozinho, mas aceita o reenvio)
    if framezero.IsStarted("ai-core") and exports["ai-core"] and exports["ai-core"].RegisterStash then
        local jobs
        if type(groups) == "table" then
            jobs = {}
            for k, v in pairs(groups) do jobs[#jobs + 1] = type(k) == "string" and k or v end
        elseif type(groups) == "string" then
            jobs = { groups }
        end
        safe(function() exports["ai-core"]:RegisterStash(id, label or id, slots, weight, jobs) end)
        return true
    end

    -- 1. ox_inventory
    if framezero.IsStarted("ox_inventory") and exports.ox_inventory and exports.ox_inventory.RegisterStash then
        safe(function()
            exports.ox_inventory:RegisterStash(id, label or id, slots, weight, nil, groups, coords)
        end)
        return true
    end

    -- 2. qs-inventory
    if framezero.IsStarted("qs-inventory") or framezero.IsStarted("qs-inventory-pro") then
        local res = framezero.IsStarted("qs-inventory-pro") and "qs-inventory-pro" or "qs-inventory"
        if exports[res] and exports[res].RegisterStash then
            safe(function() exports[res]:RegisterStash(id, label or id, slots, weight) end)
            return true
        end
    end

    -- 3. snt-inventory
    if framezero.IsStarted("snt-inventory-pro") or framezero.IsStarted("snt-inventory") then
        local snt = exports["snt-inventory-pro"] or exports["snt-inventory"]
        if snt and snt.registerChest then
            safe(function() snt:registerChest(id, { name = label or id, slots = slots, weight = weight }) end)
            return true
        end
    end

    return true
end

function framezero.Stashes.Register(id, label, slots, weight, groups, coords)
    if not id or id == "" then return false end
    slots = tonumber(slots) or 50
    weight = tonumber(weight) or 100000
    framezero.Stashes.registry[id] = { id = id, label = label, slots = slots, weight = weight, groups = groups, coords = coords }
    return applyStash(id, label, slots, weight, groups, coords)
end

-- Reaplica todos os stashes quando um inventário inicia (ou reinicia).
-- Reapplies all stashes when an inventory starts (or restarts).
AddEventHandler("onServerResourceStart", function(res)
    local isInventory = false
    for _, name in ipairs(INVENTORY_RESOURCES) do
        if name == res then isInventory = true break end
    end
    if not isInventory then return end
    CreateThread(function()
        Wait(1500) -- deixa o inventário terminar de subir / lets the inventory finish starting
        local count = 0
        for _, s in pairs(framezero.Stashes.registry) do
            applyStash(s.id, s.label, s.slots, s.weight, s.groups, s.coords)
            count = count + 1
        end
        if count > 0 then framezero.Log("info", "%d stash(es) reaplicados após o início de '%s'.", count, res) end
    end)
end)

function framezero.Stashes.Count(id, item)
    if not id or not item then return 0 end

    if framezero.IsStarted("ox_inventory") and exports.ox_inventory and exports.ox_inventory.Search then
        return tonumber(safe(function() return exports.ox_inventory:Search(id, "count", item) end, 0)) or 0
    end

    return 0
end

function framezero.Stashes.Add(id, item, count)
    count = framezero.PositiveInt(count) or 1
    if not id or not item then return false end

    if framezero.IsStarted("ox_inventory") and exports.ox_inventory and exports.ox_inventory.AddItem then
        return safe(function() return exports.ox_inventory:AddItem(id, item, count) == true end, false)
    end

    return false
end

function framezero.Stashes.Remove(id, item, count)
    count = framezero.PositiveInt(count) or 1
    if not id or not item then return false end

    if framezero.IsStarted("ox_inventory") and exports.ox_inventory and exports.ox_inventory.RemoveItem then
        return safe(function() return exports.ox_inventory:RemoveItem(id, item, count) == true end, false)
    end

    return false
end
