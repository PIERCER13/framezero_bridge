--[[
    FRAMEZERO BRIDGE - COMBUSTÍVEL / FUEL

    [PT] Combustível unificado. Suporta ox_fuel, cdn-fuel, ps-fuel, LegacyFuel, lc_fuel, Renewed-Fuel,
         ti_fuel, nd_fuel, lj-fuel, rcore_fuel e okokGasStation, com fallback nativo.
    [EN] Unified fuel. Supports ox_fuel, cdn-fuel, ps-fuel, LegacyFuel, lc_fuel, Renewed-Fuel, ti_fuel,
         nd_fuel, lj-fuel, rcore_fuel and okokGasStation, with a native fallback.
]]

framezero = framezero or {}
framezero.Fuel = framezero.Fuel or {}

local ADAPTERS = {
    {
        name = "ox_fuel",
        get = function(veh) return Entity(veh).state.fuel or GetVehicleFuelLevel(veh) end,
        set = function(veh, amt) Entity(veh).state:set("fuel", amt, true); SetVehicleFuelLevel(veh, amt) end,
    },
    {
        name = "cdn-fuel",
        get = function(veh) return exports["cdn-fuel"]:GetFuel(veh) end,
        set = function(veh, amt) exports["cdn-fuel"]:SetFuel(veh, amt) end,
    },
    {
        name = "ps-fuel",
        get = function(veh) return exports["ps-fuel"]:GetFuel(veh) end,
        set = function(veh, amt) exports["ps-fuel"]:SetFuel(veh, amt) end,
    },
    {
        name = "LegacyFuel",
        get = function(veh) return exports["LegacyFuel"]:GetFuel(veh) end,
        set = function(veh, amt) exports["LegacyFuel"]:SetFuel(veh, amt) end,
    },
    -- qs-fuelstations e frkn-fuelstationv4: exports GetFuel(veiculo) e SetFuel(veiculo, nivel), conforme as docs
    -- qs-fuelstations and frkn-fuelstationv4: GetFuel(vehicle) and SetFuel(vehicle, level) exports, as in the docs
    {
        name = "qs-fuelstations",
        get = function(veh) return exports["qs-fuelstations"]:GetFuel(veh) end,
        set = function(veh, amt) exports["qs-fuelstations"]:SetFuel(veh, amt) end,
    },
    {
        name = "frkn-fuelstationv4",
        get = function(veh) return exports["frkn-fuelstationv4"]:GetFuel(veh) end,
        set = function(veh, amt) exports["frkn-fuelstationv4"]:SetFuel(veh, amt) end,
    },
    {
        name = "lc_fuel",
        get = function(veh) return exports["lc_fuel"]:GetFuel(veh) end,
        set = function(veh, amt) exports["lc_fuel"]:SetFuel(veh, amt) end,
    },
    {
        name = "Renewed-Fuel",
        get = function(veh) return exports["Renewed-Fuel"]:GetFuel(veh) end,
        set = function(veh, amt) exports["Renewed-Fuel"]:SetFuel(veh, amt) end,
    },
    {
        name = "ti_fuel",
        get = function(veh) return exports["ti_fuel"]:getFuel(veh) end,
        set = function(veh, amt) exports["ti_fuel"]:setFuel(veh, amt) end,
    },
    {
        name = "nd_fuel",
        get = function(veh) return exports["ND_Fuel"]:GetFuel(veh) end,
        set = function(veh, amt) exports["ND_Fuel"]:SetFuel(veh, amt) end,
        resource = "ND_Fuel",
    },
    {
        name = "lj-fuel",
        get = function(veh) return exports["lj-fuel"]:GetFuel(veh) end,
        set = function(veh, amt) exports["lj-fuel"]:SetFuel(veh, amt) end,
    },
    {
        name = "rcore_fuel",
        get = function(veh) return exports["rcore_fuel"]:GetVehicleFuelPercentage(veh) end,
        set = function(veh, amt) exports["rcore_fuel"]:SetVehicleFuel(veh, amt) end,
    },
    {
        name = "okokGasStation",
        get = function(veh) return exports["okokGasStation"]:GetFuel(veh) end,
        set = function(veh, amt) exports["okokGasStation"]:SetFuel(veh, amt) end,
    },
}

local function activeAdapter()
    local forced = framezero.GetProviderOverride("client", "fuel") or Config.Fuel or "auto"
    if forced == "none" or forced == "native" then return nil, "native" end
    for _, def in ipairs(ADAPTERS) do
        local res = def.resource or def.name
        if not framezero.IsProviderDisabled("client", "fuel", def.name) then
            if (forced == "auto" or forced == def.name) and framezero.IsStarted(res) then
                return def, def.name
            end
        end
    end
    return nil, "native"
end

function framezero.Fuel.GetName()
    local _, name = activeAdapter()
    return name
end

function framezero.Fuel.Get(veh)
    if not veh or veh == 0 or not DoesEntityExist(veh) then return 0.0 end
    local adapter = activeAdapter()
    if adapter then
        local ok, val = pcall(adapter.get, veh)
        if ok and tonumber(val) then return tonumber(val) end
    end
    local st = Entity(veh).state
    if st and tonumber(st["framezero:fuel"]) then
        return tonumber(st["framezero:fuel"])
    end
    return tonumber(GetVehicleFuelLevel(veh)) or 100.0
end

function framezero.Fuel.Set(veh, amount)
    if not veh or veh == 0 or not DoesEntityExist(veh) then return false end
    local amt = math.min(100.0, math.max(0.0, (tonumber(amount) or 100.0) + 0.0))
    local adapter = activeAdapter()
    if adapter then
        local ok = pcall(adapter.set, veh, amt)
        if ok then return true end
    end
    Entity(veh).state:set("framezero:fuel", amt, true)
    SetVehicleFuelLevel(veh, amt)
    return true
end
