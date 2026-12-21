--[[
    FRAMEZERO BRIDGE - INVENTÁRIO STYLE / STYLE INVENTORY

    [PT] O style_inventory guarda itens pelo ID do personagem vRP, com chaves de slot em string.
    [EN] style_inventory stores items by vRP character ID, with string slot keys.
]]
local inv = exports["style_inventory"]
local usableItems = {}

local function character(src)
    return tonumber(framezero.API.GetPlayerId(src))
end

exports("UseRegisteredItem", function(src, item, slot, metadata)
    local cb = usableItems[item]
    if not cb then return false end
    local ok, err = pcall(cb, src, { name = item, slot = slot, metadata = metadata or {} })
    if not ok then
        print(("^1[framezero_bridge] UseRegisteredItem('%s') erro: %s^0"):format(tostring(item), tostring(err)))
        return false
    end
    return true
end)

framezero.RegisterAdapter("inventory", "style_inventory", {
    priority = 26,
    detect = function() return framezero.IsStarted("style_inventory") end,
    init = function() return true end,
    registerUsable = function(item, cb)
        if type(item) ~= "string" or item == "" or type(cb) ~= "function" then return false end
        usableItems[item] = cb
        return true
    end,
    getItemCount = function(src,item)
        local id = character(src)
        return id and tonumber(inv:getInventoryItemAmount(id,item)) or 0
    end,
    canCarry = function(src,item,amount)
        local id = character(src)
        return id and inv:canReceiveItems(id,item,amount) == true or false
    end,
    addItem = function(src,item,amount,metadata,slot)
        local id = character(src)
        return id and inv:addInventoryItem(id,item,amount,true,slot and tostring(slot),metadata) == true or false
    end,
    removeItem = function(src,item,amount,metadata,slot)
        local id = character(src)
        return id and inv:removeInventoryItem(id,item,amount,true,slot and tostring(slot)) == true or false
    end,
    getInventory = function(src)
        local id, list = character(src), {}
        if not id then return list end
        for slot,it in pairs(inv:getCharacterInventory(id) or {}) do
            if type(it) == "table" and it.i then
                list[#list+1] = {name=it.i, amount=tonumber(it.a) or 0, slot=tonumber(slot) or slot,
                    label=inv:getItemName(it.i), weight=inv:getItemWeight(it.i), metadata=it.md or {}}
            end
        end
        return list
    end,
    setMetadata = function(src,slot,metadata)
        local id = character(src)
        if not id then return false end
        for k,v in pairs(metadata) do
            if v ~= false and not inv:updateItemMetadata(id,tostring(slot),k,v) then return false end
        end
        return true
    end,
    getItemLabel = function(item) return inv:getItemName(item) end,
    getItemWeight = function(item) return inv:getItemWeight(item) end,
})
