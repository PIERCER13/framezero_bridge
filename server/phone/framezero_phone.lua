local function safe(fn, fb)
    local ok, r = pcall(fn)
    if ok and r ~= nil then return r end
    return fb
end

local fz = function() return exports["framezero_phone"] end

framezero.RegisterAdapter("phone", "framezero_phone", {
    priority = 40,
    detect = function() return framezero.IsStarted("framezero_phone") end,
    init = function() return true end,

    getNumber = function(src)
        return safe(function() return fz():getPhoneNumber(src) end, nil)
    end,

    isInCall = function(src)
        return safe(function() return fz():isInCall(src) == true end, false)
    end,

    sendMail = function(number, data)
        return safe(function()
            local target = tostring(number or "")
            if target == "" then return false end
            if not target:find("@", 1, true) then
                local cid = fz():getIdentifierByNumber(target)
                local emails = cid and fz():getMailAddresses(cid) or nil
                if type(emails) ~= "table" or #emails == 0 then return false end
                target = emails
            end
            local result = fz():sendMail({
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
                targetNum = fz():getPhoneNumber(src)
            end
            if not targetNum or targetNum == "" then return false end
            local fromLabel = tostring(sender or "FrameZero")
            return fz():sendSystemMessage("0800", fromLabel, tostring(targetNum), tostring(message or "")) == true
        end, false)
    end,

    notify = function(src, data)
        return safe(function()
            local title = data.title and data.title ~= "" and data.title or (data.app or "FrameZero")
            return fz():notify(src, {
                app = data.app or "FrameZero",
                title = title,
                body = data.content or "",
            }) == true
        end, false)
    end,
})
