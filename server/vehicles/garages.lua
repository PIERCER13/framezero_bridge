--[[
    FRAMEZERO BRIDGE - GARAGENS / GARAGES

    [PT] Garagens unificadas: GiveVehicle, HasVehicle e GeneratePlate nas garagens suportadas.
    [EN] Unified garages: GiveVehicle, HasVehicle and GeneratePlate across the supported garages.
]]
local nation = function() return exports["nation-garages"] end

framezero.RegisterAdapter("vehicles", "nation-garages", {
    priority = 30,

    detect = function() return framezero.IsStarted("nation-garages") end,
    init = function() return true end,

    -- O nation-garages gera a própria placa; devolvemos a que ele criou.
    -- nation-garages generates its own plate; we return the one it created.
    giveVehicle = function(id, model, plate, opts)
        local data = nation():addUserVehicle(model, tonumber(id) or id, { plate = plate, type = opts.type })
        return data ~= nil, data and data.plate or plate
    end,

    hasVehicle = function(id, model)
        return nation():getUserVehicle(tonumber(id) or id, model) ~= nil
    end,

    plateExists = function(plate)
        local data = nation():getVehicleData(plate)
        return data ~= nil and next(data) ~= nil
    end,

    getPlayerVehicles = function(src)
        local ok, list = pcall(function() return nation():getPhoneVehicles(src) end)
        return ok and type(list) == "table" and list or {}
    end,
})

-- zloma_garages (AddVehicleToGarage, conforme a documentação da API do servidor)
-- zloma_garages (AddVehicleToGarage, as in the server API documentation)
framezero.RegisterAdapter("vehicles", "zloma_garages", {
    priority = 28,

    detect = function() return framezero.IsStarted("zloma_garages") end,
    init = function() return true end,

    -- O export recebe o source do jogador (precisa estar online) e devolve ok, placa|erro.
    -- The export takes the player's source (must be online) and returns ok, plate|error.
    giveVehicle = function(id, model, plate, opts)
        local src = framezero.API.GetSource(id) or (GetPlayerName(tostring(id)) and tonumber(id)) or nil
        if not src then return false end
        local ok, res = exports["zloma_garages"]:AddVehicleToGarage(src, {
            model = model,
            plate = plate,
            props = {},
            vehicleType = (opts and opts.type == "air" or opts and opts.type == "boat") and opts.type or "car",
            stored = 1,
        })
        if ok == true then return true, type(res) == "string" and res or plate end
        return false
    end,
})

-- qs-advancedgarages (GiveVehicle(source, { targetId, model, plate }, tipo), conforme a documentação)
-- qs-advancedgarages (GiveVehicle(source, { targetId, model, plate }, type), as in the documentation)
framezero.RegisterAdapter("vehicles", "qs-advancedgarages", {
    priority = 29,

    detect = function() return framezero.IsStarted("qs-advancedgarages") end,
    init = function() return true end,

    giveVehicle = function(id, model, plate, opts)
        local src = framezero.API.GetSource(id) or (GetPlayerName(tostring(id)) and tonumber(id)) or nil
        if not src then return false end
        local kind = (opts and (opts.type == "air" and "plane" or opts.type == "boat" and "boat")) or "vehicle"
        local ok = pcall(function()
            exports["qs-advancedgarages"]:GiveVehicle(src, { targetId = src, model = model, plate = plate }, kind)
        end)
        return ok == true, plate
    end,
})

-- framezero_garage (FrameZero vRP / Multi-framework)
framezero.RegisterAdapter("vehicles", "framezero_garage", {
    priority = 35,

    detect = function() return framezero.IsStarted("framezero_garage") end,
    init = function() return true end,

    giveVehicle = function(id, model, plate, opts)
        local fw = framezero.ActiveName("framework")
        if fw == "vrp" then
            return framezero.Call("framework", "giveVehicle", id, model, plate, opts)
        end
        if framezero.DB.TableExists("player_vehicles") then
            framezero.DB.Insert(
                "INSERT INTO `player_vehicles` (citizenid, vehicle, hash, mods, plate, garage, state) VALUES (?, ?, ?, '{}', ?, ?, 1)",
                { id, model, GetHashKey(model), plate, opts and opts.garage or Config.VehicleDefaults.Garage }
            )
            return true, plate
        end
        return false
    end,

    hasVehicle = function(id, model)
        if framezero.ActiveName("framework") == "vrp" then
            return framezero.Call("framework", "hasVehicle", id, model)
        end
        return framezero.DB.Scalar("SELECT 1 FROM player_vehicles WHERE citizenid = ? AND vehicle = ? LIMIT 1", { id, model }) ~= nil
    end,

    plateExists = function(plate)
        local trimmed = plate:gsub("^%s*(.-)%s*$", "%1")
        local ok, veh = pcall(function() return exports["framezero_garage"]:GetVehicle(trimmed) end)
        if ok and type(veh) == "table" then return true end
        if framezero.DB.TableExists("vrp_user_vehicles") then
            return framezero.DB.Scalar("SELECT 1 FROM vrp_user_vehicles WHERE plate = ? LIMIT 1", { trimmed }) ~= nil
        end
        if framezero.DB.TableExists("player_vehicles") then
            return framezero.DB.Scalar("SELECT 1 FROM player_vehicles WHERE plate = ? LIMIT 1", { trimmed }) ~= nil
        end
        return false
    end,

    getPlayerVehicles = function(src)
        local ok, list = pcall(function() return exports["framezero_garage"]:GetPhoneVehicles(src) end)
        if ok and type(list) == "table" then return list end
        local id = framezero.API.GetPlayerId(src)
        if id then
            local ok2, list2 = pcall(function() return exports["framezero_garage"]:GetOwnedVehicles(id) end)
            if ok2 and type(list2) == "table" then return list2 end
        end
        return {}
    end,
})

framezero.RegisterAdapter("vehicles", "qbx_vehicles", {
    priority = 20,

    detect = function() return framezero.IsStarted("qbx_vehicles") end,
    init = function() return true end,

    giveVehicle = function(id, model, plate, opts)
        local vehicleId = exports.qbx_vehicles:CreatePlayerVehicle({
            model = model,
            citizenid = id,
            garage = opts.garage or Config.VehicleDefaults.Garage,
            props = { plate = plate },
        })
        return vehicleId ~= nil, plate
    end,

    hasVehicle = function(id, model)
        return framezero.DB.Scalar("SELECT 1 FROM player_vehicles WHERE citizenid = ? AND vehicle = ? LIMIT 1", { id, model }) ~= nil
    end,

    plateExists = function(plate)
        return framezero.DB.Scalar("SELECT 1 FROM player_vehicles WHERE plate = ? LIMIT 1", { plate }) ~= nil
    end,

    getPlayerVehicles = function(_, id)
        return framezero.DB.Query("SELECT * FROM player_vehicles WHERE citizenid = ? OR owner = ?", { id, id }) or {}
    end,
})

-- Normaliza linhas SQL de garagens para uso direto em celulares/valet mantendo os campos brutos.
-- Normalizes garage SQL rows for direct use in phones/valet while keeping the raw fields.
local function normalizeGarageRows(rows)
    local out = {}
    for _, r in ipairs(type(rows) == "table" and rows or {}) do
        if type(r) == "table" then
            local props = nil
            if type(r.vehicle) == "string" and r.vehicle:sub(1, 1) == "{" then
                props = framezero.DecodeJson(r.vehicle)
            elseif type(r.mods) == "string" and r.mods:sub(1, 1) == "{" then
                props = framezero.DecodeJson(r.mods)
            end
            local state = tonumber(r.state)
            if state == nil then
                state = (r.stored == 1 or r.stored == true or r.in_garage == 1 or r.in_garage == true) and 1 or 0
            end
            r.plate  = tostring(r.plate or r.placa or (props and props.plate) or "")
            r.model  = tostring(r.model or (props and props.model) or r.vehicle or "")
            r.garage = tostring(r.garage or r.parking or r.garage_id or r.vehicleGarage or "Garagem")
            r.state  = state
            r.fuel   = tonumber(r.fuel or (props and props.fuelLevel)) or 100
            r.engine = tonumber(r.engine or (props and props.engineHealth)) or 1000
            r.body   = tonumber(r.body or (props and props.bodyHealth)) or 1000
            out[#out + 1] = r
        end
    end
    return out
end

-- jg-advancedgarages / cd_garage / loaf_garage / okokGarage / op-garages / codem-garage / qb-garages / qbx_garages / esx_garage
local function registerSqlGarage(name, priority, resourceNames, tbl, idCol, modelCol, extraInsert)
    framezero.RegisterAdapter("vehicles", name, {
        priority = priority,
        detect = function()
            for _, r in ipairs(resourceNames) do
                if framezero.IsStarted(r) then return true end
            end
            return false
        end,
        init = function() return true end,
        giveVehicle = function(id, model, plate, opts)
            if extraInsert then
                local ok, outPlate = extraInsert(id, model, plate, opts)
                if ok then return true, outPlate or plate end
            end
            if framezero.DB.TableExists(tbl) then
                local garage = opts and opts.garage or Config.VehicleDefaults.Garage
                framezero.DB.Insert(
                    ("INSERT INTO `%s` (`%s`, `%s`, `plate`, `garage`, `state`) VALUES (?, ?, ?, ?, 1)"):format(tbl, idCol, modelCol),
                    { id, model, plate, garage }
                )
                return true, plate
            end
            return false
        end,
        hasVehicle = function(id, model)
            if not framezero.DB.TableExists(tbl) then return false end
            return framezero.DB.Scalar(("SELECT 1 FROM `%s` WHERE `%s` = ? AND `%s` = ? LIMIT 1"):format(tbl, idCol, modelCol), { id, model }) ~= nil
        end,
        plateExists = function(plate)
            if not framezero.DB.TableExists(tbl) then return false end
            return framezero.DB.Scalar(("SELECT 1 FROM `%s` WHERE `plate` = ? LIMIT 1"):format(tbl), { plate:gsub("^%s*(.-)%s*$", "%1") }) ~= nil
        end,
        getPlayerVehicles = function(_, id)
            if not framezero.DB.TableExists(tbl) then return {} end
            return normalizeGarageRows(framezero.DB.Query(("SELECT * FROM `%s` WHERE `%s` = ?"):format(tbl, idCol), { id }) or {})
        end,
    })
end

registerSqlGarage("jg-advancedgarages", 24, { "jg-advancedgarages" }, "player_vehicles", "citizenid", "vehicle")
registerSqlGarage("cd_garage",          23, { "cd_garage" },          "player_vehicles", "citizenid", "vehicle")
registerSqlGarage("okokGarage",         21, { "okokGarage" },         "player_vehicles", "citizenid", "vehicle")
registerSqlGarage("op-garages",         21, { "op-garages", "op_garages" }, "player_vehicles", "citizenid", "vehicle")
registerSqlGarage("codem-garage",       21, { "codem-garage" },       "player_vehicles", "citizenid", "vehicle")
registerSqlGarage("loaf_garage",        21, { "loaf_garage" },        "owned_vehicles",  "owner",     "vehicle")
registerSqlGarage("vms_garagesv2",      21, { "vms_garagesv2" },      "player_vehicles", "citizenid", "vehicle")
registerSqlGarage("RxGarages",          21, { "RxGarages" },          "player_vehicles", "citizenid", "vehicle")
registerSqlGarage("qbx_garages",        21, { "qbx_garages" },        "player_vehicles", "citizenid", "vehicle")
registerSqlGarage("mGarage",            20, { "mGarage" },            "player_vehicles", "citizenid", "vehicle")
registerSqlGarage("bs-garages",         20, { "bs-garages" },         "player_vehicles", "citizenid", "vehicle")
registerSqlGarage("tgiann-realparking", 20, { "tgiann-realparking" }, "player_vehicles", "citizenid", "vehicle")
registerSqlGarage("qb-garages",         15, { "qb-garages" },         "player_vehicles", "citizenid", "vehicle")
registerSqlGarage("esx_garage",         14, { "esx_garage" },         "owned_vehicles",  "owner",     "vehicle")

-- qs-advancedgarages (Quasar Store)
-- https://docs.quasar-store.com
framezero.RegisterAdapter("vehicles", "qs-advancedgarages", {
    priority = 25,

    detect = function() return framezero.IsStarted("qs-advancedgarages") end,
    init = function() return true end,

    giveVehicle = function(id, model, plate, opts)
        local ok = pcall(function()
            if exports["qs-advancedgarages"].GiveVehicle then
                exports["qs-advancedgarages"]:GiveVehicle(id, model, plate, opts and opts.garage or Config.VehicleDefaults.Garage)
            end
        end)
        return ok, plate
    end,

    hasVehicle = function(id, model)
        return framezero.DB.Scalar("SELECT 1 FROM player_vehicles WHERE (citizenid = ? OR charid = ? OR owner = ?) AND vehicle = ? LIMIT 1", { id, id, id, model }) ~= nil
    end,

    plateExists = function(plate)
        local trimmed = plate:gsub("^%s*(.-)%s*$", "%1")
        if exports["qs-advancedgarages"].IsVehicleInsured then
            local ok, insured = pcall(function() return exports["qs-advancedgarages"]:IsVehicleInsured(trimmed) end)
            if ok and insured ~= nil then return true end
        end
        return framezero.DB.Scalar("SELECT 1 FROM player_vehicles WHERE plate = ? LIMIT 1", { trimmed }) ~= nil
    end,
})

-- nn_garages (NANO Scripts)
-- https://nanoscripts.gitbook.io/docs
framezero.RegisterAdapter("vehicles", "nn_garages", {
    priority = 22,

    detect = function() return framezero.IsStarted("nn_garages") end,
    init = function() return true end,

    giveVehicle = function(id, model, plate, opts)
        local ok = pcall(function()
            if exports["nn_garages"] and exports["nn_garages"].AddVehicle then
                exports["nn_garages"]:AddVehicle(id, model, plate, opts)
            end
        end)
        return ok, plate
    end,

    hasVehicle = function(id, model)
        return framezero.DB.Scalar("SELECT 1 FROM player_vehicles WHERE (citizenid = ? OR owner = ?) AND vehicle = ? LIMIT 1", { id, id, model }) ~= nil
    end,

    plateExists = function(plate)
        return framezero.DB.Scalar("SELECT 1 FROM player_vehicles WHERE plate = ? LIMIT 1", { plate }) ~= nil
    end,

    getPlayerVehicles = function(_, id)
        return normalizeGarageRows(framezero.DB.Query("SELECT * FROM player_vehicles WHERE citizenid = ? OR owner = ?", { id, id }) or {})
    end,
})
