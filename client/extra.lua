-- Trava do inventário e opções de target (zonas, jogadores e entidades).
-- Target aceito aqui: style_target, ox_target e qb-target (ou o forçado em Config.Target).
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
    if setting == "ox_target" or setting == "qb-target" or setting == "style_target" then
        return started(setting) and setting or nil
    end
    if setting == "none" then return nil end
    return (started("style_target") and "style_target")
        or (started("ox_target") and "ox_target")
        or (started("qb-target") and "qb-target")
        or nil
end

publish("GetTargetName", targetName)

-- Inventário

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

-- Conversões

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

-- Zonas

local zones, zoneEvents = {}, {}

-- O style_target só dispara eventos: um por opção, que chama a função guardada
local function styleZoneOptions(id, options)
    local list = {}
    for i, opt in ipairs(options) do
        local event = ("framezero_bridge:client:zone:%s:%d"):format(id, i)
        if not zoneEvents[event] then
            zoneEvents[event] = true
            AddEventHandler(event, function()
                local zone = zones[id]
                if zone and zone.options[i] then zone.options[i].onSelect(nil) end
            end)
        end
        list[i] = { event = event, label = opt.label, tunnel = "client" }
    end
    return list
end

local function removeZone(id)
    local zone = zones[id]
    if not zone then return end
    zones[id] = nil
    if not started(zone.target) then return end
    if zone.target == "style_target" then
        exports["style_target"]:RemCircleZone(id)
    elseif zone.target == "ox_target" then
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
    if target == "style_target" then
        exports["style_target"]:AddCircleZone(id, coords, radius, { name = id, useZ = true },
            { distance = distance, shop = id, options = styleZoneOptions(id, options) })
    elseif target == "ox_target" then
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

-- Opções em todos os jogadores

local players = {}

publish("AddTargetPlayer", function(id, option)
    local target = targetName()
    if not target then return false end
    -- o style_target não filtra por canInteract nos jogadores: a opção apareceria para todo mundo
    if target == "style_target" and option.canInteract then return false end
    players[id] = { target = target, option = option }
    if target == "style_target" then
        exports["style_target"]:AddGlobalPedOptions(id, {
            label = option.label,
            -- o style_target entrega o id do jogador no servidor
            onSelect = function(serverId)
                local player = serverId and GetPlayerFromServerId(serverId)
                local ped = player and player ~= -1 and GetPlayerPed(player) or nil
                option.onSelect(ped, serverId)
            end,
        })
    elseif target == "ox_target" then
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
    if entry.target == "style_target" then
        exports["style_target"]:RemGlobalPedOptions(id)
    elseif entry.target == "ox_target" then
        exports.ox_target:removeGlobalPlayer(oxNames(id, { entry.option }))
    else
        exports["qb-target"]:RemoveGlobalPlayer(labelsOf({ entry.option }))
    end
end)

-- Entidades locais (não sincronizadas)

local entities = {}

publish("AddTargetEntity", function(entity, options)
    local target = targetName()
    if not target then return false end
    local id = ("framezero_bridge:entity:%s"):format(entity)
    entities[entity] = { target = target, options = options, id = id }
    if target == "style_target" then
        local data = toQb(options)
        -- nem toda versão do style_target tem este export
        return (pcall(function() exports["style_target"]:AddTargetEntity(entity, data) end))
    elseif target == "ox_target" then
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
    if entry.target == "style_target" then
        pcall(function() exports["style_target"]:RemoveTargetEntity(entity) end)
    elseif entry.target == "ox_target" then
        exports.ox_target:removeLocalEntity(entity, oxNames(entry.id, entry.options))
    else
        exports["qb-target"]:RemoveTargetEntity(entity)
    end
end)
