-- Adaptadores adicionais de celulares e tablets (apex_phone, 17mov_Phone, gfx-phone, sky_phone, oph3z-phone, framezero_tablet, lb-tablet).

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
                if e.SendMessage then return e:SendMessage(sender or "0800", tostring(number), tostring(message or "")) ~= false end
                return false
            end, false)
        end,

        notify = function(src, data)
            return safe(function()
                local e = exports[resName]
                if e.SendNotification then
                    e:SendNotification(src, { app = data.app or "settings", title = data.title or "FrameZero", content = data.message or "" })
                    return true
                end
                return false
            end, false)
        end,
    })
end

registerGenericPhone("17mov_Phone", 32, "17mov_Phone")
registerGenericPhone("gfx-phone",   30, "gfx-phone")
registerGenericPhone("sky_phone",   29, "sky_phone")
registerGenericPhone("oph3z-phone", 28, "oph3z-phone")

-- 3. Namespace auxiliar para Tablets (framezero_tablet / sd-tablet / lb-tablet)
framezero.Tablet = framezero.Tablet or {}

function framezero.Tablet.ActiveResource()
    for _, resName in ipairs({ "framezero_tablet", "sd-tablet", "lb-tablet" }) do
        if framezero.IsStarted(resName) then return resName end
    end
    return nil
end

function framezero.Tablet.Notify(src, data)
    local resName = framezero.Tablet.ActiveResource()
    if not resName then return false end
    src = tonumber(src) or src
    if resName == "framezero_tablet" or resName == "sd-tablet" then
        return safe(function()
            exports[resName]:showNotification(src, {
                appId = data.app or "settings",
                title = data.title or "FrameZero",
                body = data.message or "",
            })
            return true
        end, false)
    elseif resName == "lb-tablet" then
        return safe(function()
            exports["lb-tablet"]:SendNotification(src, {
                app = data.app or "settings",
                title = data.title or "FrameZero",
                content = data.message or "",
            })
            return true
        end, false)
    end
    return false
end
