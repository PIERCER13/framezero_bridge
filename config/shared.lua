--[[
    FRAMEZERO BRIDGE - CONFIGURAÇÃO COMPARTILHADA / SHARED SETTINGS

    [PT] Na maioria dos servidores nada aqui precisa ser alterado: a bridge detecta framework,
         inventário e garagem sozinha. Reinicie o resource após editar.
    [EN] On most servers nothing here needs to change: the bridge auto-detects framework, inventory and
         garage. Restart the resource after editing.
]]
Config = {}

Config.Locale = "pt-br"         -- pt-br · en · es · fr · de · it · ru · pl · tr · nl · zh-cn
Config.Debug  = false           -- Mostra no console qual adaptador atendeu / Log which adapter handled each call

-- Atualizações / Updates
-- URL que responde {"version":"1.0.0"}. Vazio = não verifica / URL returning {"version":"1.0.0"}. Empty = disabled
Config.UpdateCheck = true
Config.UpdateUrl   = ""

-- Detecção / Detection
-- "auto" escolhe pelo que está rodando no servidor; informe o nome para forçar um adaptador.
-- "auto" picks what is running on the server; specify a name to force an adapter.
Config.Framework = "auto"       -- auto · aicore · esx · qbcore · qbox · vrp · nfw · tnet · ndcore · oxcore · kora_core · whip_core · standalone
Config.Inventory = "auto"       -- auto · framework · ai-inventory · one_inventory · tgiann-inventory · jaksam_inventory · origen_inventory · qs-inventory-pro · ox_inventory · style_inventory · snt-inventory · qs-inventory · tnet_inventory · codem-inventory · core_inventory · ak47_inventory · ak47_qb_inventory · mInventory · bs-inventory · wasabi_inventory · devix-inventory · bp_inventory · qb-inventory
Config.Vehicles  = "auto"       -- auto · framework · framezero_garage · nation-garages · qs-advancedgarages · jg-advancedgarages · cd_garage · loaf_garage · okokGarage · op-garages · codem-garage · qb-garages · esx_garage · nn_garages · qbx_vehicles · vms_garagesv2 · RxGarages · mGarage · bs-garages · tgiann-realparking
Config.Notify    = "auto"       -- auto · framework · ox_lib · okokNotify · mythic_notify · wasabi_notify · brutal_notify · codem-notification · vms_notifyv2 · lation_ui · t-notify · 17mov_Hud · gs-notify · core_notify · RxNotify · JustNotify
Config.TextUI    = "auto"       -- auto · ox_lib · jg-textui · okokTextUI · cd_drawtextui · lation_ui · framezero
Config.Menu      = "auto"       -- auto · ox_lib · qb-menu · lation_ui · envi-interact · none
Config.Target    = "auto"       -- auto · ox_target · qb-target · qtarget · tgiann-target · sleepless_interact · interact · core_focus · envi-interact · custom (em custom/client.lua / in custom/client.lua) · none
Config.Progress  = "auto"       -- auto · ox_lib · framezero
Config.Dispatch  = "auto"       -- auto · cd_dispatch · cd_dispatch3d · ps-dispatch · qs-dispatch · linden_outlawalert · rcore_dispatch · origen_police · tk_dispatch · core_dispatch · dots-dispatch · sd_dispatch · nn_dispatch · kq_link · codem-dispatch · fd_dispatch · kartik-mdt · redutzu-mdt · wasabi_mdt · bub_mdt · style_chamados · lb-tablet · framezero_tablet · sd-tablet · framework · none
Config.Doorlock  = "auto"       -- auto · ox_doorlock · qb-doorlock · nui-doorlock · cd_doorlock · doors_creator · rcore_doorlock · none
Config.Anticheat = "auto"       -- auto · feloxac · fiveguard · fireac · mengazo · electronac · waveshield · raven · none (evita falsos positivos / avoids false positives)
Config.Fuel      = "auto"       -- auto · ox_fuel · cdn-fuel · ps-fuel · LegacyFuel · qs-fuelstations · frkn-fuelstationv4 · lc_fuel · Renewed-Fuel · ti_fuel · nd_fuel · lj-fuel · rcore_fuel · okokGasStation · native
Config.Appearance = "auto"      -- auto · illenium-appearance · fivem-appearance · esx_skin · qb-clothing · rcore_clothing · tgiann-clothing · dirk_charCreator · none
Config.Weather   = "auto"       -- auto · av_weather · cd_easytime · qb-weathersync · Renewed-Weathersync · vSync · none
Config.Medical   = "auto"       -- auto · qbx_medical · wasabi_ambulance · qb-ambulancejob · esx_ambulancejob · framework

-- Ecossistema de Dispositivos (Celular, Tablet, Computador, Smartwatch, AirPods)
-- Device Ecosystem (Phone, Tablet, Computer, Smartwatch, AirPods)
-- "auto" detecta o que está rodando; "none" desliga / "auto" auto-detects; "none" disables
-- Celulares / Phones: framezero_smartphone · lb-phone · sd-phone · yseries · yphone · yflip-phone · tgiann-phone · 17mov_Phone · codem-phone · high-phone · cylex_phone · apex_phone · suty-phone · ak47_phone · qb-phone · smartphone · qs-smartphone · gksphone · npwd · roadphone · okokphone · gfx-phone · sky_phone · af_phone · oph3z-phone
Config.Phone       = "auto"
Config.PhoneSender = "FrameZero" -- Remetente padrão para e-mail/SMS / Default sender for emails/SMS
Config.Tablet      = "auto"      -- auto · framezero_tablet · lb-tablet · sd-tablet · none
Config.Computer    = "auto"      -- auto · framezero_computer · sd-computers · none
Config.Smartwatch  = "auto"      -- auto · framezero_smartwatch · none
Config.Airpods     = "auto"      -- auto · framezero_airpods · none

-- Auditoria e Webhooks (Discord) / Audit & Webhooks
Config.Logger = {
    discord = {
        webhook       = "",     -- URL do webhook do Discord (vazio = desativado) / Discord webhook URL (empty = disabled)
        name          = "FrameZero Logs",
        avatar        = "",
        color         = 3447003,
        flushInterval = 15,     -- Agrupa e envia a cada 15s (anti-rate limit) / Batch flush interval in seconds
    }
}

-- vRP · vRPex · Creative
-- A bridge lê os arquivos do vrp para descobrir quais funções existem (getUserId, Passport, HasGroup...).
-- The bridge inspects vrp files to detect available functions (getUserId, Passport, HasGroup...).
Config.Vrp = {
    Resource    = "vrp",
    NotifyStyle = "auto",       -- auto · vrpex ("sucesso") · creative ("verde") · enchanted (título + cor) / auto · vrpex ("sucesso") · creative ("verde") · enchanted (title + color)
    CashItem    = "dollars",    -- Creative guarda o dinheiro como item / Creative stores cash as an item
    -- Grupos que contam como chefia em IsBoss (nome exato). Vazio = só quem tem uma permissão de chefia.
    -- Groups that count as boss in IsBoss (exact name). Empty = only players with a boss permission.
    BossGroups  = {},           -- ex.: { "ChefePolicia", "DonoMecanica" } / e.g.: { "PoliceChief", "MechanicOwner" }
    -- Arquivos do vrp a ler além dos conhecidos (manifestos com "*" não são expandidos).
    -- Extra vrp files to scan (manifest globs are not expanded).
    ExtraFiles  = {},           -- ex.: { "modules/garage.lua" } / e.g.: { "modules/garage.lua" }
}

-- Dinheiro sujo / Dirty money
-- Conta (ESX) ou item (demais frameworks) / Account (ESX) or item (other frameworks)
Config.DirtyMoney = {
    esx    = { account = "black_money" },
    qbcore = { item = "markedbills" },
    qbox   = { item = "markedbills" },
    vrp    = { item = "dinheirosujo" },
}

-- Veículos (usado quando nenhum sistema de garagem é detectado) / Vehicles (fallback when no garage is detected)
Config.VehicleDefaults = {
    Garage      = "pillboxgarage",  -- QBCore · Qbox
    Type        = "car",            -- ESX
    PlatePrefix = "",               -- Ex.: "FZ" -> FZ123456 / e.g.: "FZ" -> FZ123456
    PlateLength = 8,
}

-- Interface / Keybinds
Config.Keys = {
    Accept   = "Y",
    Decline  = "N",
    Interact = 38,              -- E (target sem ox_target/qb-target / target without ox_target/qb-target)
}

-- Segurança / Security
-- Chamadas cliente -> servidor por jogador, por segundo / Client -> server calls per player, per second
Config.CallbackRateLimit = 20

-- Jobs que podem trancar/destrancar porta pelo evento de rede da bridge (fallback do cliente).
-- Vazio = o evento fica desligado; scripts do servidor continuam usando SetDoorState normalmente.
-- Jobs allowed to lock/unlock doors through the bridge net event. Empty = event disabled.
Config.DoorlockClientJobs = {}  -- ex.: { "police", "sheriff" } / e.g.: { "police", "sheriff" }

-- Limites máximos por chamada da API / Max limits per API call (prevents exploit abuse)
Config.MaxMoneyPerCall = 10000000 -- Máx. 10.000.000 por chamada (nil ou 0 para desativar / nil or 0 to disable)
Config.MaxItemPerCall  = 10000    -- Máx. 10.000 unidades por chamada (nil ou 0 para desativar / nil or 0 to disable)

-- Lista de resources autorizados a chamar a bridge (nil ou {} permite qualquer resource).
-- Vale para dinheiro, itens, jobs, duty, sociedade, banco, faturas, veículos, prisão, stash e SQL (API.DB).
-- Whitelist of resources allowed to call the bridge (nil or {} allows any resource).
-- Covers money, items, jobs, duty, society, bank, invoices, vehicles, jail, stashes and SQL (API.DB).
Config.AllowedResources = nil

-- Ledger (extrato) das transferências e do dinheiro compartilhado. No ai-core o ledger é o do framework.
-- Ledger of transfers and shared (job/gang) money. On ai-core the framework's own ledger is used.
-- Persistência de Coins, XP, Prefs e Daily em framezero_coins, framezero_xp, framezero_prefs e framezero_daily (criadas sozinhas).
-- Sem banco de dados continua só em memória. / Persistence of Coins, XP, Prefs and Daily in the framezero_* tables (auto-created).
-- Without a database it stays in memory only.
Config.Persistence = {
    Enabled      = true,   -- false = só memória / false = memory only
    FlushSeconds = 30,     -- intervalo de gravação / write interval
}

-- Grupos de jogadores: auto · slrn_groups · ps-playergroups · qb-phone · none (auto sem nenhum = cada jogador é um grupo)
-- Player groups: auto · slrn_groups · ps-playergroups · qb-phone · none (auto with none present = each player is a group)
Config.Groups = "auto"

Config.Ledger = {
    enabled  = true,   -- grava em framezero_ledger (tabela criada sozinha) / writes to framezero_ledger (auto-created)
    keepDays = 90,     -- apaga linhas mais antigas; 0 = nunca / prune older rows; 0 = never
}
