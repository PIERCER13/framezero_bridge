--[[
    FRAMEZERO BRIDGE - CELULARES EXTRAS / EXTRA PHONES

    [PT] Adaptadores adicionais de celulares, tablets e relógios (apex_phone, ak47_phone, 17mov_Phone,
         gfx-phone, sky_phone, af_phone, oph3z-phone, jpr-phonesystem e outros).
    [EN] Additional phone, tablet and watch adapters (apex_phone, ak47_phone, 17mov_Phone, gfx-phone,
         sky_phone, af_phone, oph3z-phone, jpr-phonesystem and others).
]]

local function safe(fn, fb)
    local ok, res = pcall(fn)
    if ok and res ~= nil then return res end
    return fb
end

-- 1. apex_phone (exports verificados: GetNumber(cid), GetSourceByNumber, SendMail, SendMessage, SendNotification)
framezero.RegisterAdapter("phone", "apex_phone", {
    priority = 33,
    detect = function() return framezero.IsStarted("apex_phone") end,
    init = function() return true end,

    getNumber = function(src)
        local cid = framezero.API.GetPlayerId(src)
        if not cid then return nil end
        return safe(function() return exports["apex_phone"]:GetNumber(cid) end, nil)
    end,

    isInCall = function() return false end,

    sendMail = function(target, data)
        return safe(function()
            return exports["apex_phone"]:SendMail(target, {
                sender = data.sender or "FrameZero",
                email = data.email,
                subject = data.subject or "FrameZero",
                body = data.message or "",
            }) == true
        end, false)
    end,

    sendMessage = function(number, message, sender, src)
        local targetNum = number
        if (not targetNum or targetNum == "") and src then
            local cid = framezero.API.GetPlayerId(src)
            targetNum = cid and safe(function() return exports["apex_phone"]:GetNumber(cid) end, nil) or nil
        end
        if not targetNum or targetNum == "" then return false end
        return safe(function()
            return exports["apex_phone"]:SendMessage(tostring(sender or "0800"), tostring(targetNum), tostring(message or ""), "text") ~= nil
        end, false)
    end,

    notify = function(src, data)
        return safe(function()
            return exports["apex_phone"]:SendNotification(src, {
                app = data.app or "settings",
                title = data.title or "FrameZero",
                msg = data.message or "",
            }) ~= false
        end, false)
    end,
})

-- 2. Celulares comunitários portados pela assinatura pública de Custom App / Notify (gfx, sky, oph3z, 17mov)
local function registerGenericPhone(name, priority, resName)
    framezero.RegisterAdapter("phone", name, {
        priority = priority,
        detect = function() return framezero.IsStarted(resName) end,
        init = function() return true end,

        getNumber = function(src)
            return safe(function()
                local e = exports[resName]
                if e.GetEquippedPhoneNumber then return e:GetEquippedPhoneNumber(src) end
                if e.GetPhoneNumber then return e:GetPhoneNumber(src) end
                if e.getPhoneNumber then return e:getPhoneNumber(src) end
                return nil
            end, nil)
        end,

        isInCall = function(src)
            return safe(function()
                local e = exports[resName]
                if e.IsPlayerInCall then return e:IsPlayerInCall(src) == true end
                if e.IsInCall then return e:IsInCall(src) == true end
                if e.InCall then return e:InCall(src) == true end
                return false
            end, false)
        end,

        sendMail = function(target, data)
            return safe(function()
                local e = exports[resName]
                if e.SendMail then
                    return e:SendMail({ to = target, subject = data.subject or "FrameZero", message = data.message or "", sender = data.sender or "FrameZero" }) ~= false
                end
                return false
            end, false)
        end,

        sendMessage = function(number, message, sender)
            return safe(function()
                local e = exports[resName]
                if e.SendSMS then return e:SendSMS(sender or "0800", tostring(number), tostring(message or "")) ~= false end
                if e.SendMessage then return e:SendMessage(sender or "0800", tostring(number), tostring(message or "")) ~= false end
                return false
            end, false)
        end,

        notify = function(src, data)
            return safe(function()
                local e = exports[resName]
                local appId = data.app or "settings"
                local title = data.title or "FrameZero"
                local text = data.message or data.content or ""
                if e.SendNotification then
                    e:SendNotification(src, { app = appId, app_id = appId, title = title, content = text, body = text })
                    return true
                end
                if e.SendCustomAppNotification then
                    e:SendCustomAppNotification(tostring(appId):lower(), src, { title = title, text = text })
                    return true
                end
                return false
            end, false)
        end,
    })
end

-- jpr-phonesystem (via adapter genérico / via generic phone adapter)
registerGenericPhone("jpr-phonesystem", 29, "jpr-phonesystem")

-- ak47_phone (exports verificados / verified exports: SendNotification(src, notif), SendSMS(from, to, msg), SendMail(senderId, senderName, senderEmail, receiverId, subject, body, attachments))
framezero.RegisterAdapter("phone", "ak47_phone", {
    priority = 31,
    detect = function() return framezero.IsStarted("ak47_phone") end,
    init = function() return true end,

    getNumber = function(src)
        return safe(function()
            local e = exports["ak47_phone"]
            if e.GetEquippedPhoneNumber then return e:GetEquippedPhoneNumber(src) end
            if e.GetPhoneNumber then return e:GetPhoneNumber(src) end
            local cid = framezero.API.GetPlayerId(src)
            if cid and framezero.DB and framezero.DB.FetchScalar then
                return framezero.DB.FetchScalar("SELECT phone_number FROM ak47_phone_sims WHERE identifier = ? LIMIT 1", { cid })
            end
            return nil
        end, nil)
    end,

    isInCall = function(src)
        return safe(function()
            local e = exports["ak47_phone"]
            if e.IsInCall then return e:IsInCall(src) == true end
            return false
        end, false)
    end,

    sendMail = function(target, data)
        return safe(function()
            local senderName = tostring(data.sender or "FrameZero")
            local senderEmail = tostring(data.email or (senderName:lower():gsub("%s+", "") .. "@framezero.rp"))
            local subject = tostring(data.subject or "FrameZero")
            local body = tostring(data.message or "")
            local cid = framezero.API.GetPlayerId(tonumber(target) or -1) or tostring(target)
            return exports["ak47_phone"]:SendMail("system", senderName, senderEmail, cid, subject, body, {}) ~= false
        end, false)
    end,

    sendMessage = function(number, message, sender, src)
        local targetNum = number
        if (not targetNum or targetNum == "") and src then
            targetNum = framezero.Call("phone", "getNumber", src)
        end
        if not targetNum or targetNum == "" then return false end
        return safe(function()
            return exports["ak47_phone"]:SendSMS(tostring(sender or "0800"), tostring(targetNum), tostring(message or "")) ~= false
        end, false)
    end,

    notify = function(src, data)
        return safe(function()
            exports["ak47_phone"]:SendNotification(tonumber(src) or src, {
                app_id = data.app or "settings",
                title = data.title or "FrameZero",
                body = data.message or data.content or "",
            })
            return true
        end, false)
    end,
})

registerGenericPhone("17mov_Phone", 32, "17mov_Phone")
registerGenericPhone("gfx-phone",   30, "gfx-phone")
registerGenericPhone("sky_phone",   29, "sky_phone")
registerGenericPhone("af_phone",    29, "af_phone")
registerGenericPhone("oph3z-phone", 28, "oph3z-phone")

-- tgiann-phone · codem-phone · cylex_phone
framezero.RegisterAdapter("phone", "tgiann-phone", {
    priority = 36,
    detect = function() return framezero.IsRealStarted("tgiann-phone", { "framezero_smartphone" }) end,
    init = function() return true end,

    getNumber = function(src)
        return safe(function() return exports["tgiann-phone"]:GetPhoneNumber(src) end, nil)
    end,

    getSourceByNumber = function(number)
        return safe(function() return exports["tgiann-phone"]:GetSourceByNumber(tostring(number or "")) end, nil)
    end,

    getContacts = function(src)
        return safe(function() return exports["tgiann-phone"]:GetContacts(src) end, nil)
    end,

    isFlightMode = function(src)
        return safe(function()
            local num = exports["tgiann-phone"]:GetPhoneNumber(src)
            return num and exports["tgiann-phone"]:IsFlightModeOn(num) == true or false
        end, false)
    end,

    notifyEveryone = function(data, save)
        return safe(function()
            exports["tgiann-phone"]:AddNotificationToEveryone(data, save == true)
            return true
        end, false)
    end,

    sendMail = function(number, data)
        return safe(function()
            return exports["tgiann-phone"]:SendMail({
                to = number,
                from = data.sender or Config.PhoneSender or "FrameZero",
                subject = data.subject or "FrameZero",
                message = data.message or "",
                actions = data.actions,
            }) == true
        end, false)
    end,

    notify = function(src, data)
        return safe(function()
            exports["tgiann-phone"]:AddNotification(src, {
                app = data.app or data.appId or "settings",
                category = data.category,
                title = data.title or "FrameZero",
                message = data.content or data.message or data.body or "",
                avatarUrl = data.avatarUrl or data.thumbnail or data.image,
                clickData = data.clickData,
            })
            return true
        end, false)
    end,
})

framezero.RegisterAdapter("phone", "codem-phone", {
    priority = 34,
    detect = function() return framezero.IsRealStarted("codem-phone", { "framezero_smartphone" }) end,
    init = function() return true end,
    getNumber = function(src)
        return safe(function() return exports["codem-phone"]:GetEquippedPhoneNumber(src) end, nil)
    end,
    sendMail = function(number, data)
        return safe(function()
            return exports["codem-phone"]:SendMail({
                to = number,
                from = data.sender or Config.PhoneSender or "FrameZero",
                subject = data.subject or "FrameZero",
                message = data.message or "",
            }) ~= false
        end, false)
    end,
    notify = function(src, data)
        return safe(function()
            exports["codem-phone"]:SendNotification(src, {
                app = data.app or data.appId or "settings",
                title = data.title or "FrameZero",
                message = data.content or data.message or data.body or "",
            })
            return true
        end, false)
    end,
})

framezero.RegisterAdapter("phone", "cylex_phone", {
    priority = 28,
    detect = function() return framezero.IsRealStarted("cylex_phone", { "framezero_smartphone" }) end,
    init = function() return true end,
    getNumber = function(src)
        return safe(function() return exports["cylex_phone"]:GetEquippedPhoneNumber(src) end, nil)
    end,
    sendMail = function(number, data)
        return safe(function()
            return exports["cylex_phone"]:SendMail({
                to = number,
                from = data.sender or Config.PhoneSender or "FrameZero",
                subject = data.subject or "FrameZero",
                message = data.message or "",
            }) ~= false
        end, false)
    end,
    notify = function(src, data)
        return safe(function()
            exports["cylex_phone"]:SendNotification(src, {
                app = data.app or data.appId or "settings",
                title = data.title or "FrameZero",
                message = data.content or data.message or data.body or "",
            })
            return true
        end, false)
    end,
})

-- 3. Namespace auxiliar para Tablets (framezero_tablet · lb-tablet · sd-tablet) / 3. Helper namespace for Tablets (framezero_tablet · lb-tablet · sd-tablet)
framezero.Tablet = framezero.Tablet or {}

local tabletBackends = {}
local safe = framezero.SafeCall

local function tabletText(data)
    if type(data) ~= "table" then return tostring(data or "") end
    return tostring(data.message or data.content or data.body or "")
end

local function toTabletDispatchPayload(data)
    return {
        priority    = data.priority or "medium",
        code        = data.code or "10-90",
        title       = data.title or "Ocorrência",
        description = data.description or data.message or "",
        location    = { label = data.street or (type(data.location) == "table" and data.location.label) or "", coords = data.coords },
        coords      = data.coords,
        street      = data.street,
        time        = math.floor((data.time or 30000) / 1000),
        job         = (type(data.jobs) == "table" and data.jobs[1]) or data.job or "police",
    }
end

function framezero.Tablet.Register(resName, def)
    if type(resName) ~= "string" or resName == "" or type(def) ~= "table" then return end
    def.name = resName
    def.priority = tonumber(def.priority) or 10
    tabletBackends[resName] = def
end

function framezero.Tablet.ActiveResource()
    local forced = Config.Tablet
    if forced == "none" then return nil end
    if forced and forced ~= "auto" then
        local b = tabletBackends[forced]
        if b and framezero.IsStarted(forced) then return forced end
        return framezero.IsStarted(forced) and forced or nil
    end
    local best
    for _, def in pairs(tabletBackends) do
        if def.detect and def.detect() and (not best or def.priority > best.priority) then
            best = def
        end
    end
    return best and best.name or nil
end

function framezero.Tablet.Notify(src, data)
    local resName = framezero.Tablet.ActiveResource()
    if not resName then return false end
    local backend = tabletBackends[resName]
    local payload = type(data) == "table" and data or { message = tostring(data or "") }
    if backend and backend.notify then
        return backend.notify(tonumber(src) or src, payload) == true
    end
    return safe(function()
        local e = exports[resName]
        local text = tabletText(payload)
        if e.SendNotification then
            e:SendNotification(tonumber(src) or src, { app = payload.app or "settings", title = payload.title or "FrameZero", content = text, body = text })
            return true
        end
        return false
    end, false)
end

function framezero.Tablet.Dispatch(data)
    if type(data) ~= "table" then return false, nil end
    local resName = framezero.Tablet.ActiveResource()
    if resName then
        local backend = tabletBackends[resName]
        if backend and backend.dispatch then
            local id = backend.dispatch(toTabletDispatchPayload(data))
            if id and id ~= false then return true, resName, id end
        end
    end
    -- Se nenhum tablet estiver dedicado e o lb-tablet estiver ativo:
    -- If no tablet is dedicated and lb-tablet is active:
    if framezero.IsStarted("lb-tablet") and exports["lb-tablet"] and exports["lb-tablet"].AddDispatch then
        local id = safe(function()
            return exports["lb-tablet"]:AddDispatch(toTabletDispatchPayload(data))
        end, nil)
        if id and id ~= false then return true, "lb-tablet", id end
    end
    return false, nil, nil
end

framezero.Tablet.Register("framezero_tablet", {
    priority = 40,
    detect = function() return framezero.IsStarted("framezero_tablet") end,
    notify = function(src, data)
        return safe(function()
            local text = tabletText(data)
            return exports["framezero_tablet"]:SendNotification(src, {
                app     = data.app or data.appId or "settings",
                title   = data.title or "FrameZero",
                content = text,
                body    = text,
            }) ~= false
        end, false)
    end,
    dispatch = function(payload)
        return safe(function()
            return exports["framezero_tablet"]:AddDispatch(payload)
        end, nil)
    end,
})

framezero.Tablet.Register("lb-tablet", {
    priority = 30,
    detect = function() return framezero.IsRealStarted("lb-tablet", { "framezero_tablet" }) end,
    notify = function(src, data)
        return safe(function()
            local text = tabletText(data)
            exports["lb-tablet"]:SendNotification(src, {
                app     = data.app or data.appId or "settings",
                title   = data.title or "FrameZero",
                content = text,
            })
            return true
        end, false)
    end,
    dispatch = function(payload)
        return safe(function()
            if exports["lb-tablet"].AddDispatch then
                return exports["lb-tablet"]:AddDispatch(payload)
            end
            return nil
        end, nil)
    end,
})

-- 4. Namespace auxiliar para Smartwatches (framezero_smartwatch) / 4. Helper namespace for Smartwatches (framezero_smartwatch)
framezero.Smartwatch = framezero.Smartwatch or {}

function framezero.Smartwatch.ActiveResource()
    local setting = Config.Smartwatch
    if setting == "none" then return nil end
    if setting and setting ~= "auto" then
        return framezero.IsStarted(setting) and setting or nil
    end
    if framezero.IsStarted("framezero_smartwatch") then return "framezero_smartwatch" end
    return nil
end

function framezero.Smartwatch.Notify(src, data)
    local resName = framezero.Smartwatch.ActiveResource()
    if not resName then return false end
    src = tonumber(src) or src
    local title = tostring(type(data) == "table" and (data.title or "FrameWatch") or "FrameWatch")
    local message = tabletText(data)
    local silent = type(data) == "table" and data.silent == true or false
    return safe(function()
        exports[resName]:SendWatchAlert(src, title, message, silent)
        return true
    end, false)
end

function framezero.Smartwatch.GetVitals(src)
    local resName = framezero.Smartwatch.ActiveResource()
    if not resName then return nil end
    return safe(function()
        if exports[resName].GetLastVitals then
            return exports[resName]:GetLastVitals(tonumber(src) or src)
        end
        return nil
    end, nil)
end

function framezero.Smartwatch.UseItem(src, item)
    local resName = framezero.Smartwatch.ActiveResource()
    if not resName or not src then return false end
    return safe(function()
        if exports[resName].UseInventoryItem then
            return exports[resName]:UseInventoryItem(tonumber(src) or src, item or "smartwatch") ~= false
        end
        return false
    end, false)
end
