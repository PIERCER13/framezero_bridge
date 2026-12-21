--[[
    FRAMEZERO BRIDGE - SORTEIO DE LOOT / LOOT ROLLER

    [PT] Sorteio de itens por tabela de chance ou peso, para assaltos, caixas e drops.
    [EN] Item rolling from chance-based or weighted tables, for robberies, crates and drops.
]]

framezero = framezero or {}
framezero.Loot = framezero.Loot or {}

--- Sorteia itens de uma tabela / Rolls items from a loot table.
--- Entry format: { name = "item", min = 1, max = 3, chance = 50, weight = 10, metadata = {} }
function framezero.Loot.Roll(lootTable, rolls)
    if type(lootTable) ~= "table" or #lootTable == 0 then return {} end
    rolls = math.max(1, math.floor(tonumber(rolls) or 1))
    local results = {}

    local totalWeight = 0
    local useWeight = false
    for _, entry in ipairs(lootTable) do
        if tonumber(entry.weight) and entry.weight > 0 then
            totalWeight = totalWeight + entry.weight
            useWeight = true
        end
    end

    for _ = 1, rolls do
        if useWeight and totalWeight > 0 then
            local pick = math.random() * totalWeight
            local acc = 0
            for _, entry in ipairs(lootTable) do
                acc = acc + (tonumber(entry.weight) or 0)
                if pick <= acc then
                    local minA = math.max(1, math.floor(tonumber(entry.min or entry.amount) or 1))
                    local maxA = math.max(minA, math.floor(tonumber(entry.max or entry.amount) or minA))
                    results[#results + 1] = {
                        name = entry.name,
                        amount = math.random(minA, maxA),
                        metadata = entry.metadata,
                    }
                    break
                end
            end
        else
            for _, entry in ipairs(lootTable) do
                local chance = tonumber(entry.chance) or 100
                if math.random(1, 100) <= chance then
                    local minA = math.max(1, math.floor(tonumber(entry.min or entry.amount) or 1))
                    local maxA = math.max(minA, math.floor(tonumber(entry.max or entry.amount) or minA))
                    results[#results + 1] = {
                        name = entry.name,
                        amount = math.random(minA, maxA),
                        metadata = entry.metadata,
                    }
                end
            end
        end
    end

    return results
end
