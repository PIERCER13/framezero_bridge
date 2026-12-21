--[[
    FRAMEZERO BRIDGE - FERRAMENTAS DE DEV / DEV TOOLS

    [PT] Gizmo (editar posição e rotação de uma entidade), ZoneCreator (desenhar zonas poligonais no
         mundo e copiar as coordenadas) e Shells (interiores em prop, com limpeza automática). O comando
         /fzzone só existe com Config.Debug = true.
    [EN] Gizmo (edit an entity's position and rotation), ZoneCreator (draw polygon zones in the world and
         copy the coordinates) and Shells (prop interiors, with automatic cleanup). The /fzzone command
         only exists when Config.Debug = true.
]]

framezero = framezero or {}
framezero.Gizmo = framezero.Gizmo or {}
framezero.ZoneCreator = framezero.ZoneCreator or {}
framezero.Shells = framezero.Shells or {}

local function round(n, places)
    local m = 10 ^ (places or 2)
    return math.floor(n * m + 0.5) / m
end

-- =====================================================================
-- Gizmo
-- =====================================================================

--- Edita uma entidade / Edits an entity. Retorna { coords, rotation } ou nil se cancelado / Returns { coords, rotation } or nil if cancelled.
--- Usa object_gizmo quando existe; senão, edição por teclado / Uses object_gizmo when present; otherwise keyboard editing:
--- setas movem (X/Y), PageUp/PageDown sobem e descem, Scroll gira, Enter confirma, Backspace cancela.
--- arrows move (X/Y), PageUp/PageDown raise and lower, Scroll rotates, Enter confirms, Backspace cancels.
function framezero.Gizmo.Edit(entity, opts)
    if not entity or entity == 0 or not DoesEntityExist(entity) then return nil end
    opts = type(opts) == "table" and opts or {}

    if framezero.IsStarted("object_gizmo") then
        local ok, res = pcall(function() return exports.object_gizmo:useGizmo(entity) end)
        if ok and type(res) == "table" then
            return { coords = res.position or GetEntityCoords(entity), rotation = res.rotation or GetEntityRotation(entity, 2) }
        end
    end

    local startCoords, startRot = GetEntityCoords(entity), GetEntityRotation(entity, 2)
    local coords, heading = startCoords, GetEntityHeading(entity)
    local step = tonumber(opts.step) or 0.05
    local confirmed, cancelled = false, false

    if framezero.UIExtra and framezero.UIExtra.ShowTextUI then
        framezero.UIExtra.ShowTextUI(opts.prompt or "[Setas] Mover | [PgUp/PgDn] Altura | [Scroll] Girar | [Enter] OK | [Backspace] Cancelar")
    end

    while not confirmed and not cancelled and DoesEntityExist(entity) do
        local fwd = GetEntityForwardVector(entity)
        if IsControlPressed(0, 172) then coords = coords + vector3(fwd.x, fwd.y, 0.0) * step end   -- cima
        if IsControlPressed(0, 173) then coords = coords - vector3(fwd.x, fwd.y, 0.0) * step end   -- baixo
        if IsControlPressed(0, 174) then coords = coords + vector3(-fwd.y, fwd.x, 0.0) * step end  -- esquerda
        if IsControlPressed(0, 175) then coords = coords - vector3(-fwd.y, fwd.x, 0.0) * step end  -- direita
        if IsControlPressed(0, 10) then coords = coords + vector3(0.0, 0.0, step) end              -- PageUp
        if IsControlPressed(0, 11) then coords = coords - vector3(0.0, 0.0, step) end              -- PageDown
        if IsControlPressed(0, 15) or IsControlPressed(0, 241) then heading = heading + 2.0 end
        if IsControlPressed(0, 14) or IsControlPressed(0, 242) then heading = heading - 2.0 end
        SetEntityCoordsNoOffset(entity, coords.x, coords.y, coords.z, false, false, false)
        SetEntityHeading(entity, heading)
        DisableControlAction(0, 172, true); DisableControlAction(0, 173, true)
        if IsControlJustPressed(0, 191) then confirmed = true end
        if IsControlJustPressed(0, 177) or IsControlJustPressed(0, 194) then cancelled = true end
        Wait(0)
    end

    if framezero.UIExtra and framezero.UIExtra.HideTextUI then framezero.UIExtra.HideTextUI() end

    if confirmed then
        return { coords = GetEntityCoords(entity), rotation = GetEntityRotation(entity, 2) }
    end
    if DoesEntityExist(entity) then
        SetEntityCoordsNoOffset(entity, startCoords.x, startCoords.y, startCoords.z, false, false, false)
        SetEntityRotation(entity, startRot.x, startRot.y, startRot.z, 2, true)
    end
    return nil
end

-- =====================================================================
-- ZoneCreator
-- =====================================================================

--- Desenha uma zona ponto a ponto / Draws a zone point by point.
--- E adiciona ponto (onde a câmera mira, ou no jogador) | Backspace desfaz | Enter termina | X cancela
--- E adds a point (where the camera aims, or at the player) | Backspace undoes | Enter finishes | X cancels
--- Retorna { points = { vec3 }, minZ, maxZ, text } ou nil / Returns { points = { vec3 }, minZ, maxZ, text } or nil.
function framezero.ZoneCreator.Start(opts)
    opts = type(opts) == "table" and opts or {}
    local height = tonumber(opts.height) or 4.0
    local points = {}
    local finished, cancelled = false, false

    if framezero.UIExtra and framezero.UIExtra.ShowTextUI then
        framezero.UIExtra.ShowTextUI("[E] Ponto | [Backspace] Desfazer | [Enter] Finalizar | [X] Cancelar")
    end

    while not finished and not cancelled do
        local hit, aim = false, nil
        if framezero.World and framezero.World.Raycast then
            hit, aim = framezero.World.Raycast(25.0, 1)
        end
        local cursor = (hit and aim) or GetEntityCoords(PlayerPedId())
        DrawMarker(28, cursor.x, cursor.y, cursor.z, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.15, 0.15, 0.15, 255, 255, 255, 160, false, false, 2, false, nil, nil, false)

        for i, p in ipairs(points) do
            DrawMarker(28, p.x, p.y, p.z, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.2, 0.2, 0.2, 0, 200, 255, 200, false, false, 2, false, nil, nil, false)
            local nxt = points[i + 1] or (#points > 2 and points[1]) or nil
            if nxt then
                DrawLine(p.x, p.y, p.z, nxt.x, nxt.y, nxt.z, 0, 200, 255, 255)
                DrawLine(p.x, p.y, p.z + height, nxt.x, nxt.y, nxt.z + height, 0, 200, 255, 120)
            end
            DrawLine(p.x, p.y, p.z, p.x, p.y, p.z + height, 0, 200, 255, 120)
        end

        if IsControlJustPressed(0, 38) then points[#points + 1] = vector3(round(cursor.x), round(cursor.y), round(cursor.z)) end
        if IsControlJustPressed(0, 177) or IsControlJustPressed(0, 194) then points[#points] = nil end
        if IsControlJustPressed(0, 191) and #points >= 3 then finished = true end
        if IsControlJustPressed(0, 73) then cancelled = true end
        Wait(0)
    end

    if framezero.UIExtra and framezero.UIExtra.HideTextUI then framezero.UIExtra.HideTextUI() end
    if cancelled then return nil end

    local minZ, maxZ = points[1].z, points[1].z
    local parts = {}
    for _, p in ipairs(points) do
        minZ, maxZ = math.min(minZ, p.z), math.max(maxZ, p.z)
        parts[#parts + 1] = ("vec3(%.2f, %.2f, %.2f)"):format(p.x, p.y, p.z)
    end
    local text = ("points = { %s },\nminZ = %.2f,\nmaxZ = %.2f,"):format(table.concat(parts, ", "), minZ, maxZ + height)
    if framezero.Helpers and framezero.Helpers.CopyToClipboard then framezero.Helpers.CopyToClipboard(text) end
    return { points = points, minZ = minZ, maxZ = maxZ + height, text = text }
end

if Config.Debug == true then
    RegisterCommand("fzzone", function()
        local zone = framezero.ZoneCreator.Start()
        if zone then
            framezero.Log("info", "Zone copied to clipboard / Zona copiada para a área de transferência:\n%s", zone.text)
        end
    end, false)
end

-- =====================================================================
-- Shells
-- =====================================================================

local shells = {}

--- Cria um interior em prop / Spawns a prop interior.
--- Retorna handle, entidade / Returns handle, entity. O prop é removido ao parar o resource.
function framezero.Shells.Spawn(model, coords, heading)
    if not model or not coords then return nil end
    local hash = type(model) == "number" and model or joaat(model)
    if not framezero.LoadModel(hash, 8000) then return nil end

    local shell = CreateObjectNoOffset(hash, coords.x, coords.y, coords.z, false, false, false)
    if not shell or shell == 0 then
        SetModelAsNoLongerNeeded(hash)
        return nil
    end
    SetEntityHeading(shell, (tonumber(heading) or 0.0) + 0.0)
    FreezeEntityPosition(shell, true)
    SetModelAsNoLongerNeeded(hash)
    if framezero.Cleanup then framezero.Cleanup.TrackEntity(shell) end

    shells[#shells + 1] = shell
    return #shells, shell
end

--- Teleporta o jogador para dentro (offset relativo ao shell) / Teleports the player inside (offset relative to the shell).
function framezero.Shells.Enter(shell, offset)
    if not shell or not DoesEntityExist(shell) then return false end
    offset = offset or vector3(0.0, 0.0, 1.0)
    local target = GetOffsetFromEntityInWorldCoords(shell, offset.x, offset.y, offset.z)
    local ped = PlayerPedId()
    DoScreenFadeOut(300)
    while not IsScreenFadedOut() do Wait(10) end
    if framezero.Anticheat and framezero.Anticheat.Teleport then framezero.Anticheat.Teleport() end
    SetEntityCoords(ped, target.x, target.y, target.z, false, false, false, false)
    DoScreenFadeIn(300)
    return true
end

function framezero.Shells.Remove(shell)
    if not shell or not DoesEntityExist(shell) then return false end
    DeleteEntity(shell)
    return true
end

AddEventHandler("onResourceStop", function(res)
    if res ~= framezero.Resource then return end
    for _, shell in ipairs(shells) do
        if DoesEntityExist(shell) then DeleteEntity(shell) end
    end
end)
