--[[
    FRAMEZERO BRIDGE - PROPRIEDADES / MORADIAS / HOUSING & PROPERTIES

    [PT] Adaptador unificado de moradias. Suporta framezero_housing, mirtin_homes, ps-housing,
         qb-houses, qbx_properties, qs-housing, bcs_housing, loaf_housing e nolag_properties.
    [EN] Unified housing adapter. Supports framezero_housing, mirtin_homes, ps-housing, qb-houses,
         qbx_properties, qs-housing, bcs_housing, loaf_housing and nolag_properties.
]]

framezero.Housing = framezero.Housing or {}

local SYSTEMS = {
    "framezero_housing",
    "mirtin_homes",
    "ps-housing",
    "qbx_properties",
    "qb-houses",
    "qs-housing",
    "bcs_housing",
    "loaf_housing",
    "nolag_properties",
    "beta_housing",
    "bs-houses",
}

function framezero.Housing.Detect()
    for _, name in ipairs(SYSTEMS) do
        if framezero.IsStarted(name) then return name end
    end
    return nil
end

function framezero.Housing.GetOwnedProperties(src)
    src = tonumber(src) or src
    local id = framezero.API.GetPlayerId(src)
    if not id then return {} end

    local sys = framezero.Housing.Detect()
    local out = {}

    if sys == "framezero_housing" then
        local uid = tonumber(id)
        local ok, list = pcall(function() return exports["framezero_housing"]:getAllPropertyList() end)
        if ok and type(list) == "table" then
            for label, entry in pairs(list) do
                local dok, data = pcall(function() return exports["framezero_housing"]:getPropertyData(label) end)
                local d = (dok and type(data) == "table") and data or (type(entry) == "table" and entry or nil)
                if d and tonumber(d.userID) == uid then
                    out[#out + 1] = {
                        id = tostring(d.id or label),
                        label = d.label or tostring(label),
                        coords = d.outsideCoords or d.coords,
                        price = tonumber(d.price) or 0,
                        status = d.rented and "rented" or "owned",
                    }
                end
            end
        end
        return out
    elseif sys == "mirtin_homes" then
        local uid = tonumber(id)
        if uid and framezero.DB.TableExists("mirtin_users_homes") then
            local rows = framezero.DB.Query([[
                SELECT u.id, u.houseID, u.tipo, h.coords, h.price
                FROM `mirtin_users_homes` u
                LEFT JOIN `mirtin_homes` h ON h.id = u.houseID
                WHERE u.proprietario = ?
            ]], { uid }) or {}
            for _, r in ipairs(rows) do
                out[#out + 1] = {
                    id = tostring(r.houseID or r.id),
                    label = ("%s #%s"):format(r.tipo or "Imovel", tostring(r.houseID or r.id)),
                    coords = framezero.DecodeJson(r.coords),
                    price = tonumber(r.price) or 0,
                    status = "owned",
                }
            end
        end
        return out
    elseif sys == "ps-housing" and framezero.DB.TableExists("properties") then
        local rows = framezero.DB.Query("SELECT property_id, id, street, description, price, door_data FROM `properties` WHERE `owner_citizenid` = ?", { id }) or {}
        for _, r in ipairs(rows) do
            out[#out + 1] = {
                id = tostring(r.property_id or r.id),
                label = r.street or r.description or ("Property #" .. tostring(r.id)),
                coords = framezero.DecodeJson(r.door_data),
                price = tonumber(r.price) or 0,
                status = "owned",
            }
        end
        return out
    elseif sys == "bcs_housing" then
        local ok, homes = pcall(function() return exports["bcs_housing"]:GetOwnedHomes(id) end)
        if ok and type(homes) == "table" then
            for _, h in ipairs(homes) do
                out[#out + 1] = {
                    id = tostring(h.identifier or h.id or h.name),
                    label = h.name or h.label or "Property",
                    coords = h.entry or (h.properties and h.properties.entry),
                    price = tonumber(h.price) or 0,
                    status = "owned",
                }
            end
        end
        return out
    elseif sys == "qs-housing" and framezero.DB.TableExists("player_houses") then
        local rows = framezero.DB.Query("SELECT id, house FROM `player_houses` WHERE `citizenid` = ? OR `identifier` = ?", { id, id }) or {}
        for _, r in ipairs(rows) do
            out[#out + 1] = { id = tostring(r.id or r.house), label = r.house, status = "owned" }
        end
        return out
    elseif (sys == "qb-houses" or sys == "qbx_properties") and framezero.DB.TableExists("player_houses") then
        local rows = framezero.DB.Query("SELECT id, house FROM `player_houses` WHERE `citizenid` = ?", { id }) or {}
        for _, r in ipairs(rows) do
            out[#out + 1] = { id = tostring(r.id or r.house), label = r.house, status = "owned" }
        end
        return out
    elseif sys == "beta_housing" then
        local ok, list = pcall(function() return exports["beta_housing"]:getPlayerHouses(id) end)
        if ok and type(list) == "table" then
            for hid, v in pairs(list) do
                if type(v) == "table" then
                    out[#out + 1] = {
                        id = tostring(v.id or hid),
                        label = v.label or ((v.streetName or "") .. " " .. (v.location or tostring(hid))),
                        coords = v.enterCoords or v.coords,
                        price = tonumber(v.price) or 0,
                        status = tostring(v.owner) == id and "owned" or "key",
                    }
                end
            end
        end
        return out
    elseif sys == "bs-houses" and GlobalState and type(GlobalState.Houses) == "table" then
        for hid, v in pairs(GlobalState.Houses) do
            if type(v) == "table" and type(v.access) == "table" then
                local owned = tostring(v.access.citizenid or "") == id
                local hasKey = false
                if type(v.access.keyAccess) == "table" then
                    for _, ka in pairs(v.access.keyAccess) do
                        if tostring(ka) == id then hasKey = true break end
                    end
                end
                if owned or hasKey then
                    out[#out + 1] = {
                        id = tostring(v.id or hid),
                        label = v.name or v.label or ("House #" .. tostring(hid)),
                        coords = v.enterCoords or v.coords,
                        price = tonumber(v.price) or 0,
                        status = owned and "owned" or "key",
                    }
                end
            end
        end
        return out
    end

    return out
end

function framezero.Housing.HasPropertyAccess(src, propertyId)
    local want = tostring(propertyId or "")
    if want == "" then return false end
    for _, prop in ipairs(framezero.Housing.GetOwnedProperties(src)) do
        if prop.id == want or prop.label == want then return true end
    end
    return false
end
