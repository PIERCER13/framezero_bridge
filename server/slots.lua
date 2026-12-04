-- Itens por slot, metadados, baú, fome/sede e lista de itens.
-- Cada adaptador de inventário ganha aqui getSlots / addToSlot / removeFromSlot / setMetadata.
-- Inventários sem metadados por item (padrão do ESX, do vRP e standalone) não têm getSlots:
-- framezero.GetSlots devolve nil e framezero.SupportsMetadata() devolve false.

local function safe(fn, fallback)
    local ok, result = pcall(fn)
    if ok and result ~= nil then return result end
    if not ok then framezero.Log("debug", "slots: %s", tostring(result)) end
    return fallback
end

local function done(fn)
    local ok, result = pcall(fn)
    if not ok then framezero.Log("warn", "slots: %s", tostring(result)) end
    return ok and result ~= false and result ~= nil
end

local function filled(meta)
    if type(meta) == "table" and next(meta) ~= nil then return meta end
    return nil
end

-- Lista padronizada: { slot (texto), name, amount, metadata, durability, id }
local function normalize(items)
    local list = {}
    for key, it in pairs(items or {}) do
        local name = type(it) == "table" and (it.name or it.item)
        local amount = name and tonumber(it.amount or it.count or it.quantity) or 0
        if name and amount > 0 then
            list[#list + 1] = {
                slot = tostring(it.slot or key), name = name, amount = amount, id = it.id,
                metadata = filled(it.metadata) or filled(it.info) or {}, durability = it.durability,
            }
        end
    end
    return list
end

local function extend(kind, name, methods)
    local adapter = framezero.Adapters[kind][name]
    if not adapter then return end
    for key, fn in pairs(methods) do adapter[key] = fn end
end

-- style_inventory

local style = function() return exports["style_inventory"] end

local lastIds = {}

local function styleId(src)
    local id = framezero.API.GetPlayerId(src)
    if id then lastIds[src] = tonumber(id) or id end
    return lastIds[src]
end

local styleList
local function styleItem(name)
    styleList = styleList or safe(function() return style():getItemList() end, nil)
    return styleList and (styleList[name] or styleList[name:lower()])
end

local function styleSlots(src)
    local list = {}
    local id = styleId(src)
    if not id then return list end
    for slot, data in pairs(safe(function() return style():getCharacterInventory(id) end, {})) do
        if data.i and (tonumber(data.a) or 1) > 0 then
            list[#list + 1] = {
                slot = tostring(slot), name = data.i, amount = tonumber(data.a) or 1,
                metadata = data.md or {}, durability = data.d,
            }
        end
    end
    return list
end

framezero.RegisterAdapter("inventory", "style_inventory", {
    priority = 35,
    detect = function() return framezero.IsStarted("style_inventory") end,
    init = function() return true end,

    getItemCount = function(src, item)
        local id = styleId(src)
        return id and tonumber(safe(function() return style():getInventoryItemAmount(id, item) end, 0)) or 0
    end,
    canCarry = function() return true end,
    addItem = function(src, item, amount, metadata)
        local id = styleId(src)
        return id ~= nil and safe(function() return style():addInventoryItem(id, item, amount, true, nil, filled(metadata)) end, false) == true
    end,
    removeItem = function(src, item, amount)
        local id = styleId(src)
        return id ~= nil and safe(function() return style():removeInventoryItem(id, item, amount, true) end, false) == true
    end,
    getInventory = styleSlots,
    getItemLabel = function(item) local data = styleItem(item) return data and data.name or item end,
    getItemWeight = function(item) local data = styleItem(item) return data and tonumber(data.weight) or 0 end,
    getItemList = function() return safe(function() return style():getItemList() end, {}) end,

    getSlots = styleSlots,
    addToSlot = function(src, item, amount, metadata, slot, durability)
        local id = styleId(src)
        return id ~= nil and safe(function()
            return style():addInventoryItem(id, item, amount, true, slot, filled(metadata), durability)
        end, false) == true
    end,
    removeFromSlot = function(src, item, amount, slot)
        local id = styleId(src)
        return id ~= nil and safe(function() return style():removeInventoryItem(id, item, amount, true, slot) end, false) == true
    end,
    -- Troca todos os metadados do slot de uma vez (updateItemMetadata não apaga chaves).
    -- Não há Wait entre ler e gravar.
    setMetadata = function(src, slot, metadata)
        local id = styleId(src)
        local data = id and safe(function() return style():getCharacterInventory(id) end, nil)
        local entry = data and data[tostring(slot)]
        if not entry then return false end
        entry.md = filled(metadata)
        return done(function() style():setCharacterInventoryData(id, "inventory", data) return true end)
    end,
    openStash = function(src, id, weight, _, webhook)
        return done(function() return style():openExternalChest(src, id, weight, webhook) ~= false end)
    end,
})

-- ox_inventory

local ox = function() return exports.ox_inventory end

extend("inventory", "ox_inventory", {
    getSlots = function(src) return normalize(ox():GetInventoryItems(src)) end,
    addToSlot = function(src, item, amount, metadata, slot)
        return done(function() return ox():AddItem(src, item, amount, filled(metadata), tonumber(slot)) end)
    end,
    removeFromSlot = function(src, item, amount, slot)
        return done(function() return ox():RemoveItem(src, item, amount, nil, tonumber(slot)) == true end)
    end,
    setMetadata = function(src, slot, metadata)
        return done(function() ox():SetMetadata(src, tonumber(slot), metadata) return true end)
    end,
    openStash = function(src, id, weight, slots)
        return done(function()
            ox():RegisterStash(id, id, slots, weight * 1000)
            ox():forceOpenInventory(src, "stash", id)
            return true
        end)
    end,
    getItemList = function() return safe(function() return ox():Items() end, {}) end,
})

-- qs-inventory

local qs = function() return exports["qs-inventory"] end

extend("inventory", "qs-inventory", {
    getSlots = function(src) return normalize(qs():GetInventory(src)) end,
    addToSlot = function(src, item, amount, metadata, slot)
        return done(function() return qs():AddItem(src, item, amount, tonumber(slot), filled(metadata)) end)
    end,
    removeFromSlot = function(src, item, amount, slot)
        return done(function() return qs():RemoveItem(src, item, amount, tonumber(slot)) end)
    end,
    setMetadata = function(src, slot, metadata)
        return done(function() qs():SetItemMetadata(src, tonumber(slot), metadata) return true end)
    end,
    getItemList = function() return safe(function() return qs():GetItemList() end, {}) end,
})

-- codem-inventory

local codem = function() return exports["codem-inventory"] end

extend("inventory", "codem-inventory", {
    getSlots = function(src) return normalize(codem():GetInventory(nil, src)) end,
    addToSlot = function(src, item, amount, metadata, slot)
        return done(function() return codem():AddItem(src, item, amount, tonumber(slot), filled(metadata)) end)
    end,
    removeFromSlot = function(src, item, amount, slot)
        return done(function() return codem():RemoveItem(src, item, amount, tonumber(slot)) end)
    end,
    setMetadata = function(src, slot, metadata)
        return done(function() codem():SetItemMetadata(src, tonumber(slot), metadata) return true end)
    end,
    getItemList = function() return safe(function() return codem():GetItemList() end, {}) end,
})

-- core_inventory (trabalha pelo id do item, não pelo número do slot)

local core = function() return exports.core_inventory end
local function coreInv(src) return "content-" .. tostring(src) end

local function coreSlots(src)
    local list = normalize(core():getInventory(coreInv(src)))
    for _, entry in ipairs(list) do
        if entry.id then entry.slot = tostring(entry.id) end
    end
    return list
end

extend("inventory", "core_inventory", {
    getSlots = coreSlots,
    addToSlot = function(src, item, amount, metadata)
        return done(function() return core():addItem(coreInv(src), item, amount, filled(metadata)) end)
    end,
    removeFromSlot = function(src, _, amount, slot)
        return done(function() return core():removeItemExact(coreInv(src), slot, amount) end)
    end,
    setMetadata = function(src, slot, metadata)
        return done(function() core():updateMetadata(coreInv(src), slot, metadata) return true end)
    end,
})

-- ak47_inventory

local ak = function() return exports["ak47_inventory"] end

extend("inventory", "ak47_inventory", {
    getSlots = function(src) return normalize(ak():GetInventoryItems(src)) end,
    addToSlot = function(src, item, amount, metadata, slot)
        return done(function() return ak():AddItem(src, item, amount, tonumber(slot), filled(metadata)) end)
    end,
    removeFromSlot = function(src, item, amount, slot)
        return done(function() return ak():RemoveItem(src, item, amount, tonumber(slot)) end)
    end,
    setMetadata = function(src, slot, metadata)
        return done(function() ak():SetItemInfo(src, tonumber(slot), metadata) return true end)
    end,
})

-- tnet_inventory

local tnet = function() return exports.tnet_inventory end

extend("inventory", "tnet_inventory", {
    getSlots = function(src) return normalize(tnet():GetInventoryItems(src)) end,
    addToSlot = function(src, item, amount, metadata, slot)
        return done(function() return tnet():AddItem(src, item, amount, filled(metadata), tonumber(slot)) end)
    end,
    removeFromSlot = function(src, item, amount, slot)
        return done(function() return tnet():RemoveItem(src, item, amount, nil, tonumber(slot)) end)
    end,
    setMetadata = function(src, slot, metadata)
        return done(function() tnet():SetMetadata(src, tonumber(slot), metadata) return true end)
    end,
})

-- snt-inventory (sem função conhecida para trocar metadados: não suporta itens com metadados)

-- tgiann-inventory

local tgiann = function() return exports["tgiann-inventory"] end
local function tgiannSlots(src) return normalize(safe(function() return tgiann():GetPlayerItems(src) end, {})) end

local function sum(slots, item)
    local total = 0
    for _, entry in ipairs(slots) do
        if entry.name == item then total = total + entry.amount end
    end
    return total
end

framezero.RegisterAdapter("inventory", "tgiann-inventory", {
    priority = 23,
    detect = function() return framezero.IsStarted("tgiann-inventory") end,
    init = function() return true end,

    getItemCount = function(src, item) return sum(tgiannSlots(src), item) end,
    canCarry = function(src, item, amount) return safe(function() return tgiann():CanCarryItem(src, item, amount) end, true) == true end,
    addItem = function(src, item, amount, metadata)
        return done(function() return tgiann():AddItem(src, item, amount, nil, filled(metadata)) end)
    end,
    removeItem = function(src, item, amount)
        return done(function() return tgiann():RemoveItem(src, item, amount) end)
    end,
    getInventory = tgiannSlots,
    getSlots = tgiannSlots,
    addToSlot = function(src, item, amount, metadata, slot)
        return done(function() return tgiann():AddItem(src, item, amount, tonumber(slot), filled(metadata)) end)
    end,
    removeFromSlot = function(src, item, amount, slot)
        return done(function() return tgiann():RemoveItem(src, item, amount, tonumber(slot)) end)
    end,
    setMetadata = function(src, slot, metadata)
        for _, entry in ipairs(tgiannSlots(src)) do
            if entry.slot == tostring(slot) then
                return done(function() tgiann():UpdateItemMetadata(src, entry.name, tonumber(slot), metadata) return true end)
            end
        end
        return false
    end,
})

-- jaksam_inventory

local jaksam = function() return exports["jaksam_inventory"] end
local function jaksamSlots(src)
    local inventory = safe(function() return jaksam():getInventory(src) end, {})
    return normalize(inventory.items or inventory)
end

framezero.RegisterAdapter("inventory", "jaksam_inventory", {
    priority = 23,
    detect = function() return framezero.IsStarted("jaksam_inventory") end,
    init = function() return true end,

    getItemCount = function(src, item) return sum(jaksamSlots(src), item) end,
    canCarry = function(src, item, amount) return safe(function() return jaksam():canCarryItem(src, item, amount) end, true) == true end,
    addItem = function(src, item, amount, metadata)
        return done(function() return jaksam():addItem(src, item, amount, filled(metadata)) end)
    end,
    removeItem = function(src, item, amount)
        return done(function() return jaksam():removeItem(src, item, amount) end)
    end,
    getInventory = jaksamSlots,
    getSlots = jaksamSlots,
    addToSlot = function(src, item, amount, metadata, slot)
        return done(function() return jaksam():addItem(src, item, amount, filled(metadata), tonumber(slot)) end)
    end,
    removeFromSlot = function(src, item, amount, slot)
        return done(function() return jaksam():removeItem(src, item, amount, nil, tonumber(slot)) end)
    end,
    setMetadata = function(src, slot, metadata)
        return done(function() jaksam():setItemMetadataInSlot(src, tonumber(slot), metadata) return true end)
    end,
})

-- QBCore e Qbox sem inventário próprio detectado (qb-inventory, ps-inventory, lj-inventory)

local qbCore
local function qbPlayer(src)
    qbCore = qbCore or safe(function() return exports["qb-core"]:GetCoreObject() end, nil)
    return qbCore and qbCore.Functions.GetPlayer(src)
end

local function clamp(value) return math.max(0, math.min(100, value)) end

local qbMethods = {
    getSlots = function(src)
        local p = qbPlayer(src)
        return normalize(p and p.PlayerData.items)
    end,
    addToSlot = function(src, item, amount, metadata, slot)
        local p = qbPlayer(src)
        return p ~= nil and p.Functions.AddItem(item, amount, tonumber(slot), filled(metadata)) == true
    end,
    removeFromSlot = function(src, item, amount, slot)
        local p = qbPlayer(src)
        return p ~= nil and p.Functions.RemoveItem(item, amount, tonumber(slot)) == true
    end,
    setMetadata = function(src, slot, metadata)
        local p = qbPlayer(src)
        local items = p and p.PlayerData.items
        local entry = items and (items[tonumber(slot)] or items[tostring(slot)])
        if not entry then return false end
        entry.info = metadata
        p.Functions.SetPlayerData("items", items)
        return true
    end,
    openStash = function(src, id, weight, slots)
        return done(function()
            exports["qb-inventory"]:OpenInventory(src, id, { maxweight = weight * 1000, slots = slots })
            return true
        end)
    end,
    getItemList = function()
        qbCore = qbCore or safe(function() return exports["qb-core"]:GetCoreObject() end, nil)
        return qbCore and qbCore.Shared.Items or {}
    end,
    -- hunger/thirst positivos = mais fome e mais sede
    varyNeeds = function(src, hunger, thirst)
        local p = qbPlayer(src)
        if not p then return false end
        local meta = p.PlayerData.metadata
        local food = clamp((meta.hunger or 100) - hunger)
        local water = clamp((meta.thirst or 100) - thirst)
        p.Functions.SetMetaData("hunger", food)
        p.Functions.SetMetaData("thirst", water)
        TriggerClientEvent("hud:client:UpdateNeeds", src, food, water)
        return true
    end,
}

extend("framework", "qbcore", qbMethods)
extend("framework", "qbox", qbMethods)

-- ESX: esx_status guarda "saciedade" de 0 a 1000000
extend("framework", "esx", {
    varyNeeds = function(src, hunger, thirst)
        for status, value in pairs({ hunger = hunger, thirst = thirst }) do
            if value ~= 0 then
                TriggerClientEvent(value > 0 and "esx_status:remove" or "esx_status:add", src, status, math.floor(math.abs(value) * 10000))
            end
        end
        return true
    end,
})

-- vRP: valores maiores significam mais fome e mais sede
extend("framework", "vrp", {
    varyNeeds = function(src, hunger, thirst)
        local api = framezero.Vrp.server
        local name = framezero.Vrp.Pick("getUserId", "Passport")
        if not api or not name then return false end
        local id = api[name](src)
        if not id then return false end
        if hunger ~= 0 and framezero.Vrp.Has("varyHunger") then api.varyHunger(id, hunger) end
        if thirst ~= 0 and framezero.Vrp.Has("varyThirst") then api.varyThirst(id, thirst) end
        return true
    end,
})

-- API

local function adapterWith(method)
    local inventory = framezero.Active.inventory
    if inventory then
        if inventory[method] then return inventory end
        return nil
    end
    local framework = framezero.Active.framework
    if framework and framework[method] then return framework end
    return nil
end

local function publish(name, fn)
    framezero.API[name] = function(...)
        local custom = framezero.Custom[name]
        if custom then return custom(...) end
        return fn(...)
    end
end

local function slotCall(method, fallback, src, ...)
    src = tonumber(src)
    local adapter = src and GetPlayerName(src) and adapterWith(method)
    if not adapter then return fallback end
    return adapter[method](src, ...)
end

publish("SupportsMetadata", function()
    return adapterWith("getSlots") ~= nil and adapterWith("setMetadata") ~= nil
end)

publish("GetSlots", function(src) return slotCall("getSlots", nil, src) end)

publish("AddItemToSlot", function(src, item, amount, metadata, slot, durability)
    return slotCall("addToSlot", false, src, item, framezero.PositiveInt(amount) or 1, metadata, slot, durability) == true
end)

publish("RemoveItemFromSlot", function(src, item, amount, slot)
    return slotCall("removeFromSlot", false, src, item, framezero.PositiveInt(amount) or 1, slot) == true
end)

publish("SetSlotMetadata", function(src, slot, metadata)
    return slotCall("setMetadata", false, src, slot, metadata or {}) == true
end)

-- weight em kg
publish("OpenStash", function(src, id, weight, slots, webhook)
    return slotCall("openStash", false, src, tostring(id), tonumber(weight) or 50, tonumber(slots) or 50, webhook) == true
end)

publish("VaryNeeds", function(src, hunger, thirst)
    src = tonumber(src)
    local framework = framezero.Active.framework
    if not src or not framework or not framework.varyNeeds then return false end
    return framework.varyNeeds(src, tonumber(hunger) or 0, tonumber(thirst) or 0) == true
end)

publish("GetItemList", function()
    local adapter = adapterWith("getItemList")
    return adapter and adapter.getItemList() or {}
end)

publish("GetInventoryName", function()
    return framezero.Active.inventory and framezero.Active.inventory.name or "framework"
end)

framezero.Callback.Register("inventoryName", function()
    while not framezero.Ready do Wait(100) end
    return framezero.API.GetInventoryName()
end)
