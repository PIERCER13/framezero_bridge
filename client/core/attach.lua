--[[
    FRAMEZERO BRIDGE - ANEXAR PROPS (CLIENTE) / ATTACH PROPS (CLIENT)

    [PT] Anexa props a ossos do ped com limpeza automática ao parar o resource.
    [EN] Attaches props to ped bones with automatic cleanup when the resource stops.
]]

framezero = framezero or {}
framezero.Attach = framezero.Attach or {}

local attached = {}
local nextId = 0

function framezero.Attach.Prop(ped, model, bone, pos, rot, opts)
    ped = ped or PlayerPedId()
    if not ped or ped == 0 or not DoesEntityExist(ped) then return nil end
    local hash = type(model) == "number" and model or joaat(model)
    if not framezero.LoadModel(hash, 5000) then return nil end

    opts = type(opts) == "table" and opts or {}
    pos = pos or vector3(0.0, 0.0, 0.0)
    rot = rot or vector3(0.0, 0.0, 0.0)

    local coords = GetEntityCoords(ped)
    local obj = CreateObject(hash, coords.x, coords.y, coords.z, opts.networked == true, false, false)
    local boneIdx = GetPedBoneIndex(ped, tonumber(bone) or 60309)
    AttachEntityToEntity(obj, ped, boneIdx, pos.x, pos.y, pos.z, rot.x, rot.y, rot.z, true, true, false, true, 1, true)
    SetModelAsNoLongerNeeded(hash)

    nextId = nextId + 1
    attached[nextId] = obj
    return nextId, obj
end

function framezero.Attach.Detach(id)
    local obj = id and attached[id]
    if not obj then return false end
    attached[id] = nil
    if DoesEntityExist(obj) then
        DetachEntity(obj, true, true)
        DeleteEntity(obj)
    end
    return true
end

function framezero.Attach.ClearAll()
    for id, obj in pairs(attached) do
        attached[id] = nil
        if DoesEntityExist(obj) then
            DetachEntity(obj, true, true)
            DeleteEntity(obj)
        end
    end
end

AddEventHandler("onResourceStop", function(res)
    if res == framezero.Resource then framezero.Attach.ClearAll() end
end)
