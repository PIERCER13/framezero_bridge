--[[
    FRAMEZERO BRIDGE - DIÁLOGO COM NPC / NPC DIALOGUE

    [PT] Abre um diálogo com escolhas diante de um ped: câmera de close-up no NPC e o menu de contexto
         do provider ativo (ox_lib, qb-menu, lation_ui ou envi-interact). A câmera fecha ao escolher uma
         opção, ao fechar o menu, ao se afastar ou ao passar do tempo limite.
    [EN] Opens a choice dialogue in front of a ped: close-up camera on the NPC and the context menu of the
         active provider (ox_lib, qb-menu, lation_ui or envi-interact). The camera closes when an option
         is picked, when the menu is closed, when the player walks away or when the time limit passes.
]]

framezero = framezero or {}
framezero.Dialogue = framezero.Dialogue or {}

local session = 0   -- identifica o diálogo atual / identifies the current dialogue

local function finish(token)
    if token ~= session then return end
    session = session + 1
    if framezero.Closeup then framezero.Closeup.Stop() end
end

--- Abre o diálogo / Opens the dialogue.
--- data = { name = "Vendedor", text = "Olá!", options = { { label, description?, onSelect? } },
---          closeup = true?, maxDistance = 6.0?, timeout = 60000? }
function framezero.Dialogue.Open(npc, data)
    if type(data) ~= "table" or not framezero.UIExtra then return false end
    local hasNpc = npc and npc ~= 0 and DoesEntityExist(npc)

    session = session + 1
    local token = session
    if hasNpc and data.closeup ~= false and framezero.Closeup then
        framezero.Closeup.Start(npc, { offset = vector3(0.0, 1.6, 0.55), fov = 40.0 })
    end

    local options = {
        { title = data.name or "", description = data.text or "", disabled = true },
    }
    for _, opt in ipairs(data.options or {}) do
        options[#options + 1] = {
            title = opt.label or opt.title or "",
            description = opt.description,
            icon = opt.icon,
            onSelect = function()
                finish(token)
                if opt.onSelect then opt.onSelect() end
            end,
        }
    end

    local opened = framezero.UIExtra.ContextMenu({
        id = "framezero_dialogue",
        title = data.name or "",
        options = options,
        onExit = function() finish(token) end,
    })
    if not opened then
        finish(token)
        return false
    end

    -- Segurança: fecha a câmera se o menu não avisar / Safety: closes the camera if the menu does not report
    CreateThread(function()
        local limit = GetGameTimer() + (tonumber(data.timeout) or 60000)
        local maxDist = tonumber(data.maxDistance) or 6.0
        while token == session and GetGameTimer() < limit do
            Wait(250)
            if hasNpc and #(GetEntityCoords(PlayerPedId()) - GetEntityCoords(npc)) > maxDist then break end
        end
        finish(token)
    end)
    return true
end

function framezero.Dialogue.Close()
    finish(session)
    return true
end
