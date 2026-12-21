--[[
    FRAMEZERO BRIDGE - FATURAS / BILLING

    [PT] Adaptador unificado de faturas. Suporta codem-billingv2, RxBilling, mBill, bs-bill,
         okokBilling, esx_billing e qb-management, com fallback vazio.
    [EN] Unified billing adapter. Supports codem-billingv2, RxBilling, mBill, bs-bill, okokBilling,
         esx_billing and qb-management, with an empty fallback.
]]

framezero.Billing = framezero.Billing or {}

local SYSTEMS = {
    "codem-billingv2",
    "RxBilling",
    "mBill",
    "bs-bill",
    "okokBilling",
    "esx_billing",
    "qb-management",
}

local function safe(fn, fallback)
    local ok, res = pcall(fn)
    if ok and res ~= nil then return res end
    return fallback
end

function framezero.Billing.Detect()
    for _, name in ipairs(SYSTEMS) do
        if framezero.IsStarted(name) then return name end
    end
    return nil
end

function framezero.Billing.GetPendingInvoices(src)
    src = tonumber(src)
    if not src then return {} end
    local cid = framezero.API.GetPlayerId(src)
    if not cid then return {} end

    local out = {}
    if framezero.IsStarted("codem-billingv2") and framezero.DB.TableExists("codem_billing_data") then
        local rows = framezero.DB.Query("SELECT * FROM `codem_billing_data` WHERE `targetidentifier` = ? AND `status` = 'unpaid'", { cid }) or {}
        for _, r in ipairs(rows) do
            local decoded = framezero.DecodeJson(r.reason)
            local note = (decoded and decoded[1] and decoded[1].reason) or tostring(r.reason or "")
            out[#out + 1] = {
                id      = tostring(r.invoiceid or r.id),
                system  = "codem-billingv2",
                label   = r.identifiername or "Billing",
                amount  = math.floor(tonumber(r.amount) or 0),
                reason  = note,
                status  = "pending",
            }
        end
    end

    if framezero.IsStarted("RxBilling") then
        local list = safe(function() return exports["RxBilling"]:GetPlayerInvoices(cid, "incoming") end, {})
        for _, v in pairs(type(list) == "table" and list or {}) do
            if type(v) == "table" and (v.status == "pending" or v.status == "unpaid" or v.status == nil) then
                out[#out + 1] = {
                    id     = tostring(v.id),
                    system = "RxBilling",
                    label  = v.jobLabel or v.authorName or "RxBilling",
                    amount = math.floor(tonumber(v.amount) or 0),
                    reason = v.reason or "",
                    status = "pending",
                }
            end
        end
    end

    if framezero.IsStarted("mBill") then
        local list = safe(function()
            if exports["mBill"].GetBills then return exports["mBill"]:GetBills(src) end
            if exports["mBill"].GetPlayerBills then return exports["mBill"]:GetPlayerBills(cid) end
            return nil
        end, nil)
        for _, v in ipairs(type(list) == "table" and list or {}) do
            out[#out + 1] = {
                id     = tostring(v.id),
                system = "mBill",
                label  = v.author or "mBill",
                amount = math.floor(tonumber(v.amount) or 0),
                reason = v.description or v.reason or "",
                status = "pending",
            }
        end
    end

    if framezero.IsStarted("bs-bill") then
        for _, tbl in ipairs({ "bs_bills", "bs_billing" }) do
            if framezero.DB.TableExists(tbl) then
                local rows = framezero.DB.Query(("SELECT * FROM `%s` WHERE (`citizenid` = ? OR `identifier` = ?) AND (`paid` = 0 OR `status` = 'pending' OR `status` = 'unpaid')"):format(tbl), { cid, cid }) or {}
                for _, r in ipairs(rows) do
                    local invId = tostring(r.id or r.invoice_id or "")
                    local amt = math.floor(tonumber(r.amount) or 0)
                    if invId ~= "" and amt > 0 then
                        out[#out + 1] = {
                            id     = invId,
                            system = "bs-bill",
                            label  = r.author or r.sender or r.society or "Billing",
                            amount = amt,
                            reason = r.reason or r.note or "",
                            status = "pending",
                        }
                    end
                end
                break
            end
        end
    end

    if framezero.IsStarted("okokBilling") and framezero.DB.TableExists("okokbilling") then
        local rows = framezero.DB.Query("SELECT * FROM `okokbilling` WHERE `receiver_identifier` = ? AND `status` = 'unpaid'", { cid }) or {}
        for _, r in ipairs(rows) do
            local invId = tostring(r.id or "")
            local amt = math.floor(tonumber(r.invoice_value) or 0)
            if invId ~= "" and amt > 0 then
                out[#out + 1] = {
                    id     = invId,
                    system = "okokBilling",
                    label  = r.society_name or r.author_name or "okokBilling",
                    amount = amt,
                    reason = r.notes or r.item or "",
                    status = "pending",
                }
            end
        end
    end

    if framezero.IsStarted("esx_billing") and framezero.DB.TableExists("billing") then
        local rows = framezero.DB.Query("SELECT * FROM `billing` WHERE `identifier` = ?", { cid }) or {}
        for _, r in ipairs(rows) do
            local invId = tostring(r.id or "")
            local amt = math.floor(tonumber(r.amount) or 0)
            if invId ~= "" and amt > 0 then
                out[#out + 1] = {
                    id     = invId,
                    system = "esx_billing",
                    label  = r.target or "Billing",
                    amount = amt,
                    reason = r.label or "",
                    status = "pending",
                }
            end
        end
    end

    if framezero.IsStarted("qb-management") and framezero.DB.TableExists("phone_invoices") then
        local rows = framezero.DB.Query("SELECT * FROM `phone_invoices` WHERE `citizenid` = ?", { cid }) or {}
        for _, r in ipairs(rows) do
            local invId = tostring(r.id or "")
            local amt = math.floor(tonumber(r.amount) or 0)
            if invId ~= "" and amt > 0 then
                out[#out + 1] = {
                    id     = invId,
                    system = "qb-management",
                    label  = r.society or r.sender or "BossMenu",
                    amount = amt,
                    reason = r.sendercitizenid or "",
                    status = "pending",
                }
            end
        end
    end

    return out
end

local paying = {}

-- A fatura precisa estar na lista de pendentes DESTE jogador (dono confere antes de qualquer cobrança).
-- The bill must be in THIS player's pending list (the owner is checked before any charge).
local function ownsInvoice(src, system, invoiceId)
    local wanted = tostring(invoiceId)
    for _, inv in ipairs(framezero.Billing.GetPendingInvoices(src)) do
        if inv.system == system and tostring(inv.id) == wanted then return inv end
    end
    return nil
end

local function firstRow(rows)
    return type(rows) == "table" and rows[1] or nil
end

-- Credita a sociedade que emitiu a fatura (quando a tabela diz qual é)
-- Credits the society that issued the bill (when the table says which one)
local function creditIssuer(name, amount, reason)
    if type(name) ~= "string" or name == "" then return end
    framezero.Society.AddMoney(name, amount, reason)
end

-- Cobra o jogador; se o crédito/baixa falhar depois, devolve o dinheiro.
-- Charges the player; if the credit/settlement fails afterwards, the money is returned.
local function chargeThen(src, amount, finish)
    if amount <= 0 then return false end
    if not framezero.API.RemoveMoney(src, amount, "bank") then return false end
    local ok, done = pcall(finish)
    if ok and done then return true end
    framezero.API.AddMoney(src, amount, "bank")
    return false
end

function framezero.Billing.PayInvoice(src, invoiceId, system)
    src = tonumber(src)
    if not src or invoiceId == nil then return false end
    local sys = system or framezero.Billing.Detect()
    if not sys then return false end

    -- uma cobrança por jogador de cada vez (evita cobrar duas vezes) / one charge per player at a time (avoids charging twice)
    if paying[src] then return false end
    paying[src] = true
    local ok, result = pcall(function()
        local inv = ownsInvoice(src, sys, invoiceId)
        if not inv then return false end

        local id = tonumber(invoiceId) or invoiceId
        local cid = framezero.API.GetPlayerId(src)
        if not cid then return false end

        if sys == "codem-billingv2" then
            pcall(function() exports["codem-billingv2"]:PayBilling(src, invoiceId) end)
            -- só vale se a fatura deixou de estar pendente / only valid if the bill is no longer pending
            return ownsInvoice(src, sys, invoiceId) == nil
        elseif sys == "RxBilling" and exports["RxBilling"].PayInvoice then
            return safe(function() return exports["RxBilling"]:PayInvoice(src, id) ~= false end, false)
        elseif sys == "mBill" and exports["mBill"].PayBill then
            return safe(function() return exports["mBill"]:PayBill(src, id) ~= false end, false)
        elseif sys == "bs-bill" and exports["bs-bill"] and exports["bs-bill"].PayBill then
            return safe(function() return exports["bs-bill"]:PayBill(src, id) ~= false end, false)
        elseif sys == "okokBilling" then
            local row = firstRow(framezero.DB.Query("SELECT * FROM `okokbilling` WHERE `id` = ? AND `receiver_identifier` = ? AND `status` = 'unpaid' LIMIT 1", { id, cid }))
            if not row then return false end
            local amount = math.floor(tonumber(row.invoice_value) or 0)
            return chargeThen(src, amount, function()
                local aff = framezero.DB.Execute("UPDATE `okokbilling` SET `status` = 'paid', `paid_date` = NOW() WHERE `id` = ? AND `status` = 'unpaid'", { row.id })
                if (tonumber(aff) or 0) < 1 then return false end
                creditIssuer(row.society, amount, "okokBilling #" .. tostring(row.id))
                return true
            end)
        elseif sys == "esx_billing" then
            local row = firstRow(framezero.DB.Query("SELECT * FROM `billing` WHERE `id` = ? AND `identifier` = ? LIMIT 1", { id, cid }))
            if not row then return false end
            local amount = math.floor(tonumber(row.amount) or 0)
            return chargeThen(src, amount, function()
                local aff = framezero.DB.Execute("DELETE FROM `billing` WHERE `id` = ?", { row.id })
                if (tonumber(aff) or 0) < 1 then return false end
                creditIssuer(row.target, amount, "esx_billing #" .. tostring(row.id))
                return true
            end)
        elseif sys == "qb-management" then
            local row = firstRow(framezero.DB.Query("SELECT * FROM `phone_invoices` WHERE `id` = ? AND `citizenid` = ? LIMIT 1", { id, cid }))
            if not row then return false end
            local amount = math.floor(tonumber(row.amount) or 0)
            return chargeThen(src, amount, function()
                local aff = framezero.DB.Execute("DELETE FROM `phone_invoices` WHERE `id` = ?", { row.id })
                if (tonumber(aff) or 0) < 1 then return false end
                creditIssuer(row.society, amount, "invoice #" .. tostring(row.id))
                return true
            end)
        end
        return false
    end)
    paying[src] = nil
    if not ok then
        framezero.Log("error", "PayInvoice: %s", tostring(result))
        return false
    end
    return result == true
end

AddEventHandler("playerDropped", function() paying[source] = nil end)
