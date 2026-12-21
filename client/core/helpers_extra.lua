--[[
    FRAMEZERO BRIDGE - HELPERS EXTRAS (CLIENTE) / EXTRA HELPERS (CLIENT)

    [PT] Helpers extras: câmera, entidades, veículos próximos, scaleform, cutscene, headshot, keyhints e
         clipboard.
    [EN] Extra helpers: camera, entities, closest vehicles, scaleform, cutscene, headshot, keyhints and
         clipboard.
]]

framezero = framezero or {}
framezero.Helpers = framezero.Helpers or {}

--- Direção unitária da câmera / Camera forward direction vector.
function framezero.Helpers.GetCamDirection()
    local rot = GetGameplayCamRot(2)
    local rx, rz = math.rad(rot.x), math.rad(rot.z)
    local num = math.abs(math.cos(rx))
    return vector3(-math.sin(rz) * num, math.cos(rz) * num, math.sin(rx))
end

--- Entidade mais próxima / Closest entity of pool ("CVehicle", "CPed", "CObject").
function framezero.Helpers.GetClosestEntity(poolName, coords, maxDistance)
    coords = coords or GetEntityCoords(PlayerPedId())
    maxDistance = tonumber(maxDistance) or 10.0
    local myPed = PlayerPedId()
    local bestEnt, bestDist = nil, maxDistance

    for _, ent in ipairs(GetGamePool(poolName or "CVehicle")) do
        if ent ~= myPed and DoesEntityExist(ent) then
            local dist = #(coords - GetEntityCoords(ent))
            if dist < bestDist then
                bestEnt, bestDist = ent, dist
            end
        end
    end
    return bestEnt, bestEnt and bestDist or nil
end

--- Informações detalhadas dos veículos próximos / Detailed info for nearby vehicles.
function framezero.Helpers.GetClosestVehiclesInfo(coords, radius)
    coords = coords or GetEntityCoords(PlayerPedId())
    radius = tonumber(radius) or 10.0
    local list = {}
    for _, veh in ipairs(GetGamePool("CVehicle")) do
        if DoesEntityExist(veh) then
            local vCoords = GetEntityCoords(veh)
            local dist = #(coords - vCoords)
            if dist <= radius then
                list[#list + 1] = {
                    entity = veh,
                    coords = vCoords,
                    distance = dist,
                    model = GetEntityModel(veh),
                    plate = framezero.Trim(GetVehicleNumberPlateText(veh)),
                    locked = GetVehicleDoorLockStatus(veh) >= 2,
                    engineHealth = GetVehicleEngineHealth(veh),
                    bodyHealth = GetVehicleBodyHealth(veh),
                }
            end
        end
    end
    table.sort(list, function(a, b) return a.distance < b.distance end)
    return list
end

--- Mensagem Scaleform rápida / Quick Scaleform banner message (e.g. MP_BIG_MESSAGE_FREEMODE).
function framezero.Helpers.ShowScaleformMessage(title, subtitle, durationMs)
    durationMs = tonumber(durationMs) or 4000
    CreateThread(function()
        local sf = RequestScaleformMovie("MP_BIG_MESSAGE_FREEMODE")
        local start = GetGameTimer()
        while not HasScaleformMovieLoaded(sf) and (GetGameTimer() - start) < 3000 do
            Wait(0)
        end
        if not HasScaleformMovieLoaded(sf) then return end
        BeginScaleformMovieMethod(sf, "SHOW_SHARD_WASTED_MP_MESSAGE")
        ScaleformMovieMethodAddParamTextureNameString(tostring(title or ""))
        ScaleformMovieMethodAddParamTextureNameString(tostring(subtitle or ""))
        EndScaleformMovieMethod()
        local endTime = GetGameTimer() + durationMs
        while GetGameTimer() < endTime do
            DrawScaleformMovieFullscreen(sf, 255, 255, 255, 255, 0)
            Wait(0)
        end
        SetScaleformMovieAsNoLongerNeeded(sf)
    end)
    return true
end

--- Cutscene helper / Simple cutscene player.
function framezero.Helpers.PlayCutscene(name, durationMs)
    if type(name) ~= "string" or name == "" then return false end
    RequestCutscene(name, 8)
    local start = GetGameTimer()
    while not HasCutsceneLoaded() and (GetGameTimer() - start) < 5000 do Wait(10) end
    if not HasCutsceneLoaded() then return false end
    StartCutscene(0)
    if durationMs and durationMs > 0 then
        SetTimeout(durationMs, function()
            if IsCutsceneActive() then StopCutsceneImmediately() end
        end)
    end
    return true
end

--- Headshot (mugshot) do ped / Ped headshot TXD string (must call UnregisterPedheadshot when done).
function framezero.Helpers.GetPedHeadshot(ped, timeoutMs)
    ped = ped or PlayerPedId()
    timeoutMs = tonumber(timeoutMs) or 3000
    local handle = RegisterPedheadshot(ped)
    local start = GetGameTimer()
    while not IsPedheadshotReady(handle) or not IsPedheadshotValid(handle) do
        if (GetGameTimer() - start) > timeoutMs then
            UnregisterPedheadshot(handle)
            return nil, nil
        end
        Wait(10)
    end
    return GetPedheadshotTxdString(handle), handle
end

--- Dicas de tecla discretas na tela / Discreet on-screen key hints (call inside a loop).
function framezero.Helpers.DrawKeyHints(hints)
    if type(hints) ~= "table" or #hints == 0 then return end
    local y = 0.90
    for i = #hints, 1, -1 do
        local h = hints[i]
        local text = ("[%s] %s"):format(tostring(h.key or "E"), tostring(h.label or ""))
        SetTextFont(4)
        SetTextScale(0.32, 0.32)
        SetTextColour(255, 255, 255, 220)
        SetTextOutline()
        SetTextRightJustify(true)
        SetTextWrap(0.0, 0.985)
        BeginTextCommandDisplayText("STRING")
        AddTextComponentSubstringPlayerName(text)
        EndTextCommandDisplayText(0.985, y)
        y = y - 0.025
    end
end

--- Copiar para área de transferência (usa ox_lib se disponível, ou NUI message) / Copy text to clipboard.
function framezero.Helpers.CopyToClipboard(text)
    if type(text) ~= "string" then text = tostring(text or "") end
    if framezero.IsStarted("ox_lib") and exports.ox_lib.setClipboard then
        return pcall(function() exports.ox_lib:setClipboard(text) end)
    end
    SendNUIMessage({ action = "clipboard:copy", text = text })
    return true
end
