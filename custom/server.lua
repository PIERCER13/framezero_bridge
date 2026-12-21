--[[
    FRAMEZERO BRIDGE - PERSONALIZAÇÃO (SERVIDOR) / CUSTOMIZATION (SERVER)

    [PT] Base modificada? Sobrescreva aqui qualquer função da API. Este arquivo nunca é substituído
         pelas atualizações da bridge.
    [EN] Modified base? Override any API function here. This file is never replaced by bridge updates.
]]
-- Base modificada? Garagem, inventário ou dinheiro diferentes?
-- Sobrescreva aqui qualquer função da API. Este arquivo nunca é
-- substituído pelas atualizações da bridge.
-- Modified base? Different garage, inventory or money?
-- Override any API function here. This file is never
-- replaced by bridge updates.
--
-- Funções disponíveis: GetPlayerId · GetSource · GetPlayers · GetName
-- HasPermission · GetJob · GetMoney · AddMoney · RemoveMoney
-- GetItemCount · HasItem · AddItem · RemoveItem · CanCarry · GetInventory
-- GetItemLabel · GetItemWeight · GiveVehicle · HasVehicle · GeneratePlate
-- Notify · Prompt · Request · Revive
-- GetPhoneNumber · SendMail · SendMessage · PhoneNotify
-- (adaptadores de celular novos: ver server/phone/_custom.lua)
-- Available functions: see the list above
-- (new phone adapters: see server/phone/_custom.lua)
--
-- Para chamar a implementação original dentro da sua, use framezero.API
-- (ela consulta framezero.Custom, então cuidado com recursão) ou framezero.Call.
-- To call the original implementation inside yours, use framezero.API
-- (it consults framezero.Custom, so beware of recursion) or framezero.Call.

-- Exemplo: entregar veículo numa garagem própria / Example: deliver a vehicle to your own garage
--
-- framezero.Custom.GiveVehicle = function(target, model, opts)
--     local id = framezero.API.GetPlayerId(target) or tostring(target)
--     local plate = (opts and opts.plate) or framezero.API.GeneratePlate()
--     exports["minha_garagem"]:AddVehicle(id, model, plate)
--     return plate
-- end

-- Exemplo: dinheiro sujo como item com outro nome / Example: dirty money as an item with another name
--
-- framezero.Custom.GetMoney = function(src, account)
--     if account == "dirty" then return framezero.API.GetItemCount(src, "dinheiro_sujo") end
--     return framezero.Call("framework", "getMoney", src, account or "cash")
-- end

-- Exemplo: notificação própria / Example: own notification
--
-- framezero.Custom.Notify = function(src, kind, message, duration)
--     TriggerClientEvent("minha_notify:show", src, kind, message, duration)
-- end

-- Integração opcional: smartphone + bank (jesters-lab)
-- Helpers que só ativam se as resources "smartphone"/"bank" estiverem rodando.
-- Em servidor que não as tenha, cada função apenas retorna nil/false (pcall +
-- checagem), então é seguro deixar aqui. Use nos scripts como framezero.X(...).
-- user_id = id do personagem no framework (use framezero.GetPlayerId(src)).

local function sm() return exports["smartphone"] end
local function bk() return exports["bank"] end
local function try(fn, fb) local ok, r = pcall(fn); if ok and r ~= nil then return r end; return fb end

-- SMS no celular do jogador (atalho; o mesmo que framezero.SendMessage por source)
-- SMS on the player's phone (shortcut; same as framezero.SendMessage by source)
function framezero.API.SendSMS(src, message, sender)
    if not framezero.IsStarted("smartphone") then return false end
    TriggerClientEvent("smartphone:createSMS", src, tostring(sender or "FrameZero"), tostring(message))
    return true
end

-- WhatsApp: mensagem de 'sender' (número) para 'target' (número)
-- WhatsApp: message from 'sender' (number) to 'target' (number)
function framezero.API.SendWhatsapp(sender, target, content)
    if not framezero.IsStarted("smartphone") then return false end
    return try(function() sm():createWhatsappMessage(tostring(sender), tostring(target), tostring(content)); return true end, false)
end

-- PayPal (por user_id) / PayPal (by user_id)
function framezero.API.GetPaypal(userId)
    if not framezero.IsStarted("smartphone") then return 0 end
    return tonumber(try(function() return sm():getPaypalBalance(userId) end, 0)) or 0
end
function framezero.API.AddPaypal(userId, amount)
    if not framezero.IsAllowedResource() then return false end
    if not framezero.IsStarted("smartphone") then return false end
    amount = framezero.PositiveInt(amount)
    if not amount or (Config.MaxMoneyPerCall and Config.MaxMoneyPerCall > 0 and amount > Config.MaxMoneyPerCall) then return false end
    return try(function() sm():addPaypalBalance(userId, amount); return true end, false)
end
function framezero.API.RemovePaypal(userId, amount)
    if not framezero.IsAllowedResource() then return false end
    if not framezero.IsStarted("smartphone") then return false end
    amount = framezero.PositiveInt(amount)
    if not amount or (Config.MaxMoneyPerCall and Config.MaxMoneyPerCall > 0 and amount > Config.MaxMoneyPerCall) then return false end
    return try(function() sm():delPaypalBalance(userId, amount); return true end, false)
end

-- Multas (bank do Jester). Extras opcionais: expiracao, jurosPorDia, metadata (veja a doc do bank).
-- Fines (Jester bank). Optional extras: expiracao, jurosPorDia, metadata (see the bank docs).
function framezero.API.CreateFine(userId, desc, amount, ...)
    if not framezero.IsStarted("bank") then return false end
    local extra, n = { ... }, select("#", ...)
    return try(function() bk():createFine(userId, tostring(desc), amount, table.unpack(extra, 1, n)); return true end, false)
end
-- Retorna: temMultas (bool), total (number)
-- Returns: hasFines (bool), total (number)
function framezero.API.HasFines(userId)
    if not framezero.IsStarted("bank") then return false end
    local ok, has, total = pcall(function() return bk():hasFines(userId) end)
    if not ok then return false end
    return has, total
end

-- Extrato no bank: kind = "income" (entrada) ou "outcome" (saída)
-- Bank statement: kind = "income" (in) or "outcome" (out)
function framezero.API.BankTransaction(userId, kind, amount, label)
    if not framezero.IsStarted("bank") then return false end
    return try(function() bk():createTransaction(userId, kind, amount, tostring(label)); return true end, false)
end
