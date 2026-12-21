--[[
    FRAMEZERO BRIDGE - REGISTRO DE ITENS / ITEM REGISTRY

    [PT] Registro centralizado de itens e geração de arquivos prontos: generated/ox_items.lua,
         generated/qb_items.lua e generated/esx_items.sql.
    [EN] Centralized item registry and paste-ready file generation: generated/ox_items.lua,
         generated/qb_items.lua and generated/esx_items.sql.
]]

framezero = framezero or {}
framezero.ItemsRegistry = framezero.ItemsRegistry or {}

local registered = {}

local function sqlEscape(str)
    return tostring(str or ""):gsub("\\", "\\\\"):gsub("'", "''")
end

local function luaEscape(str)
    return tostring(str or ""):gsub("\\", "\\\\"):gsub("'", "\\'")
end

local function exportGeneratedFiles()
    local names = {}
    for name in pairs(registered) do names[#names + 1] = name end
    table.sort(names)
    if #names == 0 then return end

    local oxLines = { "-- Gerado automaticamente por framezero_bridge. Cole em ox_inventory/data/items.lua" }
    local qbLines = { "-- Gerado automaticamente por framezero_bridge. Cole em qb-core/shared/items.lua" }
    local esxLines = { "-- Gerado automaticamente por framezero_bridge. Execute no banco MySQL (ESX)." }

    for _, name in ipairs(names) do
        local it = registered[name]
        local label = luaEscape(it.label or name)
        local desc = luaEscape(it.description or "")
        local weight = math.floor(tonumber(it.weight) or 0)
        local stack = it.stack == false and "false" or "true"
        local close = it.close == false and "false" or "true"

        oxLines[#oxLines + 1] = ("['%s'] = { label = '%s', weight = %d, stack = %s, close = %s, description = '%s' },")
            :format(luaEscape(name), label, weight, stack, close, desc)

        qbLines[#qbLines + 1] = ("['%s'] = { name = '%s', label = '%s', weight = %d, type = 'item', image = '%s.png', unique = %s, useable = %s, shouldClose = %s, description = '%s' },")
            :format(luaEscape(name), luaEscape(name), label, weight, luaEscape(it.image or name), it.stack == false and "true" or "false", it.onUse and "true" or "false", close, desc)

        esxLines[#esxLines + 1] = ("INSERT IGNORE INTO `items` (`name`, `label`, `weight`, `rare`, `can_remove`) VALUES ('%s', '%s', %d, 0, 1);")
            :format(sqlEscape(name), sqlEscape(it.label or name), math.max(1, math.floor(weight / 1000)))
    end

    SaveResourceFile(framezero.Resource, "generated/ox_items.lua", table.concat(oxLines, "\n") .. "\n", -1)
    SaveResourceFile(framezero.Resource, "generated/qb_items.lua", table.concat(qbLines, "\n") .. "\n", -1)
    SaveResourceFile(framezero.Resource, "generated/esx_items.sql", table.concat(esxLines, "\n") .. "\n", -1)
end

function framezero.ItemsRegistry.Register(items)
    if type(items) ~= "table" then return false end
    local missing = {}
    local existing = framezero.API and framezero.API.GetItemList and framezero.API.GetItemList() or {}
    local checkMissing = type(existing) == "table" and next(existing) ~= nil

    for _, it in ipairs(items) do
        if type(it) == "table" and type(it.name) == "string" and it.name ~= "" then
            registered[it.name] = it
            if type(it.onUse) == "function" and framezero.API and framezero.API.RegisterUsableItem then
                framezero.API.RegisterUsableItem(it.name, it.onUse)
            end
            if checkMissing and existing[it.name] == nil then
                missing[#missing + 1] = it.name
            end
        end
    end

    pcall(exportGeneratedFiles)

    if #missing > 0 then
        framezero.Log("warn", "Itens registrados ausentes no inventário ativo (%s): %s. Veja framezero_bridge/generated/",
            tostring(#missing), table.concat(missing, ", "))
    end
    return true, missing
end

function framezero.ItemsRegistry.GetAll()
    return registered
end
