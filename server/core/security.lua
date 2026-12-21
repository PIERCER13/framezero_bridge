--[[
    FRAMEZERO BRIDGE - SEGURANÇA (SERVIDOR) / SECURITY (SERVER)

    [PT] Helpers de segurança: distanceCheck e alerta no console.
    [EN] Security helpers: distanceCheck and console alert.
]]

framezero = framezero or {}
framezero.Security = framezero.Security or {}

function framezero.Security.DistanceCheck(src, targetCoords, maxDistance, origin)
    src = tonumber(src)
    if not src or not GetPlayerName(src) then return false end
    if not targetCoords then return false end

    local ped = GetPlayerPed(src)
    if not ped or ped == 0 or not DoesEntityExist(ped) then return false end

    local pCoords = GetEntityCoords(ped)
    local tx = tonumber(targetCoords.x) or 0.0
    local ty = tonumber(targetCoords.y) or 0.0
    local tz = tonumber(targetCoords.z) or 0.0
    local dist = #(pCoords - vector3(tx, ty, tz))
    local limit = tonumber(maxDistance) or 10.0

    if dist > limit then
        framezero.Security.ConsoleAlert(origin or GetInvokingResource() or "unknown", src, dist, limit)
        return false, dist
    end
    return true, dist
end

function framezero.Security.ConsoleAlert(origin, src, dist, limit)
    framezero.Log("warn", "[SECURITY] %s: jogador %s (%s) falhou distanceCheck (dist=%.2f > max=%.2f)",
        tostring(origin), tostring(src), tostring(GetPlayerName(src) or "?"), tonumber(dist) or 0.0, tonumber(limit) or 0.0)
end
