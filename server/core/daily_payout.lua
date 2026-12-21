-- Recompensa diária e pagamento unificado / Daily reward & unified payout helper (Server).

framezero = framezero or {}
framezero.Daily = framezero.Daily or {}
framezero.Payout = framezero.Payout or {}

local claims = {}

local function charId(src)
    return framezero.API and framezero.API.GetPlayerId(src) or tostring(src)
end

--- Verifica se o jogador pode resgatar / Checks if player can claim a daily reward key.
function framezero.Daily.CanClaim(src, key, cooldownSeconds)
    local id = charId(src)
    local k = ("%s:%s"):format(id, tostring(key or "default"))
    local cd = math.max(60, tonumber(cooldownSeconds) or 86400)
    local last = claims[k] or 0
    local now = os.time()
    local remaining = math.max(0, (last + cd) - now)
    return remaining == 0, remaining
end

function framezero.Daily.MarkClaimed(src, key)
    local id = charId(src)
    local k = ("%s:%s"):format(id, tostring(key or "default"))
    claims[k] = os.time()
    return true
end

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
