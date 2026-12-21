--[[
    FRAMEZERO BRIDGE - RECOMPENSA DIÁRIA E PAGAMENTO / DAILY REWARD & PAYOUT

    [PT] Recompensa diária (cooldown por chave, gravado em framezero_daily) e pagamento unificado de
         dinheiro, itens, coins e XP. Sem banco, os resgates ficam só em memória.
    [EN] Daily reward (per-key cooldown, stored in framezero_daily) and unified payout of money, items,
         coins and XP. Without a database, claims stay in memory only.
]]

framezero = framezero or {}
framezero.Daily = framezero.Daily or {}
framezero.Payout = framezero.Payout or {}

local claims = {}       -- [owner][key] = timestamp
local loadState = {}   -- [owner] = nil | "loading" | true

local function charId(src)
    return framezero.API and framezero.API.GetPlayerId(src) or tostring(src)
end

-- Carrega os resgates do jogador uma vez / Loads the player's claims once. Sem banco: só memória / Without a database: memory only.
local function loadClaims(id)
    if loadState[id] == true then return end
    if loadState[id] == "loading" then
        local waited = 0
        while loadState[id] == "loading" and waited < 5000 do Wait(5); waited = waited + 5 end
        return
    end
    loadState[id] = "loading"
    claims[id] = claims[id] or {}
    if framezero.Migrations and framezero.Migrations.PersistenceEnabled() and framezero.Migrations.EnsureCore() then
        pcall(function()
            local rows = framezero.DB.Query("SELECT `claim_key`, `claimed_at` FROM `framezero_daily` WHERE `owner` = ?", { id })
            for _, r in ipairs(rows or {}) do
                if r.claim_key and claims[id][r.claim_key] == nil then claims[id][r.claim_key] = tonumber(r.claimed_at) or 0 end
            end
        end)
    end
    loadState[id] = true
end

--- Verifica se o jogador pode resgatar / Checks if player can claim a daily reward key.
function framezero.Daily.CanClaim(src, key, cooldownSeconds)
    local id = charId(src)
    loadClaims(id)
    local cd = math.max(60, tonumber(cooldownSeconds) or 86400)
    local last = (claims[id] and claims[id][tostring(key or "default")]) or 0
    local remaining = math.max(0, (last + cd) - os.time())
    return remaining == 0, remaining
end

function framezero.Daily.MarkClaimed(src, key)
    local id = charId(src)
    loadClaims(id)
    local k = tostring(key or "default")
    local now = os.time()
    claims[id] = claims[id] or {}
    claims[id][k] = now
    -- Grava na hora (resgate é raro) / Writes right away (claims are rare)
    if framezero.Migrations and framezero.Migrations.PersistenceEnabled() and framezero.Migrations.EnsureCore() then
        CreateThread(function()
            pcall(framezero.DB.Execute, "INSERT INTO `framezero_daily` (`owner`, `claim_key`, `claimed_at`) VALUES (?, ?, ?) ON DUPLICATE KEY UPDATE `claimed_at` = VALUES(`claimed_at`)", { id, k, now })
        end)
    end
    return true
end

-- Libera o cache quando o jogador sai / Frees the cache when the player leaves
AddEventHandler("playerDropped", function()
    local id = framezero.API and framezero.API.GetPlayerId and framezero.API.GetPlayerId(tonumber(source))
    if id then
        claims[tostring(id)] = nil
        loadState[tostring(id)] = nil
    end
end)

--- Pagamento unificado: dinheiro + itens / Unified payout: { money?, account?, items? = { { name, amount, metadata? } }, coins?, xp? }
function framezero.Payout.Give(src, reward)
    src = tonumber(src)
    if not src or not GetPlayerName(src) or type(reward) ~= "table" then return false end

    if tonumber(reward.money) and reward.money > 0 then
        framezero.API.AddMoney(src, math.floor(reward.money), reward.account or "cash")
    end
    if type(reward.items) == "table" then
        for _, it in ipairs(reward.items) do
            if type(it) == "table" and type(it.name) == "string" and tonumber(it.amount) and it.amount > 0 then
                framezero.API.AddItem(src, it.name, math.floor(it.amount), it.metadata)
            end
        end
    end
    if tonumber(reward.coins) and reward.coins > 0 and framezero.Coins then
        framezero.Coins.Add(src, math.floor(reward.coins))
    end
    if tonumber(reward.xp) and reward.xp > 0 and framezero.Leveling then
        framezero.Leveling.AddXP(src, math.floor(reward.xp), reward.skill)
    end
    return true
end
