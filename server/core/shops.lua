--[[
    FRAMEZERO BRIDGE - LOJAS / SHOPS

    [PT] Lojas com autoridade no servidor: valida loja, item, quantidade (1-1000), estoque, grupo, saldo
         e CanCarry, com refund em falha.
    [EN] Server-authoritative shops: validates shop, item, count (1-1000), stock, group, balance and
         CanCarry, with a refund on failure.
]]

framezero = framezero or {}
framezero.Shops = framezero.Shops or {}

local registry = {}

local function allowedGroup(src, groups)
    if not groups then return true end
    if type(groups) == "string" then
        local job = framezero.API.GetJob(src)
        return job and job.name == groups or framezero.API.HasPermission(src, groups)
    end
    if type(groups) == "table" then
        local job = framezero.API.GetJob(src)
        if #groups > 0 then
            for _, g in ipairs(groups) do
                if (job and job.name == g) or framezero.API.HasPermission(src, g) then return true end
            end
            return false
        else
            for g, minGrade in pairs(groups) do
                if job and job.name == g and (tonumber(job.grade) or 0) >= (tonumber(minGrade) or 0) then
                    return true
                end
            end
            return false
        end
    end
    return true
end

function framezero.Shops.Register(id, def)
    if type(id) ~= "string" or id == "" or type(def) ~= "table" then return false end
    local itemsByName = {}
    local list = {}
    for _, it in ipairs(def.items or {}) do
        if type(it) == "table" and type(it.name) == "string" and tonumber(it.price) then
            local entry = {
                name = it.name,
                price = math.max(0, math.floor(tonumber(it.price))),
                count = it.count ~= nil and math.max(0, math.floor(tonumber(it.count))) or nil,
                metadata = type(it.metadata) == "table" and it.metadata or nil,
                currency = it.currency,
            }
            itemsByName[entry.name] = entry
            list[#list + 1] = entry
        end
    end
    registry[id] = {
        id = id,
        label = def.label or id,
        groups = def.groups,
        items = list,
        itemsByName = itemsByName,
        res = GetInvokingResource() or framezero.Resource,
    }

    -- Integra nativamente com ox_inventory se disponível
    -- Integrates natively with ox_inventory if available
    if framezero.IsStarted("ox_inventory") and exports.ox_inventory.RegisterShop then
        pcall(function()
            local oxItems = {}
            for _, it in ipairs(list) do
                oxItems[#oxItems + 1] = {
                    name = it.name,
                    price = it.price,
                    count = it.count,
                    metadata = it.metadata,
                    currency = it.currency,
                }
            end
            exports.ox_inventory:RegisterShop(id, {
                name = def.label or id,
                groups = type(def.groups) == "table" and def.groups or nil,
                inventory = oxItems,
            })
        end)
    end
    return true
end

function framezero.Shops.Open(src, id)
    src = tonumber(src)
    local shop = registry[id]
    if not src or not GetPlayerName(src) or not shop then return false end
    if not allowedGroup(src, shop.groups) then return false, "not_allowed" end

    if framezero.IsStarted("ox_inventory") and exports.ox_inventory.forceOpenInventory then
        local ok = pcall(function() exports.ox_inventory:forceOpenInventory(src, "shop", { type = id }) end)
        if ok then return true end
    end
    return false
end

function framezero.Shops.Buy(src, shopId, itemName, count, account)
    src = tonumber(src)
    if not src or not GetPlayerName(src) then return false, "no_player" end
    local shop = registry[shopId]
    if not shop then return false, "no_shop" end
    local item = shop.itemsByName[itemName]
    if not item then return false, "no_item" end

    count = math.floor(tonumber(count) or 0)
    if count < 1 or count > 1000 then return false, "bad_count" end

    account = account or "cash"
    if account ~= "cash" and account ~= "bank" and account ~= "dirty" then
        return false, "bad_account"
    end

    if not allowedGroup(src, shop.groups) then return false, "not_allowed" end

    local lockKey = ("shop:%d:%s"):format(src, shopId)
    return framezero.Utils.WithLock(lockKey, function()
        if item.count ~= nil and item.count < count then
            return false, "no_stock"
        end
        local total = item.price * count
        if total > 0 and framezero.API.GetMoney(src, account) < total then
            return false, "no_funds"
        end
        if not framezero.API.CanCarry(src, item.name, count, item.metadata) then
            return false, "cannot_carry"
        end
        if total > 0 and not framezero.API.RemoveMoney(src, total, account) then
            return false, "no_funds"
        end
        local added = framezero.API.AddItem(src, item.name, count, item.metadata)
        if not added then
            if total > 0 then framezero.API.AddMoney(src, total, account) end
            return false, "failed"
        end
        if item.count ~= nil then
            item.count = item.count - count
        end
        return true, nil
    end)
end

AddEventHandler("onResourceStop", function(res)
    for id, shop in pairs(registry) do
        if shop.res == res then registry[id] = nil end
    end
end)
