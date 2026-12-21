--[[
    FRAMEZERO BRIDGE - MÉDICO (CLIENTE) / MEDICAL (CLIENT)

    [PT] Módulo médico com eventos otimizados de morte, revive e veículo.
    [EN] Medical module with optimized death, revive and vehicle events.
]]

framezero = framezero or {}
framezero.Medical = framezero.Medical or {}

RegisterNetEvent("framezero_bridge:client:heal", function(amount)
    local ped = PlayerPedId()
    if ped == 0 then return end
    if framezero.Anticheat and framezero.Anticheat.Heal then framezero.Anticheat.Heal() end
    SetEntityHealth(ped, math.min(GetEntityMaxHealth(ped), math.floor(tonumber(amount) or 200)))
end)

local wasDead = false
local lastVeh = 0
local lastSeat = -2

CreateThread(function()
    while true do
        local ped = PlayerPedId()
        if ped ~= 0 then
            local dead = IsEntityDead(ped) or IsPedFatallyInjured(ped)
            if dead and not wasDead then
                wasDead = true
                local pos = GetEntityCoords(ped)
                TriggerEvent("framezero_bridge:client:playerDied", pos)
            elseif not dead and wasDead then
                wasDead = false
                TriggerEvent("framezero_bridge:client:playerRevived")
                TriggerServerEvent("framezero_bridge:server:playerRevived")
            end

            -- Transição de veículo (inclusive warp direto A -> B) / Vehicle transition (handles direct warp A -> B)
            local veh = GetVehiclePedIsIn(ped, false)
            if veh ~= lastVeh then
                if lastVeh ~= 0 then
                    TriggerEvent("framezero_bridge:client:leftVehicle", lastVeh, lastSeat)
                end
                if veh ~= 0 then
                    local seat = -1
                    for i = -1, GetVehicleMaxNumberOfPassengers(veh) - 1 do
                        if GetPedInVehicleSeat(veh, i) == ped then seat = i break end
                    end
                    lastSeat = seat
                    TriggerEvent("framezero_bridge:client:enteredVehicle", veh, seat)
                else
                    lastSeat = -2
                end
                lastVeh = veh
            end
        end
        Wait(350)
    end
end)
