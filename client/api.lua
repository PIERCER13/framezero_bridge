--[[
    FRAMEZERO BRIDGE - API DO CLIENTE / CLIENT API

    [PT] API pública do cliente. Toda função pode ser trocada em custom/client.lua via framezero.Custom.
    [EN] Public client API. Every function can be overridden in custom/client.lua through
         framezero.Custom.
]]
-- local framezero = exports.framezero_bridge:GetFramezero()
-- if framezero.Progress("Fabricando munição", 5000) then ... end
-- Progress bar example: if framezero.Progress("Crafting ammo", 5000) then ... end
--
-- Toda função pode ser trocada em custom/client.lua:
-- framezero.Custom.Notify = function(kind, message, duration) ... end
-- Any function can be replaced in custom/client.lua:

local API = {}

local function useOxLib(setting)
    return setting == "ox_lib" or (setting == "auto" and framezero.IsStarted("ox_lib"))
end

-- Interface
function API.Notify(kind, message, duration)
    framezero.Client.Notify(kind, message, duration)
end

-- Barra de progresso. Retorna true se completou.
-- opts: { canCancel = bool, disableControls = bool }
-- Progress bar. Returns true if it completed.
function API.Progress(label, duration, opts)
    opts = opts or {}
    if useOxLib(Config.Progress) then
        return exports.ox_lib:progressBar({
            label = label,
            duration = duration,
            canCancel = opts.canCancel == true,
            disable = { move = opts.disableMove == true, combat = opts.disableControls ~= false, car = opts.disableCar == true },
        }) == true
    end
    return framezero.UI.Progress(label, duration, opts)
end

function API.ShowText(text, opts)
    if framezero.UIExtra then return framezero.UIExtra.ShowTextUI(text, opts) end
    if useOxLib(Config.Progress) then return exports.ox_lib:showTextUI(text) end
    framezero.UI.ShowText(text)
end

function API.HideText()
    if framezero.UIExtra then return framezero.UIExtra.HideTextUI() end
    if useOxLib(Config.Progress) then return exports.ox_lib:hideTextUI() end
    framezero.UI.HideText()
end

-- UI complementar: ContextMenu, InputDialog multi-campo, AlertDialog / Complementary UI: ContextMenu, multi-field InputDialog, AlertDialog
API.ShowTextUI = API.ShowText
API.HideTextUI = API.HideText
API.ContextMenu = function(data) return framezero.UIExtra and framezero.UIExtra.ContextMenu(data) or false end
API.InputDialog = function(title, rows, opts) return framezero.UIExtra and framezero.UIExtra.InputDialog(title, rows, opts) or nil end
API.AlertDialog = function(data) return framezero.UIExtra and framezero.UIExtra.AlertDialog(data) or "cancel" end

-- Target
-- options: lista de { label, icon?, distance?, onSelect = function(entity) end, canInteract? = function(entity) end }
-- options: list of { label, icon?, distance?, onSelect = function(entity) end, canInteract? = function(entity) end }

-- Target próprio do servidor: defina framezero.CustomTarget em custom/client.lua
-- com addSphere(id, coords, radius, options), addModel(id, models, options) e remove(id).
-- Server own target: define framezero.CustomTarget in custom/client.lua
-- with addSphere(id, coords, radius, options), addModel(id, models, options) and remove(id).
local targetMode
local function target()
    if targetMode then return targetMode end
    local setting = Config.Target
    if setting == "auto" then
        setting = (framezero.CustomTarget and "custom")
            or (framezero.IsStarted("ox_target") and "ox_target")
            or (framezero.IsStarted("qb-target") and "qb-target")
            or (framezero.IsStarted("qtarget") and "qtarget")
            or (framezero.IsStarted("tgiann-target") and "tgiann-target")
            or (framezero.IsStarted("sleepless_interact") and "sleepless_interact")
            or (framezero.IsStarted("interact") and "interact")
            or (framezero.IsStarted("lation_interact") and "lation_interact")
            or (framezero.IsStarted("core_focus") and "core_focus")
            or (framezero.IsStarted("envi-interact") and "envi-interact")
            or "none"
    end
    if setting == "custom" and not framezero.CustomTarget then
        framezero.Log("error", "Config.Target = \"custom\", mas framezero.CustomTarget não foi definido em custom/client.lua.")
        setting = "none"
    end
    targetMode = setting
    return targetMode
end

local function toOx(id, options)
    local list = {}
    for i, opt in ipairs(options) do
        list[i] = {
            name = ("%s:%d"):format(id, i),
            label = opt.label,
            icon = opt.icon,
            distance = opt.distance or 2.0,
            canInteract = opt.canInteract and function(entity) return opt.canInteract(entity) end or nil,
            onSelect = function(data) opt.onSelect(data and data.entity) end,
        }
    end
    return list
end

local function toQb(options)
    local list = {}
    for i, opt in ipairs(options) do
        list[i] = {
            label = opt.label,
            icon = opt.icon,
            canInteract = opt.canInteract,
            action = function(entity) opt.onSelect(entity) end,
        }
    end
    return { options = list, distance = (options[1] and options[1].distance) or 2.0 }
end

local zones = {}      -- id → { kind, handle }
local fallback = {}   -- id → { coords, radius, options } (sem script de target) / id → { coords, radius, options } (no target script)

function API.AddSphere(id, coords, radius, options)
    API.RemoveTarget(id)
    local mode = target()
    if mode == "custom" then
        framezero.CustomTarget.addSphere(id, coords, radius, options)
        zones[id] = { kind = "custom" }
    elseif mode == "ox_target" then
        zones[id] = { kind = "zone", handle = exports.ox_target:addSphereZone({ coords = coords, radius = radius, options = toOx(id, options) }) }
    elseif mode == "qb-target" or mode == "qtarget" or mode == "tgiann-target" then
        exports[mode]:AddCircleZone(id, coords, radius, { name = id, useZ = true }, toQb(options))
        zones[id] = { kind = "qb-zone", targetRes = mode }
    elseif mode == "sleepless_interact" and exports.sleepless_interact and exports.sleepless_interact.addCoords then
        local handle = exports.sleepless_interact:addCoords(coords, toOx(id, options))
        zones[id] = { kind = "sleepless", handle = handle }
    elseif mode == "interact" and exports.interact and exports.interact.AddInteraction then
        exports.interact:AddInteraction({ coords = coords, distance = radius + 2.0, interactDst = radius, id = id, name = id, options = options })
        zones[id] = { kind = "interact" }
    elseif mode == "lation_interact" and exports.lation_interact and exports.lation_interact.AddInteraction then
        exports.lation_interact:AddInteraction({ coords = coords, distance = radius + 2.0, id = id, options = options })
        zones[id] = { kind = "lation_interact" }
    elseif mode == "envi-interact" and exports["envi-interact"] and exports["envi-interact"].InteractionPoint then
        exports["envi-interact"]:InteractionPoint({ coords = coords, distance = radius + 2.0, radius = radius, name = id, options = options })
        zones[id] = { kind = "envi-interact" }
    else
        fallback[id] = { coords = coords, radius = radius, options = options }
    end
end

function API.AddModel(id, models, options)
    API.RemoveTarget(id)
    local mode = target()
    if mode == "custom" then
        if not framezero.CustomTarget.addModel then return framezero.Log("warn", framezero.L("not_supported"), "AddModel", "custom target") end
        framezero.CustomTarget.addModel(id, models, options)
        zones[id] = { kind = "custom" }
    elseif mode == "ox_target" then
        exports.ox_target:addModel(models, toOx(id, options))
        zones[id] = { kind = "model", models = models, names = toOx(id, options) }
    elseif mode == "qb-target" or mode == "qtarget" or mode == "tgiann-target" then
        exports[mode]:AddTargetModel(models, toQb(options))
        zones[id] = { kind = "qb-model", targetRes = mode, models = models, options = options }
    elseif mode == "sleepless_interact" and exports.sleepless_interact and exports.sleepless_interact.addModel then
        exports.sleepless_interact:addModel(models, toOx(id, options))
        zones[id] = { kind = "sleepless-model", models = models, names = toOx(id, options) }
    elseif mode == "interact" and exports.interact and exports.interact.AddModelInteraction then
        exports.interact:AddModelInteraction({ model = models, distance = 4.0, interactDst = 2.0, id = id, name = id, options = options })
        zones[id] = { kind = "interact-model", models = models }
    else
        framezero.Log("warn", framezero.L("not_supported"), "AddModel", "target: " .. tostring(mode))
    end
end

function API.RemoveTarget(id)
    local zone = zones[id]
    fallback[id] = nil
    if not zone then return end
    zones[id] = nil
    if zone.kind == "custom" then
        framezero.CustomTarget.remove(id)
    elseif zone.kind == "zone" then
        exports.ox_target:removeZone(zone.handle)
    elseif zone.kind == "qb-zone" then
        exports[zone.targetRes or "qb-target"]:RemoveZone(id)
    elseif zone.kind == "model" then
        local names = {}
        for i, opt in ipairs(zone.names) do names[i] = opt.name end
        exports.ox_target:removeModel(zone.models, names)
    elseif zone.kind == "qb-model" then
        local labels = {}
        for i, opt in ipairs(zone.options) do labels[i] = opt.label end
        exports[zone.targetRes or "qb-target"]:RemoveTargetModel(zone.models, labels)
    elseif zone.kind == "sleepless" then
        pcall(function() exports.sleepless_interact:removeCoords(zone.handle) end)
    elseif zone.kind == "sleepless-model" then
        local names = {}
        for i, opt in ipairs(zone.names) do names[i] = opt.name end
        pcall(function() exports.sleepless_interact:removeModel(zone.models, names) end)
    elseif zone.kind == "interact" then
        pcall(function() exports.interact:RemoveInteraction(id) end)
    elseif zone.kind == "interact-model" then
        pcall(function() exports.interact:RemoveModelInteraction(zone.models, id) end)
    elseif zone.kind == "lation_interact" then
        pcall(function() exports.lation_interact:RemoveInteraction(id) end)
    elseif zone.kind == "envi-interact" then
        pcall(function() exports["envi-interact"]:RemoveInteractionPoint(id) end)
    end
end

-- Sem ox_target/qb-target: texto na tela + tecla E na primeira opção disponível
-- Without ox_target/qb-target: on-screen text + the E key on the first available option
CreateThread(function()
    local showing
    while true do
        local sleep = 750
        if next(fallback) then
            local pos = GetEntityCoords(PlayerPedId())
            local near
            for id, zone in pairs(fallback) do
                if #(pos - zone.coords) <= zone.radius then
                    for _, opt in ipairs(zone.options) do
                        if not opt.canInteract or opt.canInteract(nil) then near = { id = id, opt = opt } break end
                    end
                end
                if near then break end
            end
            if near then
                sleep = 0
                if showing ~= near.id then
                    showing = near.id
                    API.ShowText(("[E] %s"):format(near.opt.label))
                end
                if IsControlJustReleased(0, Config.Keys.Interact) then near.opt.onSelect(nil) end
            elseif showing then
                showing = nil
                API.HideText()
            end
        end
        Wait(sleep)
    end
end)

-- Callbacks e jogador
-- Chama um callback registrado no servidor com framezero.RegisterCallback
-- Callbacks and player
-- Calls a callback registered on the server with framezero.RegisterCallback
function API.TriggerCallback(name, timeoutMs, ...)
    return framezero.Callback.Await(name, timeoutMs, ...)
end

-- Responde a pedidos do servidor (framezero.AwaitClient). O handler recebe (respond, ...).
-- Answers requests from the server (framezero.AwaitClient). The handler receives (respond, ...).
API.RegisterCallback = framezero.Callback.Register

function API.OnPlayerLoaded(cb)
    framezero.Client.loaded[#framezero.Client.loaded + 1] = cb
    if framezero.Client.isLoaded then CreateThread(cb) end
end

function API.IsLoaded()
    return framezero.Client.isLoaded
end

function API.Info()
    return framezero.Client.Info()
end

-- Minigames e Hacking / Minigames and Hacking
API.Minigame = function(gameType, ...) return framezero.ExecuteMinigame(gameType, ...) end
API.StartHack = API.Minigame

-- Alerta Policial (Dispatch) e Trancas (Doorlock) / Police Alert (Dispatch) and Locks (Doorlock)
API.Dispatch = function(data) return framezero.ClientDispatch(data) end
API.SetDoorState = function(doorId, locked, options) return framezero.Doorlock.SetState(doorId, locked, options) end

-- Streaming & Assets
API.AwaitLoad = function(checkFn, errorMsg, timeoutMs) return framezero.AwaitLoad(checkFn, errorMsg, timeoutMs) end
API.LoadModel = function(model, timeoutMs) return framezero.LoadModel(model, timeoutMs) end
API.LoadAnim = function(dict, timeoutMs) return framezero.LoadAnim(dict, timeoutMs) end
API.LoadPtfx = function(asset, timeoutMs) return framezero.LoadPtfx(asset, timeoutMs) end
API.GetItemImage = function(item) return framezero.GetItemImage(item) end

-- Peds & NPCs
API.CreatePed = function(data) return framezero.CreatePed(data) end
API.CreatePedAtPoint = function(data) return framezero.CreatePedAtPoint(data) end

-- Jogador (Gênero & Estados) / Player (Gender & States)
API.GetGender = function()
    return GetEntityModel(PlayerPedId()) == GetHashKey("mp_f_freemode_01") and "Female" or "Male"
end

function API.IsRestrained()
    local st = LocalPlayer and LocalPlayer.state
    if st then
        for _, k in ipairs({ "isHandcuffed", "isCuffed", "handcuffed", "cuffed", "isZipTied", "isZiptied", "ziptied", "escorted", "isEscorted" }) do
            if st[k] == true then return true end
        end
    end
    local ped = PlayerPedId()
    return ped ~= 0 and IsPedCuffed(ped)
end

function API.IsPlayerDead()
    local st = LocalPlayer and LocalPlayer.state
    if st and (st.isDead or st.dead or st.isLastStand or st.inLastStand) then return true end
    local ped = PlayerPedId()
    return ped ~= 0 and (IsEntityDead(ped) or GetEntityHealth(ped) <= 101)
end

function API.GetJob()
    local info = API.Info()
    local fw = info and info.framework
    if fw == "qbox" and framezero.IsStarted("qbx_core") then
        local ok, pd = pcall(function() return exports.qbx_core:GetPlayerData() end)
        local j = ok and pd and pd.job
        if j then
            return {
                name = j.name,
                label = j.label or j.name,
                grade = j.grade and j.grade.level or 0,
                gradeLabel = j.grade and j.grade.name,
                isboss = j.isboss == true,
                onDuty = j.onduty ~= false,
            }
        end
    elseif fw == "qbcore" and framezero.IsStarted("qb-core") then
        local ok, pd = pcall(function() return exports["qb-core"]:GetCoreObject().Functions.GetPlayerData() end)
        local j = ok and pd and pd.job
        if j then
            return {
                name = j.name,
                label = j.label or j.name,
                grade = j.grade and j.grade.level or 0,
                gradeLabel = j.grade and j.grade.name,
                isboss = j.isboss == true,
                onDuty = j.onduty ~= false,
            }
        end
    elseif fw == "esx" and framezero.IsStarted("es_extended") then
        local ok, pd = pcall(function() return exports["es_extended"]:getSharedObject().GetPlayerData() end)
        local j = ok and pd and pd.job
        if j then
            return {
                name = j.name,
                label = j.label or j.name,
                grade = tonumber(j.grade) or 0,
                gradeLabel = j.grade_label,
                isboss = j.grade_name == "boss",
                onDuty = j.onDuty ~= false,
            }
        end
    end
    return API.TriggerCallback("framezero_bridge:clientJob", 4000)
end

function API.GetNeeds()
    local hunger, thirst, stress = nil, nil, nil
    local ls = LocalPlayer and LocalPlayer.state
    if ls then
        if tonumber(ls.hunger) then hunger = math.max(0, math.min(100, math.floor(tonumber(ls.hunger)))) end
        if tonumber(ls.thirst) then thirst = math.max(0, math.min(100, math.floor(tonumber(ls.thirst)))) end
        if tonumber(ls.stress) then stress = math.max(0, math.min(100, math.floor(tonumber(ls.stress)))) end
    end
    local info = API.Info()
    local fw = info and info.framework
    if (not hunger or not thirst or not stress) and (fw == "qbcore" or fw == "qbox" or fw == "aicore") and framezero.IsStarted("qb-core") then
        pcall(function()
            local QB = exports["qb-core"]:GetCoreObject()
            local pd = QB and QB.Functions and QB.Functions.GetPlayerData()
            local meta = pd and pd.metadata
            if meta then
                if not hunger and tonumber(meta.hunger) then hunger = math.max(0, math.min(100, math.floor(tonumber(meta.hunger)))) end
                if not thirst and tonumber(meta.thirst) then thirst = math.max(0, math.min(100, math.floor(tonumber(meta.thirst)))) end
                if not stress and tonumber(meta.stress) then stress = math.max(0, math.min(100, math.floor(tonumber(meta.stress)))) end
            end
        end)
    end
    if not hunger or not thirst or not stress then
        local srv = API.TriggerCallback("framezero_bridge:clientNeeds", 2500)
        if type(srv) == "table" then
            if not hunger and tonumber(srv.hunger) then hunger = srv.hunger end
            if not thirst and tonumber(srv.thirst) then thirst = srv.thirst end
            if not stress and tonumber(srv.stress) then stress = srv.stress end
        end
    end
    return { hunger = hunger, thirst = thirst, stress = stress }
end

-- Fechar Inventário Ativo / Close active inventory
function API.CloseInventory()
    if framezero.IsStarted("ox_inventory") and exports["ox_inventory"].closeInventory then
        exports["ox_inventory"]:closeInventory()
    elseif framezero.IsStarted("snt-inventory-pro") or framezero.IsStarted("snt-inventory") then
        TriggerEvent("snt-inventory:client:close")
    elseif framezero.IsStarted("qs-inventory") or framezero.IsStarted("qs-inventory-pro") then
        TriggerEvent("qs-inventory:client:closeInventory")
    elseif framezero.IsStarted("qb-inventory") then
        TriggerEvent("inventory:client:close")
    elseif framezero.IsStarted("codem-inventory") then
        TriggerEvent("codem-inventory:client:close")
    end
    if framezero.IsStarted("heyy_houses") then
        TriggerEvent("heyy_houses:closeUI")
    end
    SetNuiFocus(false, false)
end

RegisterNetEvent("framezero_bridge:client:closeInventory", function()
    API.CloseInventory()
end)

-- Anticheat (evita falsos positivos de teleporte, godmode, armas, invisibilidade)
-- Anticheat (avoids false positives for teleport, godmode, weapons, invisibility)
API.Anticheat = framezero.Anticheat

-- Chaves de Veículos (Client) / Vehicle Keys (Client)
API.GiveVehicleKeys = function(plate, veh) return framezero.VehicleKeys and framezero.VehicleKeys.Give(plate, veh) end
API.RemoveVehicleKeys = function(plate) return framezero.VehicleKeys and framezero.VehicleKeys.Remove(plate) end
API.HasVehicleKeys = function(plate) return framezero.VehicleKeys and framezero.VehicleKeys.Has(plate) end
API.LockVehicle = function(veh, locked) return framezero.VehicleKeys and framezero.VehicleKeys.Lock(veh, locked) end

-- Combustível (Fuel) / Fuel
API.GetFuel = function(veh) return framezero.Fuel and framezero.Fuel.Get(veh) or 0.0 end
API.SetFuel = function(veh, amount) return framezero.Fuel and framezero.Fuel.Set(veh, amount) or false end
API.GetFuelName = function() return framezero.Fuel and framezero.Fuel.GetName() or "native" end

-- Propriedades e Deformação de Veículos / Vehicle Properties and Deformation
API.GetVehicleProps = function(veh) return framezero.VehicleProps and framezero.VehicleProps.Get(veh) or nil end
API.SetVehicleProps = function(veh, props) return framezero.VehicleProps and framezero.VehicleProps.Set(veh, props) or false end
API.SaveVehicleDeformation = function(veh) return framezero.VehicleProps and framezero.VehicleProps.SaveDeformation(veh) or {} end
API.ApplyVehicleDeformation = function(veh, def) return framezero.VehicleProps and framezero.VehicleProps.ApplyDeformation(veh, def) or false end

-- Aparência / Roupas
API.GetAppearance = function(ped) return framezero.Appearance and framezero.Appearance.Get(ped) or nil end
API.SetAppearance = function(data, ped) return framezero.Appearance and framezero.Appearance.Set(data, ped) or false end

-- Clima / Tempo local (Client)
API.SetWeatherSync = function(enabled) return framezero.Weather and framezero.Weather.SetSyncEnabled(enabled) or false end
API.SetLocalWeather = function(weatherType) return framezero.Weather and framezero.Weather.SetLocalWeather(weatherType) or false end
API.SetLocalTime = function(hour, minute) return framezero.Weather and framezero.Weather.SetLocalTime(hour, minute) or false end

-- Mundo / Dev tools (Blips, Raycast, Placer, DUI)
API.AddBlipForCoords = function(coords, opts) return framezero.World and framezero.World.AddBlipForCoords(coords, opts) end
API.AddBlipForEntity = function(entity, opts) return framezero.World and framezero.World.AddBlipForEntity(entity, opts) end
API.AddBlipForRadius = function(coords, radius, opts) return framezero.World and framezero.World.AddBlipForRadius(coords, radius, opts) end
API.AddBlipForArea = function(coords, w, h, opts) return framezero.World and framezero.World.AddBlipForArea(coords, w, h, opts) end
API.RemoveBlip = function(blip) return framezero.World and framezero.World.RemoveBlip(blip) end
API.Raycast = function(dist, flags, ignore) return framezero.World and framezero.World.Raycast(dist, flags, ignore) end
API.PlaceObject = function(model, opts) return framezero.World and framezero.World.PlaceObject(model, opts) end
API.CreateDuiSurface = function(url, w, h, txd, txn) return framezero.World and framezero.World.CreateDuiSurface(url, w, h, txd, txn) end

-- Versão, Hot-Reload e Utilitários / Version, Hot-Reload and Utilities
API.RequireVersion = framezero.RequireVersion
API.OnSettings = framezero.OnSettings
API.SetSetting = framezero.SetSetting
API.Utils = framezero.Utils
API.Hooks = framezero.Hooks
API.Cooldown = framezero.Cooldown
API.Require = framezero.Require

-- Voz, Emotes, Som 3D e Menu Radial / Voice, Emotes, 3D Sound and Radial Menu
API.SetCallChannel = function(ch) return framezero.Voice and framezero.Voice.SetCallChannel(ch) or false end
API.SetRadioChannel = function(ch) return framezero.Voice and framezero.Voice.SetRadioChannel(ch) or false end
API.GetVoiceRange = function() return framezero.Voice and framezero.Voice.GetVoiceRange() or nil end
API.SetVoiceMute = function(muted) return framezero.Voice and framezero.Voice.SetMute(muted) or false end
API.PlayEmote = function(name) return framezero.Emotes and framezero.Emotes.Play(name) or false end
API.CancelEmote = function() return framezero.Emotes and framezero.Emotes.Cancel() or false end
API.PlaySound3D = function(name, vol, coords, dist) return framezero.Sound and framezero.Sound.Play(name, vol, coords, dist) or false end
API.StopSound3D = function(id) return framezero.Sound and framezero.Sound.Stop(id) or false end
API.AddRadialItem = function(id, item) return framezero.Radial and framezero.Radial.Add(id, item) or false end
API.RemoveRadialItem = function(id) return framezero.Radial and framezero.Radial.Remove(id) or false end

-- Helpers extras & Prefs (KVP) / Extra helpers & client prefs (KVP)
API.GetCamDirection = function() return framezero.Helpers and framezero.Helpers.GetCamDirection() end
API.GetClosestEntity = function(pool, coords, maxDist) return framezero.Helpers and framezero.Helpers.GetClosestEntity(pool, coords, maxDist) end
API.GetClosestVehiclesInfo = function(coords, radius) return framezero.Helpers and framezero.Helpers.GetClosestVehiclesInfo(coords, radius) or {} end
API.ShowScaleformMessage = function(title, sub, dur) return framezero.Helpers and framezero.Helpers.ShowScaleformMessage(title, sub, dur) or false end
API.PlayCutscene = function(name, dur) return framezero.Helpers and framezero.Helpers.PlayCutscene(name, dur) or false end
API.GetPedHeadshot = function(ped, timeout) return framezero.Helpers and framezero.Helpers.GetPedHeadshot(ped, timeout) end
API.DrawKeyHints = function(hints) return framezero.Helpers and framezero.Helpers.DrawKeyHints(hints) end
API.CopyToClipboard = function(text) return framezero.Helpers and framezero.Helpers.CopyToClipboard(text) or false end
API.GetPref = function(key, def) return framezero.Prefs and framezero.Prefs.Get(key, def) or def end
API.SetPref = function(key, val) return framezero.Prefs and framezero.Prefs.Set(key, val) or false end
API.DeletePref = function(key) return framezero.Prefs and framezero.Prefs.Delete(key) or false end

-- Limpeza segura e Câmera de close-up / Safe cleanup & Close-up camera
API.TrackEntity = function(ent, res) return framezero.Cleanup and framezero.Cleanup.TrackEntity(ent, res) or false end
API.TrackBlip = function(blip, res) return framezero.Cleanup and framezero.Cleanup.TrackBlip(blip, res) or false end
API.ReleaseCleanup = function(res) return framezero.Cleanup and framezero.Cleanup.Release(res) end
API.StartCloseup = function(ent, opts) return framezero.Closeup and framezero.Closeup.Start(ent, opts) or false end
API.StopCloseup = function(easeTime) return framezero.Closeup and framezero.Closeup.Stop(easeTime) or false end

-- BossMenu & Attach / BossMenu & Prop Attach
API.OpenBossMenu = function(jobName) return framezero.BossMenu and framezero.BossMenu.Open(jobName) or false end
API.AttachProp = function(ped, model, bone, pos, rot, opts) return framezero.Attach and framezero.Attach.Prop(ped, model, bone, pos, rot, opts) end
API.DetachProp = function(id) return framezero.Attach and framezero.Attach.Detach(id) or false end
API.ClearAttachedProps = function() return framezero.Attach and framezero.Attach.ClearAll() end

-- Barras de tempo, Diálogo NPC e Ferramentas de dev / Timer bars, NPC dialogue and Dev tools
API.SetTimerBar = function(id, opts) return framezero.TimerBars and framezero.TimerBars.Set(id, opts) or false end
API.RemoveTimerBar = function(id) return framezero.TimerBars and framezero.TimerBars.Remove(id) or false end
API.ClearTimerBars = function() return framezero.TimerBars and framezero.TimerBars.Clear() or false end
API.OpenDialogue = function(npc, data) return framezero.Dialogue and framezero.Dialogue.Open(npc, data) or false end
API.CloseDialogue = function() return framezero.Dialogue and framezero.Dialogue.Close() or false end
API.EditGizmo = function(entity, opts) return framezero.Gizmo and framezero.Gizmo.Edit(entity, opts) end
API.StartZoneCreator = function(opts) return framezero.ZoneCreator and framezero.ZoneCreator.Start(opts) end
API.SpawnShell = function(model, coords, heading) return framezero.Shells and framezero.Shells.Spawn(model, coords, heading) end
API.EnterShell = function(shell, offset) return framezero.Shells and framezero.Shells.Enter(shell, offset) or false end
API.RemoveShell = function(shell) return framezero.Shells and framezero.Shells.Remove(shell) or false end

local safe = framezero.SafeCall

-- Ecossistema de Dispositivos (Client): Celular · Tablet · Computador · Smartwatch · AirPods
-- Device ecosystem (Client): Phone · Tablet · Computer · Smartwatch · AirPods
local function activeClientPhone()
    if Config.Phone == "none" then return nil end
    if Config.Phone and Config.Phone ~= "auto" then
        return framezero.IsStarted(Config.Phone) and Config.Phone or nil
    end
    for _, res in ipairs({ "framezero_smartphone", "sd-phone" }) do
        if framezero.IsRealStarted(res) then return res end
    end
    local shadows = { "framezero_smartphone" }
    for _, res in ipairs({
        "lb-phone",
        "yseries",
        "yphone",
        "yflip-phone",
        "tgiann-phone",
        "17mov_Phone",
        "codem-phone",
        "high-phone",
        "cylex_phone",
        "sky_phone",
        "af_phone",
        "suty-phone",
        "qs-smartphone-pro",
        "qs-smartphone",
        "jpr-phonesystem",
        "gksphone",
        "apex_phone",
        "ak47_phone",
        "gfx-phone",
        "oph3z-phone",
        "smartphone",
    }) do
        if framezero.IsRealStarted(res, shadows) then return res end
    end
    return nil
end

local function activeClientTablet()
    if Config.Tablet == "none" then return nil end
    if Config.Tablet and Config.Tablet ~= "auto" then
        return framezero.IsStarted(Config.Tablet) and Config.Tablet or nil
    end
    if framezero.IsStarted("framezero_tablet") then return "framezero_tablet" end
    if framezero.IsStarted("sd-tablet") then return "sd-tablet" end
    if framezero.IsRealStarted("lb-tablet", { "framezero_tablet" }) then return "lb-tablet" end
    return nil
end

local function activeClientComputer()
    if Config.Computer == "none" then return nil end
    if Config.Computer and Config.Computer ~= "auto" then
        return framezero.IsStarted(Config.Computer) and Config.Computer or nil
    end
    if framezero.IsStarted("framezero_computer") then return "framezero_computer" end
    if framezero.IsStarted("sd-computers") then return "sd-computers" end
    return nil
end

local function activeClientWatch()
    if Config.Smartwatch == "none" then return nil end
    if Config.Smartwatch and Config.Smartwatch ~= "auto" then
        return framezero.IsStarted(Config.Smartwatch) and Config.Smartwatch or nil
    end
    return framezero.IsStarted("framezero_smartwatch") and "framezero_smartwatch" or nil
end

local function activeClientAirpods()
    if Config.Airpods == "none" then return nil end
    if Config.Airpods and Config.Airpods ~= "auto" then
        return framezero.IsStarted(Config.Airpods) and Config.Airpods or nil
    end
    return framezero.IsStarted("framezero_airpods") and "framezero_airpods" or nil
end

-- Registro e controle de Celulares/Tablets (Client) / Phone/Tablet registration and control (Client)
function API.GetActivePhone()
    return activeClientPhone()
end

function API.IsPhoneStarted(adapterName)
    return framezero.PhoneApps and framezero.PhoneApps.IsStarted(adapterName) or false
end

function API.IsPhoneOpen()
    local res = activeClientPhone()
    if not res then return false end
    return safe(function()
        local e = exports[res]
        if e.isOpen then return e:isOpen() == true end
        if e.IsOpen then return e:IsOpen() == true end
        return false
    end, false)
end

function API.OpenPhone()
    return API.SetPhoneOpen(true)
end

function API.ClosePhone()
    return API.SetPhoneOpen(false)
end

function API.OpenPhoneApp(appId, link)
    local res = activeClientPhone()
    if not res or type(appId) ~= "string" or appId == "" then return false end
    return safe(function()
        local e = exports[res]
        if e.openApp then return e:openApp(appId, link) ~= false end
        if e.OpenApp then return e:OpenApp(appId, link) ~= false end
        return false
    end, false)
end

function API.RegisterPhoneApp(adapterName, spec)
    if not framezero.PhoneApps then return false, "PhoneApps unavailable" end
    if type(spec) == "table" and not spec.resource then
        spec.resource = GetInvokingResource() or GetCurrentResourceName()
    end
    return framezero.PhoneApps.Register(adapterName, spec)
end

function API.UnregisterPhoneApp(adapterName, appId)
    if not framezero.PhoneApps then return false end
    return framezero.PhoneApps.Unregister(adapterName, appId, GetInvokingResource() or GetCurrentResourceName())
end

function API.SendPhoneAppMessage(appId, payload)
    return framezero.PhoneApps and framezero.PhoneApps.SendMessage(appId, payload) or false
end

function API.PhoneAppNotify(appId, title, text)
    return framezero.PhoneApps and framezero.PhoneApps.Notify(appId, title, text) or false
end

function API.SetPhoneOpen(isOpen)
    return framezero.PhoneApps and framezero.PhoneApps.SetOpen(isOpen == true) or false
end

function API.GetStartedPhones()
    return framezero.PhoneApps and framezero.PhoneApps.GetStarted() or {}
end

function API.GetPhoneAppsDebug()
    return framezero.PhoneApps and framezero.PhoneApps.DebugDump and framezero.PhoneApps.DebugDump() or {}
end

function API.RegisterPhoneAdapter(name, def)
    if not framezero.PhoneApps then return false, "PhoneApps unavailable" end
    return framezero.PhoneApps.RegisterAdapter(name, def)
end

-- Tablets (framezero_tablet · lb-tablet · sd-tablet)
function API.GetActiveTablet()
    return activeClientTablet()
end

function API.IsTabletOpen()
    local res = activeClientTablet()
    if not res then return false end
    return safe(function()
        local e = exports[res]
        if e.isOpen then return e:isOpen() == true end
        if e.IsOpen then return e:IsOpen() == true end
        return false
    end, false)
end

function API.OpenTablet()
    local res = activeClientTablet()
    if not res then return false end
    return safe(function()
        local e = exports[res]
        if e.open then return e:open() ~= false end
        if e.OpenTablet then return e:OpenTablet() ~= false end
        if e.ToggleOpen then return e:ToggleOpen(true) ~= false end
        if e.toggleOpen then return e:toggleOpen(true) ~= false end
        return false
    end, false)
end

function API.CloseTablet()
    local res = activeClientTablet()
    if not res then return false end
    return safe(function()
        local e = exports[res]
        if e.close then e:close(); return true end
        if e.CloseTablet then e:CloseTablet(); return true end
        if e.ToggleOpen then e:ToggleOpen(false); return true end
        if e.toggleOpen then e:toggleOpen(false); return true end
        return false
    end, false)
end

function API.OpenTabletApp(appId, link)
    local res = activeClientTablet()
    if not res or type(appId) ~= "string" or appId == "" then return false end
    return safe(function()
        local e = exports[res]
        if e.openApp then return e:openApp(appId, link) ~= false end
        if e.OpenApp then return e:OpenApp(appId, link) ~= false end
        return false
    end, false)
end

-- Computadores Desktop (framezero_computer · sd-computers) / Desktop Computers (framezero_computer · sd-computers)
function API.GetActiveComputer()
    return activeClientComputer()
end

function API.IsComputerStarted()
    return activeClientComputer() ~= nil
end

function API.IsComputerOpen()
    local res = activeClientComputer()
    if not res then return false end
    return safe(function()
        local e = exports[res]
        if e.IsComputerOpen then return e:IsComputerOpen() == true end
        if e.isComputerOpen then return e:isComputerOpen() == true end
        return false
    end, false)
end

function API.OpenComputer(id)
    local res = activeClientComputer()
    if not res then return false end
    return safe(function()
        local e = exports[res]
        if e.OpenComputer then return e:OpenComputer(id) ~= false end
        return false
    end, false)
end

function API.CloseComputer()
    local res = activeClientComputer()
    if not res then return false end
    return safe(function()
        local e = exports[res]
        if e.CloseComputer then e:CloseComputer(); return true end
        return false
    end, false)
end

function API.SendComputerAppMessage(appId, action, data)
    local res = activeClientComputer()
    if not res or type(appId) ~= "string" or appId == "" then return false end
    return safe(function()
        local e = exports[res]
        if e.SendAppMessage then return e:SendAppMessage(appId, action, data) ~= false end
        if e.SendCustomAppMessage then return e:SendCustomAppMessage(appId, { action = action, data = data }) ~= false end
        return false
    end, false)
end

function API.IsComputerAppOpen(appId)
    local res = activeClientComputer()
    if not res or type(appId) ~= "string" or appId == "" then return false end
    return safe(function()
        local e = exports[res]
        if e.IsAppOpen then return e:IsAppOpen(appId) == true end
        return false
    end, false)
end

-- Smartwatch companion (framezero_smartwatch)
function API.GetActiveSmartwatch()
    return activeClientWatch()
end

function API.NotifySmartwatch(title, message, silent)
    local res = activeClientWatch()
    if not res then return false end
    return safe(function()
        exports[res]:SendWatchAlert(title or "FrameWatch", message or "", silent == true)
        return true
    end, false)
end

function API.OpenSmartwatch()
    local res = activeClientWatch()
    if not res then return false end
    return safe(function()
        exports[res]:OpenWatch()
        return true
    end, false)
end

function API.CloseSmartwatch()
    local res = activeClientWatch()
    if not res then return false end
    return safe(function()
        exports[res]:CloseWatch()
        return true
    end, false)
end

function API.IsSmartwatchOpen()
    local res = activeClientWatch()
    if not res then return false end
    return safe(function()
        return exports[res].IsWatchOpen and exports[res]:IsWatchOpen() == true or false
    end, false)
end

function API.GetSmartwatchVitals()
    local res = activeClientWatch()
    if not res then return nil end
    return safe(function()
        return exports[res]:GetVitals()
    end, nil)
end

-- AirPods / Fones de ouvido (framezero_airpods)
function API.GetActiveAirpods()
    return activeClientAirpods()
end

function API.IsWearingAirpods()
    local res = activeClientAirpods()
    if not res then return false end
    return safe(function()
        return exports[res]:IsWearingEarbuds() == true
    end, false)
end

function API.GetAirpodsKind()
    local res = activeClientAirpods()
    if not res then return nil end
    return safe(function()
        return exports[res]:GetEarbudsKind()
    end, nil)
end

function API.GetAirpodsState()
    local res = activeClientAirpods()
    if not res then return nil end
    return safe(function()
        return exports[res]:GetEarbudsState()
    end, nil)
end

function API.OpenAirpodsUI()
    local res = activeClientAirpods()
    if not res then return false end
    return safe(function()
        exports[res]:OpenAirpodsUI()
        return true
    end, false)
end

function API.CloseAirpodsUI()
    local res = activeClientAirpods()
    if not res then return false end
    return safe(function()
        exports[res]:CloseAirpodsUI()
        return true
    end, false)
end

function API.ToggleAirpods(modelKind, forceEquipped)
    local res = activeClientAirpods()
    if not res then return nil end
    return safe(function()
        return exports[res]:ToggleEarbuds(modelKind, forceEquipped)
    end, nil)
end

function API.SetAirpodsNoiseControl(mode)
    local res = activeClientAirpods()
    if not res then return nil end
    return safe(function()
        return exports[res]:SetNoiseControl(mode)
    end, nil)
end

-- Publicação
-- Replicated override for resources using the bridge.
function API.GetLocale()
    return GetConvar('framezero_locale', Config.Locale or 'pt-br')
end

-- Versão da bridge / Bridge version
function API.GetVersion()
    return framezero.Version
end

local Public = {}
for name, fn in pairs(API) do
    if type(fn) == "function" then
        Public[name] = function(...)
            local custom = framezero.Custom[name]
            if custom then return custom(...) end
            return fn(...)
        end
    else
        -- tabelas (ex.: Anticheat) vão como são: envolver numa função quebra framezero.Anticheat.X
        -- Tables (e.g. Anticheat) are passed as they are: wrapping them in a function would break framezero.Anticheat.X
        Public[name] = fn
    end
end

exports("GetFramezero", function() return Public end)
exports("IsReady", function() return true end)

-- Exports diretos de toda a API: exports.framezero_bridge:NomeDaFuncao(...), inclusive para JS e C#.
-- O resource que chama vale como invocador, então Config.AllowedResources continua valendo.
-- Direct exports for the whole API: exports.framezero_bridge:FunctionName(...), including JS and C#.
-- The calling resource is the invoker, so Config.AllowedResources keeps applying.
local EXPORT_RESERVED = { GetFramezero = true, IsReady = true, UseRegisteredItem = true }
for name, fn in pairs(Public) do
    if type(fn) == "function" and not EXPORT_RESERVED[name] then
        exports(name, fn)
    end
end
-- Funções de namespaces viram NamespaceFuncao: CronEvery, HooksRegister, CooldownSet, UtilsFormatCurrency
-- Namespace functions become NamespaceFunction: CronEvery, HooksRegister, CooldownSet, UtilsFormatCurrency
for _, ns in ipairs({ "Hooks", "Cooldown", "Cron", "Utils" }) do
    if type(Public[ns]) == "table" then
        for fname, fn in pairs(Public[ns]) do
            if type(fn) == "function" and not EXPORT_RESERVED[ns .. fname] then exports(ns .. fname, fn) end
        end
    end
end
framezero.API = Public
framezero.Ready = true
