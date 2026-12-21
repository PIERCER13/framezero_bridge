--[[
    FRAMEZERO BRIDGE - AUTOTESTE / SELF-TEST

    [PT] Comando fzselftest: testa os módulos ativos e reporta PASS/FAIL.
    [EN] The fzselftest command: tests the active modules and reports PASS/FAIL.
]]

local function check(label, fn)
    local ok, res = pcall(fn)
    if ok and res ~= false then
        return ("[PASS] %s"):format(label), true
    end
    return ("[FAIL] %s (%s)"):format(label, tostring(res)), false
end

RegisterCommand("fzselftest", function(src)
    local isConsole = src == 0
    if not isConsole and not IsPlayerAceAllowed(src, "command.fzselftest") then return end

    local results = {}
    local passed, failed = 0, 0
    local function add(label, fn)
        local line, ok = check(label, fn)
        results[#results + 1] = line
        if ok then passed = passed + 1 else failed = failed + 1 end
    end

    add("Bridge Ready", function() return framezero.Ready == true end)
    add("Framework Active", function() return framezero.Active.framework ~= nil and framezero.Active.framework.name or false end)
    add("Utils.FormatCurrency", function() return type(framezero.Utils.FormatCurrency(1000, "R$")) == "string" end)
    add("Utils.CreateCache", function()
        local c = framezero.Utils.CreateCache(5000)
        c.set("k", 42)
        return c.get("k") == 42
    end)
    add("Utils.WithLock", function()
        return framezero.Utils.WithLock("fzselftest", function() return true end) == true
    end)
    add("CompareVersions", function() return framezero.CompareVersions("2.0.0", "1.8.0") == 1 end)
    add("GetPlayers()", function() return type(framezero.API.GetPlayers()) == "table" end)
    add("Info()", function() return type(framezero.API.Info()) == "table" end)
    add("RateLimit", function() return framezero.RateLimit.Allow(99999, "selftest", 5, 1000) == true end)
    add("DB Scalar (if available)", function()
        if not framezero.DB or not framezero.DB.Scalar then return true end
        return framezero.DB.Scalar("SELECT 1", {}) ~= nil
    end)

    add("Persistence (migrations)", function()
        -- Sem banco ou desligada conta como OK / No database or disabled counts as OK
        if not framezero.Migrations or not framezero.Migrations.PersistenceEnabled() or not framezero.DB.HasDriver() then return true end
        return framezero.Migrations.EnsureCore() == true
    end)
    add("Groups provider", function() return type(framezero.Groups.GetName()) == "string" end)

    local header = ("=== FRAMEZERO SELFTEST: %d PASS / %d FAIL ==="):format(passed, failed)
    print("^3[framezero]^0 " .. header)
    if not isConsole then TriggerClientEvent("chat:addMessage", src, { args = { "[fzselftest]", header } }) end
    for _, line in ipairs(results) do
        print("^3[framezero]^0 " .. line)
        if not isConsole then TriggerClientEvent("chat:addMessage", src, { args = { "[fzselftest]", line } }) end
    end
end, true)
