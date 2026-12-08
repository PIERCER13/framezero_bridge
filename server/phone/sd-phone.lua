-- sd-phone & sd-tablet (Samuels Development)

local function safe(fn, fb)
    local ok, res = pcall(fn)
    if ok and res ~= nil then return res end
    return fb
end

local sd = function() return exports["sd-phone"] end

framezero.RegisterAdapter("phone", "sd-phone", {
    priority = 38,
    detect = function() return framezero.IsStarted("sd-phone") end,
    init = function() return true end,

    getNumber = function(src)
        return safe(function() return sd():getPhoneNumber(src) end, nil)
    end,

    isInCall = function(src)
        return safe(function() return sd():isInCall(src) == true end, false)
    end,

    sendMail = function(number, data)
        return safe(function()
            local target = tostring(number or "")
            if target == "" then return false end
            if not target:find("@", 1, true) then
                local cid = sd():getIdentifierByNumber(target)
                local emails = cid and sd():getMailAddresses(cid) or nil
                if type(emails) ~= "table" or #emails == 0 then return false end
                target = emails
            end
            local result = sd():sendMail({
                to = target,
                subject = data.subject or "FrameZero",
                body = data.message or "",
                from = { name = data.sender or "FrameZero" },
            })
            return type(result) == "table" and (result.success == true or (result.delivered or 0) > 0)
        end, false)
    end,

    sendMessage = function(number, message, sender, src)
        return safe(function()
            local targetNum = number
            if (not targetNum or targetNum == "") and src then
                targetNum = sd():getPhoneNumber(src)
            end
            if not targetNum or targetNum == "" then return false end
            local fromLabel = tostring(sender or "FrameZero")
            return sd():sendSystemMessage("0800", fromLabel, tostring(targetNum), tostring(message or "")) == true
        end, false)
    end,

    notify = function(src, data)
        return safe(function()
            local title = data.title and data.title ~= "" and data.title or (data.app or "FrameZero")
            return sd():notify(src, {
                app = data.app or "FrameZero",
                title = title,
                body = data.content or "",
            }) == true
        end, false)
    end,
})

local function registerSdTablet()
    if not (framezero.Tablet and framezero.Tablet.Register) then return false end
    framezero.Tablet.Register("sd-tablet", {
        priority = 38,
        detect = function() return framezero.IsStarted("sd-tablet") end,
        notify = function(src, data)
            return safe(function()
                exports["sd-tablet"]:showNotification(src, {
                    appId = data.app or "settings",
                    title = data.title or "FrameZero",
                    body = data.message or "",
                })
                return true
            end, false)
        end,
    })
    return true
end

if not registerSdTablet() then
    CreateThread(function()
        while not registerSdTablet() do Wait(0) end
    end)
end
