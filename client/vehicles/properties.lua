--[[
    FRAMEZERO BRIDGE - PROPRIEDADES DE VEÍCULO / VEHICLE PROPERTIES

    [PT] Propriedades e deformação de veículos: mods, cores, extras, danos, portas, vidros e pneus.
    [EN] Vehicle properties and deformation: mods, colors, extras, damage, doors, windows and tires.
]]
-- Propriedades e Deformação de Veículos / Vehicle Properties & Deformation (mods, cores/colors, extras, danos/damage, portas/doors, vidros/windows, pneus/tyres).

framezero = framezero or {}
framezero.VehicleProps = framezero.VehicleProps or {}

local function round(v, dec)
    local mult = 10 ^ (dec or 2)
    return math.floor((tonumber(v) or 0) * mult + 0.5) / mult
end

function framezero.VehicleProps.Get(veh)
    if not veh or veh == 0 or not DoesEntityExist(veh) then return nil end

    if framezero.IsStarted("ox_lib") and exports.ox_lib and exports.ox_lib.getVehicleProperties then
        local ok, props = pcall(function() return exports.ox_lib:getVehicleProperties(veh) end)
        if ok and type(props) == "table" then return props end
    end

    local color1, color2 = GetVehicleColours(veh)
    local pearlescent, wheelColor = GetVehicleExtraColours(veh)
    local neonEnabled = {}
    for i = 0, 3 do neonEnabled[i + 1] = IsVehicleNeonLightEnabled(veh, i) == true or IsVehicleNeonLightEnabled(veh, i) == 1 end

    local extras = {}
    for id = 0, 20 do
        if DoesExtraExist(veh, id) then extras[tostring(id)] = IsVehicleExtraTurnedOn(veh, id) == 1 end
    end

    local doorsBroken, windowsBroken, tyresBurst = {}, {}, {}
    for i = 0, 5 do doorsBroken[i + 1] = IsVehicleDoorDamaged(veh, i) == 1 end
    for i = 0, 7 do windowsBroken[i + 1] = IsVehicleWindowIntact(veh, i) ~= 1 end
    for i = 0, 7 do tyresBurst[i + 1] = IsVehicleTyreBurst(veh, i, false) == 1 end

    local mods = {}
    for i = 0, 49 do
        if i >= 17 and i <= 22 then
            mods[i] = IsToggleModOn(veh, i) == true or IsToggleModOn(veh, i) == 1
        else
            mods[i] = GetVehicleMod(veh, i)
        end
    end

    return {
        model = GetEntityModel(veh),
        plate = framezero.Trim(GetVehicleNumberPlateText(veh)),
        plateIndex = GetVehicleNumberPlateTextIndex(veh),
        bodyHealth = round(GetVehicleBodyHealth(veh), 1),
        engineHealth = round(GetVehicleEngineHealth(veh), 1),
        tankHealth = round(GetVehiclePetrolTankHealth(veh), 1),
        fuelLevel = round(framezero.Fuel and framezero.Fuel.Get(veh) or GetVehicleFuelLevel(veh), 1),
        dirtLevel = round(GetVehicleDirtLevel(veh), 1),
        color1 = color1,
        color2 = color2,
        pearlescentColor = pearlescent,
        wheelColor = wheelColor,
        interiorColor = GetVehicleInteriorColor(veh),
        dashboardColor = GetVehicleDashboardColor(veh),
        wheels = GetVehicleWheelType(veh),
        windowTint = GetVehicleWindowTint(veh),
        neonEnabled = neonEnabled,
        neonColor = { GetVehicleNeonLightsColour(veh) },
        tyreSmokeColor = { GetVehicleTyreSmokeColor(veh) },
        extras = extras,
        doorsBroken = doorsBroken,
        windowsBroken = windowsBroken,
        tyresBurst = tyresBurst,
        mods = mods,
        livery = GetVehicleLivery(veh),
    }
end

function framezero.VehicleProps.Set(veh, props)
    if not veh or veh == 0 or not DoesEntityExist(veh) or type(props) ~= "table" then return false end

    if framezero.IsStarted("ox_lib") and exports.ox_lib and exports.ox_lib.setVehicleProperties then
        local ok = pcall(function() exports.ox_lib:setVehicleProperties(veh, props) end)
        if ok then return true end
    end

    SetVehicleModKit(veh, 0)
    if props.plate then SetVehicleNumberPlateText(veh, props.plate) end
    if props.plateIndex then SetVehicleNumberPlateTextIndex(veh, props.plateIndex) end
    if props.bodyHealth then SetVehicleBodyHealth(veh, props.bodyHealth + 0.0) end
    if props.engineHealth then SetVehicleEngineHealth(veh, props.engineHealth + 0.0) end
    if props.tankHealth then SetVehiclePetrolTankHealth(veh, props.tankHealth + 0.0) end
    if props.fuelLevel then
        if framezero.Fuel then framezero.Fuel.Set(veh, props.fuelLevel) else SetVehicleFuelLevel(veh, props.fuelLevel + 0.0) end
    end
    if props.dirtLevel then SetVehicleDirtLevel(veh, props.dirtLevel + 0.0) end
    if props.color1 and props.color2 then SetVehicleColours(veh, props.color1, props.color2) end
    if props.pearlescentColor and props.wheelColor then SetVehicleExtraColours(veh, props.pearlescentColor, props.wheelColor) end
    if props.interiorColor then SetVehicleInteriorColor(veh, props.interiorColor) end
    if props.dashboardColor then SetVehicleDashboardColor(veh, props.dashboardColor) end
    if props.wheels then SetVehicleWheelType(veh, props.wheels) end
    if props.windowTint then SetVehicleWindowTint(veh, props.windowTint) end
    if props.livery and props.livery ~= -1 then SetVehicleLivery(veh, props.livery) end
    if type(props.neonEnabled) == "table" then
        for i = 0, 3 do SetVehicleNeonLightEnabled(veh, i, props.neonEnabled[i + 1] == true) end
    end
    if type(props.neonColor) == "table" and #props.neonColor >= 3 then
        SetVehicleNeonLightsColour(veh, props.neonColor[1], props.neonColor[2], props.neonColor[3])
    end
    if type(props.tyreSmokeColor) == "table" and #props.tyreSmokeColor >= 3 then
        SetVehicleTyreSmokeColor(veh, props.tyreSmokeColor[1], props.tyreSmokeColor[2], props.tyreSmokeColor[3])
    end
    if type(props.extras) == "table" then
        for id, on in pairs(props.extras) do
            local idx = tonumber(id)
            if idx and DoesExtraExist(veh, idx) then SetVehicleExtra(veh, idx, on and 0 or 1) end
        end
    end
    if type(props.mods) == "table" then
        for k, v in pairs(props.mods) do
            local i = tonumber(k)
            if i then
                if i >= 17 and i <= 22 then
                    ToggleVehicleMod(veh, i, v == true)
                elseif type(v) == "number" then
                    SetVehicleMod(veh, i, v, false)
                end
            end
        end
    end
    if type(props.doorsBroken) == "table" then
        for i = 0, 5 do if props.doorsBroken[i + 1] then SetVehicleDoorBroken(veh, i, true) end end
    end
    if type(props.windowsBroken) == "table" then
        for i = 0, 7 do if props.windowsBroken[i + 1] then SmashVehicleWindow(veh, i) end end
    end
    if type(props.tyresBurst) == "table" then
        for i = 0, 7 do if props.tyresBurst[i + 1] then SetVehicleTyreBurst(veh, i, true, 1000.0) end end
    end
    return true
end

-- Deformação da lataria (amostragem da malha) / Body deformation (mesh point sampling)
function framezero.VehicleProps.SaveDeformation(veh)
    if not veh or veh == 0 or not DoesEntityExist(veh) then return {} end
    local minDim, maxDim = GetModelDimensions(GetEntityModel(veh))
    local offsets = {
        vector3(minDim.x, maxDim.y, 0.0), vector3(0.0, maxDim.y, 0.0), vector3(maxDim.x, maxDim.y, 0.0),
        vector3(minDim.x, 0.0, 0.0),      vector3(maxDim.x, 0.0, 0.0),
        vector3(minDim.x, minDim.y, 0.0), vector3(0.0, minDim.y, 0.0), vector3(maxDim.x, minDim.y, 0.0),
    }
    local data = {}
    for i, off in ipairs(offsets) do
        local def = GetVehicleDeformationAtPos(veh, off.x, off.y, off.z)
        if #(def) > 0.01 then
            data[#data + 1] = {
                ox = round(off.x, 2), oy = round(off.y, 2), oz = round(off.z, 2),
                mag = round(#(def), 3),
            }
        end
    end
    return data
end

function framezero.VehicleProps.ApplyDeformation(veh, deformation)
    if not veh or veh == 0 or not DoesEntityExist(veh) or type(deformation) ~= "table" then return false end
    for _, d in ipairs(deformation) do
        local mag = tonumber(d.mag) or 0.0
        if mag > 0.01 then
            SetVehicleDamage(veh, d.ox or 0.0, d.oy or 0.0, d.oz or 0.0, math.min(2000.0, mag * 1000.0), 100.0, true)
        end
    end
    return true
end
