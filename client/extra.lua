--[[
    FRAMEZERO BRIDGE - TARGET E INVENTÁRIO (CLIENTE) / TARGET & INVENTORY (CLIENT)

    [PT] Trava do inventário e opções de target (zonas, jogadores e entidades). Aceita ox_target,
         qb-target ou o forçado em Config.Target.
    [EN] Inventory lock and target options (zones, players and entities). Accepts ox_target, qb-target
         or the one forced in Config.Target.
]]
-- Trava do inventário e opções de target (zonas, jogadores e entidades).
-- Target aceito aqui: ox_target, qb-target (ou o forçado em Config.Target).
-- Inventory lock and target options (zones, players and entities).
-- Target accepted here: ox_target, qb-target (or the one forced in Config.Target).
--
-- option: { label, icon?, distance?, onSelect = function(entity, serverId), canInteract? = function(entity) }

local function publish(name, fn)
    framezero.API[name] = function(...)
        local custom = framezero.Custom[name]
        if custom then return custom(...) end
        return fn(...)
    end
end

local function started(resource) return GetResourceState(resource) == "started" end

local function targetName()
    local setting = Config.Target
    if setting == "ox_target" or setting == "qb-target" or setting == "tgiann-target" or setting == "sleepless_interact" then
        return started(setting) and setting or nil
    end
    if setting == "none" then return nil end
    return (started("ox_target") and "ox_target")
        or (started("qb-target") and "qb-target")
        or (started("tgiann-target") and "tgiann-target")
        or (started("sleepless_interact") and "sleepless_interact")
        or nil
end

publish("GetTargetName", targetName)

-- Inventário / Inventory

publish("SetInventoryBusy", function(busy)
    busy = busy == true
    if started("ox_inventory") or started("tgiann-inventory") or started("ak47_inventory") then
        LocalPlayer.state.invBusy = busy
    elseif started("jaksam_inventory") then
        exports["jaksam_inventory"]:setInventoryDisabled(busy)
    elseif started("qs-inventory") then
        exports["qs-inventory"]:setInventoryDisabled(busy)
    elseif started("core_inventory") then
        if busy then exports["core_inventory"]:lockInventory() else exports["core_inventory"]:unlockInventory() end
    elseif started("qb-inventory") or started("ps-inventory") then
        LocalPlayer.state:set("inv_busy", busy, true)
    end
end)

-- Conversões / Conversions

local function serverIdOf(entity)
    if not entity or entity == 0 or not IsPedAPlayer(entity) then return nil end
    local player = NetworkGetPlayerIndexFromPed(entity)
    return player ~= -1 and GetPlayerServerId(player) or nil
end

local function entityOf(data)
    if type(data) == "table" then return data.entity end
    return data
end

local function toOx(id, options)
    local list = {}
    for i, opt in ipairs(options) do
        list[i] = {
            name = ("%s:%d"):format(id, i), label = opt.label, icon = opt.icon, distance = opt.distance or 2.0,
            canInteract = opt.canInteract and function(entity) return opt.canInteract(entity) end or nil,
            onSelect = function(data)
                local entity = entityOf(data)
                opt.onSelect(entity, serverIdOf(entity))
            end,
        }
    end
    return list
end

local function toQb(options)
    local list = {}
    for i, opt in ipairs(options) do
        list[i] = {
            label = opt.label, icon = opt.icon, canInteract = opt.canInteract,
            action = function(data)
                local entity = entityOf(data)
                opt.onSelect(entity, serverIdOf(entity))
            end,
        }
    end
    return { options = list, distance = (options[1] and options[1].distance) or 2.0 }
end

local function labelsOf(options)
    local labels, names = {}, {}
    for i, opt in ipairs(options) do labels[i] = opt.label end
    return labels, names
end

local function oxNames(id, options)
    local names = {}
    for i = 1, #options do names[i] = ("%s:%d"):format(id, i) end
    return names
end

-- Zonas / Zones

local zones = {}

local function removeZone(id)
    local zone = zones[id]
    if not zone then return end
    zones[id] = nil
    if not started(zone.target) then return end
    if zone.target == "ox_target" then
        exports.ox_target:removeZone(zone.handle)
    else
        exports["qb-target"]:RemoveZone(id)
    end
end

publish("AddTargetZone", function(id, coords, radius, options, distance)
    removeZone(id)
    local target = targetName()
    if not target then return false end
    distance = distance or 2.0
    local zone = { target = target, options = options }
    zones[id] = zone
    if target == "ox_target" then
        local list = toOx(id, options)
        for _, opt in ipairs(list) do opt.distance = distance end
        zone.handle = exports.ox_target:addSphereZone({ coords = coords, radius = radius, options = list })
    else
        local data = toQb(options)
        data.distance = distance
        exports["qb-target"]:AddCircleZone(id, coords, radius, { name = id, useZ = true }, data)
    end
    return true
end)

publish("RemoveTargetZone", removeZone)

-- Opções em todos os jogadores / Options on all players

local players = {}

publish("AddTargetPlayer", function(id, option)
    local target = targetName()
    if not target then return false end
    players[id] = { target = target, option = option }
    if target == "ox_target" then
        exports.ox_target:addGlobalPlayer(toOx(id, { option }))
    else
        exports["qb-target"]:AddGlobalPlayer(toQb({ option }))
    end
    return true
end)

publish("RemoveTargetPlayer", function(id)
    local entry = players[id]
    if not entry then return end
    players[id] = nil
    if not started(entry.target) then return end
    if entry.target == "ox_target" then
        exports.ox_target:removeGlobalPlayer(oxNames(id, { entry.option }))
    else
        exports["qb-target"]:RemoveGlobalPlayer(labelsOf({ entry.option }))
    end
end)

-- Entidades locais (não sincronizadas) / Local entities (not synced)

local entities = {}

publish("AddTargetEntity", function(entity, options)
    local target = targetName()
    if not target then return false end
    local id = ("framezero_bridge:entity:%s"):format(entity)
    entities[entity] = { target = target, options = options, id = id }
    if target == "ox_target" then
        exports.ox_target:addLocalEntity(entity, toOx(id, options))
    else
        exports["qb-target"]:AddTargetEntity(entity, toQb(options))
    end
    return true
end)

publish("RemoveTargetEntity", function(entity)
    local entry = entities[entity]
    if not entry then return end
    entities[entity] = nil
    if not started(entry.target) then return end
    if entry.target == "ox_target" then
        exports.ox_target:removeLocalEntity(entity, oxNames(entry.id, entry.options))
    else
        exports["qb-target"]:RemoveTargetEntity(entity)
    end
end)
