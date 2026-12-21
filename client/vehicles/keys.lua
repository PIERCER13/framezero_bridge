--[[
    FRAMEZERO BRIDGE - CHAVES DE VEÍCULO (CLIENTE) / VEHICLE KEYS (CLIENT)

    [PT] Chaves unificadas. Suporta qb-vehiclekeys, qbx_vehiclekeys, qs-vehiclekeys,
         Renewed-Vehiclekeys, dusa_vehiclekeys, wasabi_carlock, mk_vehiclekeys, vehicles_keys,
         nation-garages, framezero_garage e vRP/Creative.
    [EN] Unified keys. Supports qb-vehiclekeys, qbx_vehiclekeys, qs-vehiclekeys, Renewed-Vehiclekeys,
         dusa_vehiclekeys, wasabi_carlock, mk_vehiclekeys, vehicles_keys, nation-garages,
         framezero_garage and vRP/Creative.
]]

framezero = framezero or {}
framezero.VehicleKeys = framezero.VehicleKeys or {}

local function cleanPlate(plate)
    return plate and plate:gsub("^%s*(.-)%s*$", "%1") or ""
end

local localKeys = {}

function framezero.VehicleKeys.Give(plate, veh)
    plate = cleanPlate(plate)
    if not plate or plate == "" then return false end
    localKeys[plate:upper()] = true

    if framezero.IsStarted("qbx_vehiclekeys") or framezero.IsStarted("qb-vehiclekeys") then
        TriggerEvent("vehiclekeys:client:SetOwner", plate)
        TriggerEvent("qb-vehiclekeys:client:AddKeys", plate)
    elseif framezero.IsStarted("qs-vehiclekeys") then
        local model = veh and DoesEntityExist(veh) and GetEntityArchetypeName(veh) or nil
        if exports["qs-vehiclekeys"].GiveKeys then
            pcall(function() exports["qs-vehiclekeys"]:GiveKeys(plate, model) end)
        end
        TriggerEvent("qs-vehiclekeys:client:AddKeys", plate)
    elseif framezero.IsStarted("Renewed-Vehiclekeys") then
        pcall(function() exports["Renewed-Vehiclekeys"]:addKey(plate) end)
    elseif framezero.IsStarted("dusa_vehiclekeys") then
        pcall(function() exports["dusa_vehiclekeys"]:AddKey(plate) end)
    elseif framezero.IsStarted("wasabi_carlock") then
        pcall(function() exports["wasabi_carlock"]:GiveKey(plate) end)
    elseif framezero.IsStarted("MrNewbVehicleKeys") then
        pcall(function() exports.MrNewbVehicleKeys:GiveKeysByPlate(plate) end)
    elseif framezero.IsStarted("ak47_vehiclekeys") then
        pcall(function() exports["ak47_vehiclekeys"]:GiveKey(plate) end)
    elseif framezero.IsStarted("jg-vehiclekeys") then
        pcall(function() exports["jg-vehiclekeys"]:GiveKeys(plate) end)
    elseif framezero.IsStarted("t1ger_keys") then
        pcall(function() exports["t1ger_keys"]:SetVehicleLocked(veh or 0, 0) end)
    elseif framezero.IsStarted("0r-vehiclekeys") then
        pcall(function() exports["0r-vehiclekeys"]:GiveKeys(plate) end)
    elseif framezero.IsStarted("fivecode_carkeys") then
        pcall(function() exports["fivecode_carkeys"]:GiveKey(plate) end)
    elseif framezero.IsStarted("tgiann-hotwire") then
        pcall(function() exports["tgiann-hotwire"]:GiveKeyPlate(plate) end)
    elseif framezero.IsStarted("cd_garage") then
        TriggerEvent("cd_garage:AddKeys", plate)
    elseif framezero.IsStarted("okokGarage") then
        TriggerServerEvent("okokGarage:GiveKeys", plate)
    elseif framezero.IsStarted("mVehicle") then
        TriggerServerEvent("mVehicle:GiveKey", plate)
    elseif framezero.IsStarted("vehicles_keys") then
        TriggerServerEvent("vehicles_keys:selfGiveVehicleKeys", plate)
    elseif framezero.IsStarted("mk_vehiclekeys") and veh and DoesEntityExist(veh) then
        pcall(function() exports["mk_vehiclekeys"]:AddKey(veh) end)
    elseif framezero.IsStarted("mono_carkeys") then
        TriggerServerEvent("mono_carkeys:CreateKey", plate)
    end
    return true
end

function framezero.VehicleKeys.Remove(plate)
    plate = cleanPlate(plate)
    if not plate or plate == "" then return false end
    localKeys[plate:upper()] = nil

    if framezero.IsStarted("qb-vehiclekeys") then
        TriggerEvent("qb-vehiclekeys:client:RemoveKeys", plate)
    elseif framezero.IsStarted("mono_carkeys") then
        TriggerServerEvent("mono_carkeys:RemoveKey", plate)
    end
    return true
end

function framezero.VehicleKeys.Has(plate)
    plate = cleanPlate(plate)
    if not plate or plate == "" then return false end

    if framezero.IsStarted("qb-vehiclekeys") and exports["qb-vehiclekeys"].HasKeys then
        local ok, has = pcall(function() return exports["qb-vehiclekeys"]:HasKeys(plate) end)
        if ok and has ~= nil then return has == true end
    end

    if framezero.IsStarted("qbx_vehiclekeys") and exports.qbx_vehiclekeys.HasKeys then
        local ok, has = pcall(function() return exports.qbx_vehiclekeys:HasKeys(plate) end)
        if ok and has ~= nil then return has == true end
    end

    if framezero.IsStarted("Renewed-Vehiclekeys") and exports["Renewed-Vehiclekeys"].hasKey then
        local ok, has = pcall(function() return exports["Renewed-Vehiclekeys"]:hasKey(plate) end)
        if ok and has ~= nil then return has == true end
    end

    return localKeys[plate:upper()] == true
end

function framezero.VehicleKeys.Lock(veh, locked)
    if not veh or not DoesEntityExist(veh) then return false end
    local state = locked and 2 or 1
    if framezero.IsStarted("qbx_vehiclekeys") then
        TriggerServerEvent("qb-vehiclekeys:server:setVehLockState", NetworkGetNetworkIdFromEntity(veh), state)
    elseif framezero.IsStarted("Renewed-Vehiclekeys") then
        Entity(veh).state:set("vehicleLock", { lock = state, sound = true }, true)
    elseif framezero.IsStarted("nation-garages") then
        TriggerServerEvent("nation:syncLock", NetworkGetNetworkIdFromEntity(veh), locked == true)
    else
        SetVehicleDoorsLocked(veh, state)
    end
    return true
end

RegisterNetEvent("framezero_bridge:client:giveVehicleKeys", function(plate)
    framezero.VehicleKeys.Give(plate)
end)

RegisterNetEvent("framezero_bridge:client:removeVehicleKeys", function(plate)
    framezero.VehicleKeys.Remove(plate)
end)
