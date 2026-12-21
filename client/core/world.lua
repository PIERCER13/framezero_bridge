--[[
    FRAMEZERO BRIDGE - FERRAMENTAS DE MUNDO / WORLD TOOLS

    [PT] Ferramentas de mundo e dev: Blips, Raycast, Prop Placer e DUI Surface.
    [EN] World and dev tools: Blips, Raycast, Prop Placer and DUI Surface.
]]

framezero = framezero or {}
framezero.World = framezero.World or {}

local createdBlips = {}

local function applyBlipOptions(blip, opts)
    opts = type(opts) == "table" and opts or {}
    if opts.sprite then SetBlipSprite(blip, opts.sprite) end
    if opts.color then SetBlipColour(blip, opts.color) end
    if opts.scale then SetBlipScale(blip, opts.scale + 0.0) end
    if opts.alpha then SetBlipAlpha(blip, math.floor(opts.alpha)) end
    if opts.display then SetBlipDisplay(blip, opts.display) end
    if opts.shortRange ~= nil then SetBlipAsShortRange(blip, opts.shortRange == true) end
    if opts.flashes ~= nil then SetBlipFlashes(blip, opts.flashes == true) end
    if opts.route ~= nil then SetBlipRoute(blip, opts.route == true) end
    if opts.routeColor then SetBlipRouteColour(blip, opts.routeColor) end
    if opts.category then SetBlipCategory(blip, opts.category) end
    if opts.label then
        BeginTextCommandSetBlipName("STRING")
        AddTextComponentString(tostring(opts.label))
        EndTextCommandSetBlipName(blip)
    end
    createdBlips[blip] = true
    return blip
end

function framezero.World.AddBlipForCoords(coords, opts)
    local blip = AddBlipForCoord(coords.x + 0.0, coords.y + 0.0, (coords.z or 0.0) + 0.0)
    return applyBlipOptions(blip, opts)
end

function framezero.World.AddBlipForEntity(entity, opts)
    if not entity or not DoesEntityExist(entity) then return nil end
    local blip = AddBlipForEntity(entity)
    return applyBlipOptions(blip, opts)
end

function framezero.World.AddBlipForRadius(coords, radius, opts)
    local blip = AddBlipForRadius(coords.x + 0.0, coords.y + 0.0, (coords.z or 0.0) + 0.0, (tonumber(radius) or 50.0) + 0.0)
    return applyBlipOptions(blip, opts)
end

function framezero.World.AddBlipForArea(coords, width, height, opts)
    local blip = AddBlipForArea(coords.x + 0.0, coords.y + 0.0, (coords.z or 0.0) + 0.0, (tonumber(width) or 50.0) + 0.0, (tonumber(height) or 50.0) + 0.0)
    return applyBlipOptions(blip, opts)
end

function framezero.World.RemoveBlip(blip)
    if blip and DoesBlipExist(blip) then
        RemoveBlip(blip)
    end
    if blip then createdBlips[blip] = nil end
end

-- Raycast da câmera do jogador / Player camera raycast
function framezero.World.Raycast(distance, flags, ignoreEntity)
    distance = tonumber(distance) or 10.0
    flags = tonumber(flags) or -1
    local camRot = GetGameplayCamRot(2)
    local camCoord = GetGameplayCamCoord()
    local rx, rz = math.rad(camRot.x), math.rad(camRot.z)
    local dir = vector3(-math.sin(rz) * math.abs(math.cos(rx)), math.cos(rz) * math.abs(math.cos(rx)), math.sin(rx))
    local dest = camCoord + (dir * distance)
    local handle = StartShapeTestRay(camCoord.x, camCoord.y, camCoord.z, dest.x, dest.y, dest.z, flags, ignoreEntity or PlayerPedId(), 0)
    local _, hit, endCoords, surfaceNormal, entityHit = GetShapeTestResult(handle)
    return hit == 1, endCoords, entityHit, surfaceNormal
end

-- Posicionador simples de prop / Simple prop placer (E/Enter confirm, Backspace/ESC cancel, Scroll rotate)
function framezero.World.PlaceObject(model, opts)
    opts = type(opts) == "table" and opts or {}
    local hash = type(model) == "number" and model or joaat(model)
    if not framezero.LoadModel(hash, 5000) then return nil end

    local ped = PlayerPedId()
    local pos = GetEntityCoords(ped)
    local obj = CreateObject(hash, pos.x, pos.y, pos.z, false, false, false)
    SetEntityAlpha(obj, 180, false)
    SetEntityCollision(obj, false, false)
    local heading = GetEntityHeading(ped)
    local confirmed, cancelled = false, false

    if framezero.UIExtra and framezero.UIExtra.ShowTextUI then
        framezero.UIExtra.ShowTextUI(opts.prompt or "[E] Confirmar | [Scroll] Rotacionar | [Backspace] Cancelar")
    end

    while not confirmed and not cancelled do
        local hit, coords = framezero.World.Raycast(opts.distance or 15.0, 1, obj)
        if hit and coords then
            SetEntityCoordsNoOffset(obj, coords.x, coords.y, coords.z, false, false, false)
            if opts.snapToGround ~= false then PlaceObjectOnGroundProperly(obj) end
        end
        SetEntityHeading(obj, heading)
        if IsControlPressed(0, 15) or IsControlPressed(0, 241) then heading = heading + 2.5 end
        if IsControlPressed(0, 14) or IsControlPressed(0, 242) then heading = heading - 2.5 end
        if IsControlJustPressed(0, 38) or IsControlJustPressed(0, 191) then confirmed = true end
        if IsControlJustPressed(0, 177) or IsControlJustPressed(0, 194) then cancelled = true end
        Wait(0)
    end

    if framezero.UIExtra and framezero.UIExtra.HideTextUI then
        framezero.UIExtra.HideTextUI()
    end

    local result = nil
    if confirmed then
        local finalCoords = GetEntityCoords(obj)
        result = { coords = finalCoords, heading = GetEntityHeading(obj), rotation = GetEntityRotation(obj, 2) }
    end
    DeleteEntity(obj)
    SetModelAsNoLongerNeeded(hash)
    return result
end

-- DUI surface helper
function framezero.World.CreateDuiSurface(url, width, height, txdName, txnName)
    width = tonumber(width) or 1024
    height = tonumber(height) or 1024
    txdName = txdName or ("fz_txd_" .. tostring(math.random(10000, 99999)))
    txnName = txnName or "main"
    local duiObj = CreateDui(url, width, height)
    local handle = GetDuiHandle(duiObj)
    local txd = CreateRuntimeTxd(txdName)
    CreateRuntimeTextureFromDuiHandle(txd, txnName, handle)
    return {
        dui = duiObj,
        txd = txdName,
        txn = txnName,
        destroy = function()
            if duiObj then DestroyDui(duiObj) end
        end,
    }
end

AddEventHandler("onResourceStop", function(res)
    if res ~= framezero.Resource then return end
    for blip in pairs(createdBlips) do
        if DoesBlipExist(blip) then RemoveBlip(blip) end
    end
    createdBlips = {}
end)
