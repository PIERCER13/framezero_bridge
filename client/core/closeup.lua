--[[
    FRAMEZERO BRIDGE - CÂMERA DE CLOSE-UP / CLOSE-UP CAMERA

    [PT] Câmera de close-up em ped, veículo ou prop.
    [EN] Close-up camera focus on a ped, vehicle or prop.
]]

framezero = framezero or {}
framezero.Closeup = framezero.Closeup or {}

local activeCam = nil

function framezero.Closeup.Start(entity, opts)
    if not entity or entity == 0 or not DoesEntityExist(entity) then return false end
    framezero.Closeup.Stop()
    opts = type(opts) == "table" and opts or {}

    local offset = opts.offset or vector3(0.0, 2.2, 0.45)
    local targetCoords = GetEntityCoords(entity) + (opts.lookOffset or vector3(0.0, 0.0, 0.25))
    local camCoords = GetOffsetFromEntityInWorldCoords(entity, offset.x, offset.y, offset.z)

    activeCam = CreateCam("DEFAULT_SCRIPTED_CAMERA", true)
    if framezero.Anticheat and framezero.Anticheat.Camera then framezero.Anticheat.Camera(activeCam) end
    SetCamCoord(activeCam, camCoords.x, camCoords.y, camCoords.z)
    PointCamAtCoord(activeCam, targetCoords.x, targetCoords.y, targetCoords.z)
    SetCamFov(activeCam, (tonumber(opts.fov) or 45.0) + 0.0)
    SetCamActive(activeCam, true)
    RenderScriptCams(true, opts.ease ~= false, tonumber(opts.easeTime) or 600, true, false)
    return true
end

function framezero.Closeup.Stop(easeTime)
    if not activeCam then return false end
    local cam = activeCam
    activeCam = nil
    RenderScriptCams(false, true, tonumber(easeTime) or 500, true, false)
    if framezero.Anticheat and framezero.Anticheat.CameraDestroyed then framezero.Anticheat.CameraDestroyed(cam) end
    DestroyCam(cam, false)
    return true
end

AddEventHandler("onResourceStop", function(res)
    if res == framezero.Resource then framezero.Closeup.Stop(0) end
end)
