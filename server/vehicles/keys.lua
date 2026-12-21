--[[
    FRAMEZERO BRIDGE - CHAVES DE VEÍCULO (SERVIDOR) / VEHICLE KEYS (SERVER)

    [PT] Chaves unificadas. Suporta ai-vehiclekeys, qbx_vehiclekeys, qb-vehiclekeys, qs-vehiclekeys,
         Renewed-Vehiclekeys, dusa_vehiclekeys, wasabi_carlock, mk_vehiclekeys, vehicles_keys,
         nation-garages, framezero_garage e vRP.
    [EN] Unified keys. Supports ai-vehiclekeys, qbx_vehiclekeys, qb-vehiclekeys, qs-vehiclekeys,
         Renewed-Vehiclekeys, dusa_vehiclekeys, wasabi_carlock, mk_vehiclekeys, vehicles_keys,
         nation-garages, framezero_garage and vRP.
]]

framezero = framezero or {}
framezero.VehicleKeys = framezero.VehicleKeys or {}

local function safe(fn)
    local ok, res = pcall(fn)
    return ok and res
end

local function cleanPlate(plate)
    return plate and plate:gsub("^%s*(.-)%s*$", "%1") or ""
end

local function findVehicleByPlate(plate)
    local target = cleanPlate(plate):upper()
    for _, veh in ipairs(GetAllVehicles()) do
        if DoesEntityExist(veh) then
            local p = cleanPlate(GetVehicleNumberPlateText(veh)):upper()
            if p == target then return veh end
        end
    end
    return nil
end

function framezero.VehicleKeys.Give(src, plate)
    src = tonumber(src)
    if not src or not plate or plate == "" then return false end
    plate = cleanPlate(plate)

    -- 0. ai-core / ai-vehiclekeys
    if framezero.IsStarted("ai-core") and exports["ai-core"].GiveVehicleKeys then
        if safe(function() return exports["ai-core"]:GiveVehicleKeys(src, plate) ~= false end) then
            return true
        end
    end

    -- 0b. zloma_garages (GiveVehicleKeys(source, plate))
    if framezero.IsStarted("zloma_garages") and exports["zloma_garages"].GiveVehicleKeys then
        if safe(function() exports["zloma_garages"]:GiveVehicleKeys(src, plate) return true end) then
            return true
        end
    end

    -- 1. qbx_vehiclekeys
    if framezero.IsStarted("qbx_vehiclekeys") then
        local veh = findVehicleByPlate(plate)
        if veh and exports.qbx_vehiclekeys and exports.qbx_vehiclekeys.GiveKeys then
            return safe(function() return exports.qbx_vehiclekeys:GiveKeys(src, veh) ~= false end) or true
        end
    end

    -- 2. qb-vehiclekeys
    if framezero.IsStarted("qb-vehiclekeys") then
        local ok = safe(function()
            if exports["qb-vehiclekeys"] and exports["qb-vehiclekeys"].GiveKeys then
                return exports["qb-vehiclekeys"]:GiveKeys(src, plate) ~= false
            end
            return false
        end)
        if not ok then
            TriggerClientEvent("qb-vehiclekeys:client:AddKeys", src, plate)
        end
        return true
    end

    -- 3. qs-vehiclekeys
    if framezero.IsStarted("qs-vehiclekeys") then
        safe(function() exports["qs-vehiclekeys"]:GiveKeys(plate, src) end)
        TriggerClientEvent("qs-vehiclekeys:client:AddKeys", src, plate)
        return true
    end

    -- 4. Renewed-Vehiclekeys / dusa_vehiclekeys / wasabi_carlock / mk_vehiclekeys / vehicles_keys
    if framezero.IsStarted("Renewed-Vehiclekeys") then
        safe(function() exports["Renewed-Vehiclekeys"]:addKey(src, plate) end)
        TriggerClientEvent("framezero_bridge:client:giveVehicleKeys", src, plate)
        return true
    end

    if framezero.IsStarted("dusa_vehiclekeys") then
        safe(function() exports["dusa_vehiclekeys"]:AddKey(src, plate) end)
        TriggerClientEvent("framezero_bridge:client:giveVehicleKeys", src, plate)
        return true
    end

    if framezero.IsStarted("wasabi_carlock") then
        safe(function() exports.wasabi_carlock:GiveKey(src, plate) end)
        return true
    end

    if framezero.IsStarted("MrNewbVehicleKeys") then
        safe(function() exports.MrNewbVehicleKeys:GiveKeysByPlate(src, plate) end)
        return true
    end

    if framezero.IsStarted("ak47_vehiclekeys") then
        safe(function() exports["ak47_vehiclekeys"]:GiveKey(src, plate) end)
        return true
    end

    if framezero.IsStarted("jg-vehiclekeys") then
        safe(function() exports["jg-vehiclekeys"]:GiveKeys(src, plate) end)
        return true
    end

    if framezero.IsStarted("t1ger_keys") then
        safe(function() exports["t1ger_keys"]:UpdateKeysToDatabase(plate, true) end)
        TriggerClientEvent("framezero_bridge:client:giveVehicleKeys", src, plate)
        return true
    end

    if framezero.IsStarted("0r-vehiclekeys") then
        safe(function() exports["0r-vehiclekeys"]:GiveKeys(src, plate) end)
        return true
    end

    if framezero.IsStarted("fivecode_carkeys") then
        safe(function() exports["fivecode_carkeys"]:GiveKey(src, plate) end)
        return true
    end

    if framezero.IsStarted("mk_vehiclekeys") or framezero.IsStarted("vehicles_keys") or framezero.IsStarted("mono_carkeys")
        or framezero.IsStarted("tgiann-hotwire") or framezero.IsStarted("cd_garage") or framezero.IsStarted("okokGarage")
        or framezero.IsStarted("mVehicle") then
        TriggerClientEvent("framezero_bridge:client:giveVehicleKeys", src, plate)
        return true
    end

    -- 5. Fallback geral client / vRP / Creative
    TriggerClientEvent("framezero_bridge:client:giveVehicleKeys", src, plate)
    return true
end

function framezero.VehicleKeys.Remove(src, plate)
    src = tonumber(src)
    if not src or not plate or plate == "" then return false end
    plate = cleanPlate(plate)

    if framezero.IsStarted("ai-core") and exports["ai-core"].RemoveVehicleKeys then
        safe(function() exports["ai-core"]:RemoveVehicleKeys(src, plate) end)
    elseif framezero.IsStarted("qb-vehiclekeys") then
        safe(function()
            if exports["qb-vehiclekeys"] and exports["qb-vehiclekeys"].RemoveKeys then
                exports["qb-vehiclekeys"]:RemoveKeys(src, plate)
            end
        end)
        TriggerClientEvent("qb-vehiclekeys:client:RemoveKeys", src, plate)
        return true
    elseif framezero.IsStarted("qs-vehiclekeys") then
        safe(function()
            exports["qs-vehiclekeys"]:RemoveKeys(plate, src)
        end)
        return true
    elseif framezero.IsStarted("Renewed-Vehiclekeys") then
        safe(function() exports["Renewed-Vehiclekeys"]:removeKey(src, plate) end)
    elseif framezero.IsStarted("mono_carkeys") then
        safe(function() TriggerEvent("mono_carkeys:DeleteKey", src, plate) end)
    end

    TriggerClientEvent("framezero_bridge:client:removeVehicleKeys", src, plate)
    return true
end
