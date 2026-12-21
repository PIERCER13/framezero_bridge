--[[
    FRAMEZERO BRIDGE - PERSONALIZAÇÃO (CLIENTE) / CUSTOMIZATION (CLIENT)

    [PT] Sobrescreva aqui funções do cliente. Este arquivo nunca é substituído pelas atualizações da
         bridge.
    [EN] Override client functions here. This file is never replaced by bridge updates.
]]
-- Este arquivo nunca é substituído pelas atualizações da bridge.
-- Funções: Notify · Progress · ShowText · HideText · AddSphere
-- AddModel · RemoveTarget · TriggerCallback · OnPlayerLoaded

-- Target próprio
-- Usa o seu sistema de interação em todos os scripts FrameZero.
-- Com isto definido, Config.Target "auto" já escolhe o seu.
--
-- options = lista de { label, icon, distance, onSelect = function(entity) end, canInteract = function(entity) end }
--
-- framezero.CustomTarget = {
--     addSphere = function(id, coords, radius, options)
--         for i, opt in ipairs(options) do
--             exports["meu_target"]:AddZone(id .. ":" .. i, coords, radius, opt.label, opt.icon, function()
--                 opt.onSelect(nil)
--             end)
--         end
--     end,
--
--     addModel = function(id, models, options)
--         exports["meu_target"]:AddModels(id, models, options)
--     end,
--
--     remove = function(id)
--         exports["meu_target"]:Remove(id)
--     end,
-- }

-- Notificação própria
--
-- framezero.Custom.Notify = function(kind, message, duration)
--     exports["minha_notify"]:Show(kind, message, duration)
-- end

-- Barra de progresso própria
-- Precisa retornar true quando completar e false quando cancelar.
--
-- framezero.Custom.Progress = function(label, duration, opts)
--     return exports["meu_progress"]:Start(label, duration)
-- end

-- Celular próprio
-- Ensina ao bridge um celular que ele ainda não conhece. Todos os apps FrameZero que usam
-- framezero.RegisterPhoneApp("auto", ...) passam a aparecer nele, sem mexer em nenhum app.
-- Já vêm configurados: framezero_smartphone, framezero_tablet, lb-phone, lb-tablet, smartphone (Jester),
-- yseries, gksphone, qs-smartphone (também qs-smartphone-pro), sd-phone e sd-tablet.
--
-- resources   = nomes possíveis da resource do celular (padrão: o próprio nome)
-- register    = recebe a resource do celular, a resource do app e o spec do app. Retorne true se registrou.
--     spec.id · spec.name · spec.description · spec.developer · spec.defaultApp · spec.game
--     spec.size (KB) · spec.landscape · spec.fixBlur · spec.keepOpen · spec.images
--     spec.onOpen · spec.onClose · spec.onRegistered · spec.allowedJobs · spec.disabledJobs
-- unregister  = recebe a resource do celular e o id do app (opcional)
-- sendMessage = envia uma mensagem do app para a interface dele (opcional)
-- notify      = mostra um banner de notificação do app: function(phoneRes, appId, title, text) (opcional)
-- keepAlive   = em milissegundos; reenvia o registro de tempos em tempos, para celulares
--               que esquecem os apps ao reiniciar a interface (opcional)
--
-- framezero.PhoneApps.RegisterAdapter("meu-celular", {
--     resources = { "meu-celular", "meu-celular-pro" },
--
--     register = function(phoneRes, appResource, spec)
--         return exports[phoneRes]:AddApp({
--             id   = spec.id,
--             name = spec.name,
--             url  = ("https://cfx-nui-%s/%s"):format(appResource, spec.uiPath or "ui/index.html"),
--             icon = ("https://cfx-nui-%s/%s"):format(appResource, spec.iconPath or "ui/icon.svg"),
--         })
--     end,
--
--     unregister = function(phoneRes, appId)
--         exports[phoneRes]:RemoveApp(appId)
--     end,
--
--     sendMessage = function(phoneRes, appId, payload)
--         exports[phoneRes]:SendAppMessage(appId, payload)
--     end,
-- })
