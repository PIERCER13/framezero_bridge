--[[
    FRAMEZERO BRIDGE - MIGRATIONS DE SQL / SQL MIGRATIONS

    [PT] Cria e atualiza tabelas de forma idempotente. Cada migration tem um nome único e roda uma única
         vez; o resultado fica em framezero_migrations. Se não houver driver de banco, nada é aplicado e
         quem chamou continua em memória.
    [EN] Creates and updates tables idempotently. Each migration has a unique name and runs only once; the
         result is stored in framezero_migrations. If there is no database driver nothing is applied and
         the caller keeps working in memory.
]]

framezero = framezero or {}
framezero.Migrations = framezero.Migrations or {}

local applied = {}   -- nome -> true (cache desta sessão / session cache)
local running = {}   -- nome -> true (evita duas execuções ao mesmo tempo / avoids concurrent runs)
local metaReady = false

local function ensureMeta()
    if metaReady then return true end
    if not framezero.DB.WaitReady(5000) then return false end
    local ok = pcall(framezero.DB.Execute, [[
        CREATE TABLE IF NOT EXISTS `framezero_migrations` (
            `name` VARCHAR(128) NOT NULL,
            `applied_at` INT UNSIGNED NOT NULL,
            PRIMARY KEY (`name`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4
    ]])
    metaReady = ok
    return ok
end

--- Aplica uma migration, bloqueando até terminar / Applies a migration, blocking until done.
--- statements: string ou lista de strings SQL / a SQL string or a list of SQL strings.
--- Retorna true se aplicada agora ou antes / Returns true if applied now or before.
function framezero.Migrations.Apply(name, statements)
    if type(name) ~= "string" or name == "" then return false end
    if applied[name] then return true end

    -- Outro coroutine já está aplicando: espera / another coroutine is already applying: wait
    local waited = 0
    while running[name] and waited < 10000 do
        Wait(20)
        waited = waited + 20
    end
    if applied[name] then return true end

    if type(statements) == "string" then statements = { statements } end
    if type(statements) ~= "table" or #statements == 0 then return false end

    running[name] = true
    local ok = false
    local fine, err = pcall(function()
        if not ensureMeta() then return end
        local row = framezero.DB.Single("SELECT `name` FROM `framezero_migrations` WHERE `name` = ?", { name })
        if row then
            ok = true
            return
        end
        for _, sql in ipairs(statements) do
            framezero.DB.Execute(sql)
        end
        framezero.DB.Execute("INSERT INTO `framezero_migrations` (`name`, `applied_at`) VALUES (?, ?)", { name, os.time() })
        ok = true
        framezero.Log("info", "Migration applied / Migration aplicada: %s", name)
    end)

    running[name] = nil
    if not fine then
        framezero.Log("error", "Migration '%s' failed / falhou: %s", name, tostring(err))
        return false
    end
    if ok then applied[name] = true end
    return ok
end

--- Registra sem bloquear (roda em outra thread) / Registers without blocking (runs in another thread).
function framezero.Migrations.Register(name, statements, cb)
    CreateThread(function()
        local ok = framezero.Migrations.Apply(name, statements)
        if type(cb) == "function" then pcall(cb, ok) end
    end)
    return true
end

--- Já foi aplicada nesta sessão? / Was it applied in this session?
function framezero.Migrations.Applied(name)
    return applied[name] == true
end

--- Tabelas nativas da bridge (coins, xp, prefs, daily) / Bridge native tables (coins, xp, prefs, daily).
--- Retorna true quando o banco está pronto; false = continua em memória / true when the database is ready; false = stays in memory.
local coreRetryAt = 0
function framezero.Migrations.EnsureCore()
    if applied["framezero_core_v1"] then return true end
    if GetGameTimer() < coreRetryAt then return false end
    if not framezero.DB.HasDriver() then
        coreRetryAt = GetGameTimer() + 60000
        return false
    end
    local ok = framezero.Migrations.Apply("framezero_core_v1", {
        [[CREATE TABLE IF NOT EXISTS `framezero_coins` (
            `owner` VARCHAR(64) NOT NULL,
            `amount` BIGINT NOT NULL DEFAULT 0,
            PRIMARY KEY (`owner`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4]],
        [[CREATE TABLE IF NOT EXISTS `framezero_xp` (
            `owner` VARCHAR(64) NOT NULL,
            `skill` VARCHAR(64) NOT NULL,
            `xp` BIGINT NOT NULL DEFAULT 0,
            PRIMARY KEY (`owner`, `skill`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4]],
        [[CREATE TABLE IF NOT EXISTS `framezero_prefs` (
            `owner` VARCHAR(64) NOT NULL,
            `pref_key` VARCHAR(96) NOT NULL,
            `pref_value` TEXT NULL,
            PRIMARY KEY (`owner`, `pref_key`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4]],
        [[CREATE TABLE IF NOT EXISTS `framezero_daily` (
            `owner` VARCHAR(64) NOT NULL,
            `claim_key` VARCHAR(96) NOT NULL,
            `claimed_at` INT UNSIGNED NOT NULL,
            PRIMARY KEY (`owner`, `claim_key`)
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4]],
    })
    -- Sem driver/banco: não tenta de novo por 60 s / No driver/database: do not retry for 60 s.
    if not ok then coreRetryAt = GetGameTimer() + 60000 end
    return ok
end

--- Persistência ligada? Config.Persistence.Enabled = false desliga / Persistence on? Config.Persistence.Enabled = false turns it off.
function framezero.Migrations.PersistenceEnabled()
    local c = Config.Persistence
    return not (type(c) == "table" and c.Enabled == false)
end
