<div align="center">

# 🌉 FrameZero Bridge

**One layer between the FrameZero scripts and your server.**

Write the script once and it runs on **ESX, QBCore, Qbox, vRP, vRPex, Creative** and more — the bridge
auto-detects the framework, inventory, garage, notification system, target, phone, police dispatch, and doorlock systems.

![FiveM](https://img.shields.io/badge/FiveM-resource-F40552?style=for-the-badge)
![Frameworks](https://img.shields.io/badge/ESX%20%C2%B7%20QBCore%20%C2%B7%20Qbox%20%C2%B7%20vRP%20%C2%B7%20Creative-2b2b2b?style=for-the-badge)
![Lua](https://img.shields.io/badge/Lua-5.4-000080?style=for-the-badge&logo=lua&logoColor=white)
[![Discord](https://img.shields.io/badge/Discord-join-5865F2?style=for-the-badge&logo=discord&logoColor=white)](https://discord.gg/framezerodevelopment)

[![Ler em Português](https://img.shields.io/badge/Ler%20em%20Portugu%C3%AAs-5865F2?style=for-the-badge&logo=googletranslate&logoColor=white)](README.pt-BR.md)

</div>

---

## 🎯 What it's for

Every FrameZero script talks to your server through **one** unified API, instead of each script reimplementing support
for every framework, inventory, and notification system. You install the bridge once; the scripts just use the
global `framezero`. On most servers there is **nothing to configure** — everything in `config/shared.lua` stays `"auto"`.

> Author: **piercer** · Current version: **1.9.0**

## 🚀 Installation

1. Put the `framezero_bridge` folder in `resources/`.
2. In your `server.cfg`, start the bridge **before** the scripts that depend on it:
   ```cfg
   ensure framezero_bridge
   ensure your_framezero_script
   ```
3. On most servers **nothing else is needed** — everything in `config/shared.lua` stays `"auto"`. Only edit it to
   force something or if you run a custom server build.

## 🧩 Using it in your scripts

In your script's `fxmanifest.lua`, import the bridge:

```lua
shared_script "@framezero_bridge/import.lua"
```

Now the `framezero` global is available on the **server** and the **client**:

```lua
-- Server
framezero.Notify(source, "success", "Done!")
framezero.AddItem(source, "water", 2)
framezero.Dispatch({ code = "10-90", title = "Store Robbery", coords = vec3(100, 200, 30) })

-- Client
if framezero.Minigame("ps-circle", 2, 10) then
    framezero.Notify("success", "Hack completed!")
end
```

If your script runs right at boot, wait for the bridge to finish detecting the framework (inside a thread):

```lua
CreateThread(function()
    framezero.WaitReady()          -- optional: timeout in ms (default 15000)
    -- ... your code ...
end)
```

## 🖧 Server API

### Player
| Function | Returns |
|---|---|
| `GetPlayerId(src)` | character id (identifier/citizenid/passport), string |
| `GetSource(id)` | online source from the id |
| `GetPlayers()` | list of online sources |
| `GetName(src)` | character name |
| `GetGender(src)` | `"Male"` or `"Female"` |
| `IsPlayerDead(src)` | `bool` (whether player is dead or in coma) |
| `HasPermission(src, perm)` | `bool` (group/job/ACE, per framework) |
| `GetJob(src)` | `{ name, label, grade, gradeLabel, onDuty }` |
| `SetDuty(src, onDuty)` | `bool` (updates player on-duty / off-duty status) |
| `IsBoss(src, jobName)` | `bool` (checks boss/management grade for the job) |
| `SetJob(target, job, grade)` / `RemoveJob(target, job)` | updates or removes player's job |
| `GetJobDefinition(jobName)` / `GetAllJobs()` / `GetJobMembers(jobName)` | job grades metadata and member lists |
| `GetGang(src)` / `HasGang(src, gang, minGrade)` | gang info and membership check |
| `GetNeeds(src)` | `{ hunger, thirst, stress? }` |
| `OnPlayerLoaded(cb)` / `OnPlayerUnloaded(cb)` | registers a `(src, id)` callback |

### Money, Personal Banking, Billing & Societies 💼
* **Framework Money (`account`: `"cash"` default · `"bank"` · `"dirty"`):**
  `GetMoney(src, account)` · `AddMoney(src, amount, account)` · `RemoveMoney(src, amount, account)`
* **Personal Banking Resources (with framework `"bank"` fallback):**
  `GetBankBalance(src)` · `AddBankMoney(src, amount, reason)` · `RemoveBankMoney(src, amount, reason)`
  *(supports `framezero_banking`, `wasabi_banking`, `omes_banking`, `prism_banking`, `tgg-banking`, `okokBanking`, `Renewed-Banking`, `qb-banking`, `fd_banking`, `snipe-banking`, `esx_banking`)*
* **Billing & Invoices:**
  `GetPendingInvoices(src)` · `PayInvoice(src, invoiceId, sys)` (`codem-billingv2`, `RxBilling`, `mBill`, `bs-bill`)
* **Society & Business Accounts:**
  `GetSocietyMoney(societyName)` · `AddSocietyMoney(societyName, amount, reason)` · `RemoveSocietyMoney(societyName, amount, reason)`
  * Supports `framezero_banking`, `ai-core`, `Renewed-Banking`, `qb-banking`, `snipe-banking`, `fd_banking`, `qbx_management`, `qb-management`, `okokBanking`, `esx_addonaccount`, and vRP/`society_money` fallback.
  * `Add`/`Remove` return `true` only when the balance actually changed. Without a dedicated banking resource (vRP/Creative), `society_money` (`society` unique key, `money`) is used if it exists.

### Items & Stashes — uses the detected inventory (ox, qs, snt, etc.) or the framework's
* `GetItemCount(src, item, metadata)` · `HasItem(src, item, amount, metadata)` · `CanCarry(src, item, amount, metadata)` · `AddItem(src, item, amount, metadata)` · `RemoveItem(src, item, amount, metadata)` · `GetInventory(src)` · `GetItemLabel(item)` · `GetItemWeight(item)`
* `CloseInventory(src)` — Closes active inventory UI.
* `RegisterUsableItem(item, function(src) end)` — Registers a usable item across frameworks.
* **Shared Stashes (Storage/Safes):**
  * `RegisterStash(id, label, slots, maxWeight, owner)` — Registers or prepares a shared stash (`ox_inventory`, `qs-inventory`, `snt-inventory`).
  * `StashCount(id, item)` — Counts items inside the stash.
  * `StashAdd(id, item, count, metadata)` — Adds items into the stash.
  * `StashRemove(id, item, count, metadata)` — Removes items from the stash.

### Vehicles, Garages & Keys 🔑
* `GeneratePlate()` — Generates random or prefixed plate (`Config.VehicleDefaults`).
* `GiveVehicle(target, model, opts)` — Gives vehicle to player (`opts { plate?, garage?, type?, keys? }`, automatic key giving enabled by default).
* `HasVehicle(target, model)` — Checks vehicle ownership.
* `GetVehicleOwner(plate)` — Returns unique identifier of owner (`citizenid`, `identifier`, `charid`, or `user_id`).
* `GetPlayerVehicles(target)` — Lists player owned vehicles via the detected garage or SQL backend.
* `TransferVehicleOwnership(plate, fromOwner, toOwner, toSrc)` — Safely transfers vehicle ownership across ESX, QBCore/Qbox, vRP/Creative, `ox_core`, and `ND_Core`.
* `GiveVehicleKeys(target, plate)` · `RemoveVehicleKeys(target, plate)` — Grants or revokes vehicle keys (`ai-core`, `qbx_vehiclekeys`, `qb-vehiclekeys`, `qs-vehiclekeys`, `Renewed-Vehiclekeys`, `dusa_vehiclekeys`, `wasabi_carlock`, `mk_vehiclekeys`, `vehicles_keys`, `mono_carkeys`, `nation-garages`, `framezero_garage`, vRP).
> `target` = online source **or** character id.

### Housing & Jail (Server) 🏠🔒
* `GetOwnedProperties(src)` · `HasPropertyAccess(src, propId)` — Unified property ownership & access check (`framezero_housing`, `mirtin_homes`, `ps-housing`, `qbx_properties`, `qb-houses`, `qs-housing`, `bcs_housing`, `loaf_housing`, `nolag_properties`, `beta_housing`, `bs-houses`).
* `CanJail()` · `JailPlayer(target, minutes, reason, officer)` — Unified jail dispatch (`ai-core`, `qbx_prison`, `qb-prison`, `xt-prison`, `p_policejob`, `pickle_prisons`, `tk_jail`, `esx_tk_jail`, `qb-policejob`, `ps-policejob`, `esx_jail`, `esx-qalle-jail`, `rcore_prison`).

### Interface
`Notify(src, kind, message, duration)` · `Prompt(src, title, placeholder)` (returns text or nil) ·
`Request(src, message, timeoutSeconds)` (Yes/No → bool) · `Revive(src, health)`
> `kind`: `success` · `error` · `warning` · `info` (also accepts `sucesso`/`erro`/`aviso`...).

### Phone 📱
`GetPhoneNumber(src)` · `GetSourceByPhoneNumber(number)` · `IsInCall(src)` · `SendMail(target, { subject, message, sender })` ·
`SendMessage(target, message, sender)` (SMS) · `SendPhoneLocation(target, x, y, opts)` · `PhoneNotify(src, { app, title, content })` · `EmergencyPhoneAlert(src, { title, content })`
> `target` = source **or** number. Supports `framezero_smartphone`, `lb-phone`, `sd-phone`, `qb-phone`, `smartphone`, `qs-smartphone`, `gksphone`, `npwd`, `yseries`, `roadphone`, `okokPhone`, `high-phone`, `ak47_phone`, `apex_phone`, etc.

### Phone Apps (client) 📲
Register your app on every phone the server runs, with one call:
```lua
framezero.RegisterPhoneApp("auto", {
    id = "my_app", name = "My App", description = "What it does",
    uiPath = "web/index.html", iconPath = "web/icon.svg",
    defaultApp = true, game = false, size = 1200, landscape = false,
})
```
* `RegisterPhoneApp(phone, spec)` — `"auto"` registers on every started phone; a name (e.g. `"lb-phone"`) registers on that one only. If the phone starts or restarts later, the app is registered again by itself. `spec.overrides = { ["lb-phone"] = { size = 6000 } }` changes the spec for a single phone. `spec.onRegistered(phone, phoneResource)` runs after every successful registration (also when the phone restarts).
* `UnregisterPhoneApp(phone, appId)` · `SendPhoneAppMessage(appId, payload)` · `PhoneAppNotify(appId, title, text)` (notification banner, returns `true` if a phone showed it) · `SetPhoneOpen(bool)` · `OpenPhone()` · `ClosePhone()` · `IsPhoneOpen()` · `OpenPhoneApp(appId, link)` · `GetActivePhone()` · `IsPhoneStarted(phone)` · `GetStartedPhones()`
* `RegisterPhoneAdapter(name, def)` — teaches the bridge a phone it does not know. Example in `custom/client.lua` (never overwritten by updates); every app using `"auto"` shows up on it with no change.
> Ready out of the box: **FrameZero** (`framezero_smartphone`, `framezero_tablet`) · **LB** (`lb-phone`, `lb-tablet`) · **SD / Samuels Development** (`sd-phone`, `sd-tablet`) · `smartphone` (Jester) · `yseries` / `yflip-phone` · `gksphone` · `qs-smartphone` / `qs-smartphone-pro`.
> Ported from official docs, **not tested on a server**: `gfx-phone` · `suty-phone` · `sky_phone` · `oph3z-phone` (the last has no message/notify channel). Not supported by client registration: `sd-computers` (Samuels Development), Pulse, aw_phone (server-only registration; use `RegisterComputerApp` on the server for `sd-computers` / `framezero_computer`), piotreq_phone, JPResources, CodeM mPhone, Apex, OXLYN (no public docs) — add client adapters with `RegisterPhoneAdapter` in `custom/client.lua`.

### Computers, Tablets, Smartwatch & AirPods 💻⌚🎧
* **Computers (`framezero_computer` · `sd-computers`):**
  * **Server:** `GetActiveComputer()` · `IsComputerStarted()` · `RegisterComputerApp(spec)` · `UnregisterComputerApp(appId)` · `SendComputerAppMessage(target, appId, action, data)` · `NotifyComputerApp(target, appId, { title, body, data })` · `SetComputerAppBadge(target, appId, count)` · `OpenComputerApp(src, appId, props)` · `CloseComputerApp(src, appId)` · `OpenComputer(src, id, opts)` · `CloseComputer(target, message)` · `GetComputerSession(src)` · `GetComputers()` · `SendComputerMail(mailData)`
  * **Client:** `GetActiveComputer()` · `IsComputerStarted()` · `IsComputerOpen()` · `OpenComputer(id)` · `CloseComputer()` · `SendComputerAppMessage(appId, action, data)` · `IsComputerAppOpen(appId)`
* **Tablets (`framezero_tablet` · `lb-tablet` · `sd-tablet`):**
  * **Server:** `GetActiveTablet()` · `NotifyTablet(src, { app, title, message })` · `AddTabletDispatch(data)`
  * **Client:** `GetActiveTablet()` · `IsTabletOpen()` · `OpenTablet()` · `CloseTablet()` · `OpenTabletApp(appId, link)`
* **Smartwatch (`framezero_smartwatch`):**
  * **Server:** `GetActiveSmartwatch()` · `NotifySmartwatch(src, { title, message, silent })` · `GetSmartwatchVitals(src)` · `UseSmartwatch(src, item)`
  * **Client:** `GetActiveSmartwatch()` · `NotifySmartwatch(title, message, silent)` · `OpenSmartwatch()` · `CloseSmartwatch()` · `IsSmartwatchOpen()` · `GetSmartwatchVitals()`
* **AirPods (`framezero_airpods`):**
  * **Server:** `GetActiveAirpods()` · `IsWearingAirpods(src)` · `GetAirpodsState(src)` · `SetAirpodsState(src, modelKind, equipped)` · `UseAirpods(src, kind)`
  * **Client:** `GetActiveAirpods()` · `IsWearingAirpods()` · `GetAirpodsKind()` · `GetAirpodsState()` · `OpenAirpodsUI()` · `CloseAirpodsUI()` · `ToggleAirpods(modelKind, forceEquipped)` · `SetAirpodsNoiseControl(mode)`


### Police Dispatch & Doorlock 🚨
* `Dispatch(data)` — Triggers a police alert with auto-detection (`code`, `title`, `message`, `coords`, `jobs`, `blipText`, `time`).
* `SetDoorState(doorId, locked, options)` — Locks/unlocks doors on the server (`ox_doorlock`, `qb-doorlock`, `nui-doorlock`, `cd_doorlock`, `doors_creator`).

### Logs & Webhooks (Discord / Loki) 📋
* `LogDiscord(title, message, options)` — Batched Discord logging with rate-limit protection or immediate delivery (`options.immediate = true`).

### Anticheat Compatibility (Server) 🛡️
Prevents false bans by registering legitimate server-side actions:
`Anticheat.Teleport(src)` · `Anticheat.PedModel(src, model)` · `Anticheat.Entity(entity, model)` · `Anticheat.Weapon(src, hash, given)` · `Anticheat.Heal(src)` · `Anticheat.HasBypass(src)` · `Anticheat.Ban(src, reason)` · `Anticheat.Kick(src, reason)`

### Callbacks & Database
`RegisterCallback(name, fn)` · `AwaitClient(src, name, timeout, ...)` · `DB` · `Info()`

---

## 🖥️ Client API

### Minigames & Hacking 🎮
Unified execution across 30+ popular FiveM minigames. Supports both synchronous (coroutine wait) and callback styles:
```lua
-- Synchronous:
local success = framezero.Minigame("ps-circle", 2, 10)

-- Or callback:
framezero.Minigame("rm-typinggame", function(success)
    print("Result:", success)
end)
```
* **ps-ui**: `ps-circle`, `ps-maze`, `ps-varhack`, `ps-thermite`, `ps-scrambler`
* **rm_minigames**: `rm-typinggame`, `rm-timedlockpick`, `rm-timedaction`, `rm-quicktimeevent`, `rm-combinationlock`, `rm-buttonmashing`, `rm-angledlockpick`, `rm-fingerprint`, `rm-circleClick`, `rm-hotwirehack`, `rm-hackerminigame`, `rm-safecrack`
* **bl_ui**: `bl-circlesum`, `bl-digitdazzle`, `bl-lightsout`, `bl-minesweeper`, `bl-pathfind`, `bl-printlock`, `bl-untangle`, `bl-wavematch`, `bl-wordwiz`
* **glitch-minigames**: `gl-firewall-pulse`, `gl-backdoor-sequence`, `gl-circuit-rhythm`, `gl-surge-override`, `gl-circuit-breaker`, `gl-data-crack`, `gl-brute-force`, `gl-var-hack`
* **Others**: `ox-skillcheck`, `memorygame-thermite`, `ran-memorycard`, `ran-openterminal`, `hacking-opengame`, `howdy-begin`, `sn-memorygame`, `sn-skillcheck`, `sn-thermite`, `sn-keypad`, `sn-colorpicker`

### Police Dispatch & Doorlock 🚨
* `Dispatch(data)` — Sends dispatch notifications from client (`cd_dispatch`, `ps-dispatch`, `qs-dispatch`, `linden_outlawalert` or framework fallback with sound & blip).
* `SetDoorState(doorId, locked, options)` — Updates door state from client.

### Safe Streaming & Smart Peds 🧍
* `AwaitLoad(checkFn, errorMsg, timeoutMs)` — Safely awaits conditions with timeouts to prevent hanging threads.
* `LoadModel(model, timeoutMs)` · `LoadAnim(dict, timeoutMs)` · `LoadPtfx(asset, timeoutMs)` — Load models, animation dictionaries, and particle effects with validation.
* `GetItemImage(item)` — Returns the `nui://` URL for an item's image based on the active inventory.
* `CreatePed(data)` — Spawns a ped with scenario, freeze, invincibility, and cleanup on resource stop.
* `CreatePedAtPoint(data)` — **Proximity-based smart spawner**: automatically creates the NPC when the player is within range (`distance`) and despawns when leaving, saving memory and FPS.

### Vehicle Keys & Locks (Client) 🔑
* `GiveVehicleKeys(plate)` — Grants vehicle keys locally on client.
* `RemoveVehicleKeys(plate)` — Removes vehicle keys locally on client.
* `HasVehicleKeys(plate)` — Checks if player has keys for the plate locally.
* `LockVehicle(veh, locked)` — Locks or unlocks a vehicle entity across supported key systems and fallback natives.

### Interface & Player State
`Notify(kind, message, duration)` · `Progress(label, duration, opts)` (returns `true` if it completed;
opts `{ canCancel, disableControls, disableMove, disableCar }`) · `ShowText(text)` · `HideText()` ·
`CloseInventory()` (closes any open inventory UI) · `IsRestrained()` · `IsPlayerDead()` · `GetJob()` · `GetNeeds()`

### Anticheat Compatibility (Client) 🛡️
Informs the active anticheat before executing minigames, cutscenes, or stealth actions:
`Anticheat.Teleport()` · `Anticheat.SetInvincible(on)` · `Anticheat.SetVisible(visible)` · `Anticheat.SetSpectating(on)` · `Anticheat.PedModel(model)` · `Anticheat.Spawn(kind, model)` · `Anticheat.Camera(cam)` · `Anticheat.CameraDestroyed(cam)` · `Anticheat.Weapon(hash, given)` · `Anticheat.Heal()` · `Anticheat.Revive()` · `Anticheat.ReleaseAll()`

### Target
`AddSphere(id, coords, radius, options)` · `AddModel(id, models, options)` · `RemoveTarget(id)`

Each `option`: `{ label, icon?, distance?, onSelect = function(entity) end, canInteract? = function(entity) end }`.
Works with **ox_target**, **qb-target**, your **own** target (see custom) or fallback to on-screen text + the **E** key.

### Callbacks & Player
`TriggerCallback(name, timeoutMs, ...)` · `RegisterCallback(name, fn)` · `OnPlayerLoaded(cb)` · `IsLoaded()` · `GetGender()` · `Info()`

---

## 🧱 Slots, metadata and extra target (1.7.0)

**Server:** `SupportsMetadata()` · `GetSlots(src)` → `{ slot, name, amount, metadata, durability }` · `AddItemToSlot(src, item, amount, metadata, slot, durability)` · `RemoveItemFromSlot(src, item, amount, slot)` · `SetSlotMetadata(src, slot, metadata)` · `OpenStash(src, id, weightKg, slots, webhook)` · `VaryNeeds(src, hunger, thirst)` (positive = hungrier) · `GetItemList()` · `GetInventoryName()`

**Client:** `SetInventoryBusy(bool)` · `AddTargetZone(id, coords, radius, options, distance)` · `RemoveTargetZone(id)` · `AddTargetPlayer(id, option)` · `RemoveTargetPlayer(id)` · `AddTargetEntity(entity, options)` · `RemoveTargetEntity(entity)` · `GetTargetName()`

Slot functions work with `ox_inventory`, `qb-inventory`/`ps-inventory`, `qs-inventory`, `codem-inventory`, `core_inventory`, `ak47_inventory`, `tnet_inventory`, `tgiann-inventory` and `jaksam_inventory`. The default ESX, vRP and standalone inventories and `snt-inventory` have no per-item metadata support here. These adapters are not yet tested in game.

---

## 🚀 New modules and utilities

* **Fuel (client):** `GetFuel(veh)` · `SetFuel(veh, amount)` · `GetFuelName()` (`ox_fuel`, `cdn-fuel`, `ps-fuel`, `qs-fuelstations`, `frkn-fuelstationv4`, `LegacyFuel`, `lc_fuel`, `Renewed-Fuel`, `ti_fuel`, `ND_Fuel`, `lj-fuel`, `rcore_fuel`, `okokGasStation` + statebag/native fallback).
* **Vehicle properties and deformation (client):** `GetVehicleProps(veh)` · `SetVehicleProps(veh, props)` · `SaveVehicleDeformation(veh)` · `ApplyVehicleDeformation(veh, deformation)`.
* **Appearance / Clothing:** `GetAppearance(target)` · `SetAppearance(data, ped)` · `SaveAppearance(src, data)` (`illenium-appearance`, `fivem-appearance`, `esx_skin`, `qb-clothing`, `rcore_clothing`, `tgiann-clothing`, `dirk_charCreator`).
* **Weather / Time:** Server `SetWeather(type, transition)` · `SetTime(h, m)` · `SetTimeFreeze(bool)` | Client `SetWeatherSync(bool)` · `SetLocalWeather(type)` · `SetLocalTime(h, m)` (`av_weather`, `cd_easytime`, `qb-weathersync`, `Renewed-Weathersync`, `vSync`).
* **Medical / Ambulance:** `Heal(src, amount)` · `MedicalRevive(src)` · `OnPlayerDeath(cb)` · `OnPlayerRevive(cb)` (`qbx_medical`, `wasabi_ambulance`, `qb-ambulancejob`, `esx_ambulancejob` + fallback).
* **Server-authoritative shops & items:** `RegisterShop(id, def)` · `OpenShop(src, id)` · `BuyFromShop(src, shopId, item, count, account)` · `RegisterItems(items)` (generates `generated/ox_items.lua`, `generated/qb_items.lua` and `generated/esx_items.sql`).
* **Extra UI (client):** `ShowTextUI(text, opts)` · `HideTextUI()` · `ContextMenu(data)` · `InputDialog(title, rows, opts)` · `AlertDialog(data)` (`ox_lib`, `jg-textui`, `okokTextUI`, `cd_drawtextui`, `lation_ui`, `qb-menu`, `qb-input`, `envi-interact`).
* **Security & DX:** `DistanceCheck(src, coords, maxDistance, origin)` · `RequireVersion(minVer)` · `OnSettings(keys, cb, opts)` · `SetSetting(key, val)` · `Require(moduleName)` · `Utils` (`FormatCurrency`, `CdnUrl`, `GetGridCell`, `GetNearbyCells`, `CreateCache`, `WithLock`).
* **World / Dev tools (client):** `AddBlipForCoords/Entity/Radius/Area` · `RemoveBlip` · `Raycast` · `PlaceObject` · `CreateDuiSurface` | `EditGizmo` (`object_gizmo` or keyboard) · `StartZoneCreator` (`/fzzone` command with `Config.Debug`) · `SpawnShell` · `EnterShell` · `RemoveShell`.
* **Extra anticheat (client):** `Anticheat.Explosion(type)` · `Anticheat.Particle(dict, name)`.
* **Diagnostics & types:** `fzstatus` command (console or ACE `command.fzstatus`), `fzselftest` (module self-test) and `types.lua` for LuaLS autocomplete in VS Code.
* **Voice, Emotes, 3D Sound & Radial:** `SetCallChannel` · `SetRadioChannel` · `GetVoiceRange` · `SetVoiceMute` (`pma-voice`, `saltychat`, `mumble-voip`) | `PlayEmote` · `CancelEmote` (`rpemotes`, `dpemotes`, `scully_emotemenu`) | `PlaySound3D` · `PlaySoundWithin` (`xsound`, `interact-sound`) | `AddRadialItem` · `RemoveRadialItem` (`ox_lib`, `qb-radialmenu`).
* **Extra helpers, Hooks & Cooldown:** `GetCamDirection` · `GetClosestEntity` · `GetClosestVehiclesInfo` · `ShowScaleformMessage` · `PlayCutscene` · `GetPedHeadshot` · `DrawKeyHints` · `CopyToClipboard` | `Hooks` (`Register`/`Run`) | `Cooldown` (`Set`/`GetRemaining`/`IsActive`/`Clear`).
* **Progression & preferences:** `GetCoins`/`AddCoins`/`RemoveCoins` · `GetXP`/`GetLevel`/`AddXP` · `GetPref`/`SetPref`/`DeletePref` (KVP on the client; on the server they are saved to `framezero_coins`, `framezero_xp`, `framezero_prefs` and `framezero_daily`, created automatically, controlled by `Config.Persistence`; without a database they stay in memory).
* **Migrations & persistence:** `ApplyMigration` · `RegisterMigration` (idempotent, recorded in `framezero_migrations`) · `FlushProgression` · `IsProgressionPersistent`. `fzselftest` checks the database.
* **Groups:** `GetPlayerGroup` · `GetGroupMembers` · `IsGroupLeader` · `NotifyGroup` · `TriggerGroupEvent` · `SetGroupJobStatus` (`slrn_groups`, `ps-playergroups`, `qb-phone` Renewed; with none of them each player is a group). Config: `Config.Groups`.
* **Timer bars & NPC dialogue (client):** `SetTimerBar` · `RemoveTimerBar` · `ClearTimerBars` | `OpenDialogue` · `CloseDialogue` (close-up camera + the active menu provider).
* **Cleanup, close-up, daily/payout, logger & cron:** `TrackEntity` · `TrackBlip` · `ReleaseCleanup` | `StartCloseup` · `StopCloseup` | `CanClaimDaily` · `MarkDailyClaimed` · `GivePayout` | `LogFivemanage` · `LogDatadog` · `LogLoki` | `Cron.Every` · `Cron.At` · `Cron.Cancel`.
* **Extra adapters:** dispatches `codem-dispatchv2`, `dusa_dispatch`, `emergencydispatch`, `l2s-dispatch`, `piotreq_gpt`; inventories `codem-inventoryv2`, `hex_4_inventory`, `jpr-inventory`; interaction `lation_interact`; phone `jpr-phonesystem`.
* **Licenses, BossMenu, Attach, Loot & extra frameworks:** `HasLicense` · `AddLicense` · `RemoveLicense` (`esx_license`, QB/Qbox `metadata.licences`, vRP) | `OpenBossMenu` (`esx_society`, `qb-management`, `qbx_management`, `okokBossMenu`, `codem-bossmenu`, `vms_bossmenu`) | `AttachProp` · `DetachProp` · `ClearAttachedProps` | `RollLoot` | extra frameworks `kora_core`, `whip_core` and `nfw`.
* **Override/blacklist convars:** `setr framezero_bridge:provider:<side>:<kind>:force <name>`, `...:disabled <a,b>` and `setr framezero_bridge:<resource>:debug true`.

---

## 📤 Exports

Besides `import.lua`, every public API function is also a **direct export**. Lua, JavaScript and C# scripts can call the bridge without importing anything:

```lua
exports.framezero_bridge:AddItem(source, "water", 2)   -- server
exports.framezero_bridge:Notify("success", "Done!")    -- client
local version = exports.framezero_bridge:GetVersion()
```

```js
exports.framezero_bridge.AddItem(source, "water", 2);
```

* `GetFramezero()` returns the whole API object (this is what `import.lua` uses) and `IsReady()` tells whether the bridge finished detecting the framework.
* Every function listed in **Server API** is exported on the server, and every function in **Client API** on the client, under its own name.
* Functions inside namespaces are exported as `NamespaceFunction`: `CronEvery` · `CronAt` · `CronCancel` · `HooksRegister` · `HooksRun` · `CooldownSet` · `CooldownGetRemaining` · `CooldownIsActive` · `CooldownClear` · `UtilsFormatCurrency` · `UtilsCdnUrl` · `UtilsGetGridCell` · `UtilsGetNearbyCells` · `UtilsCreateCache` · `UtilsIsLocked` · `UtilsWithLock`.
* The calling resource is the invoker, so `Config.AllowedResources` keeps protecting money, items, jobs, SQL and the other sensitive calls. Overrides made in `custom/` through `framezero.Custom` also apply to exports.

---

## 🧾 More API functions

**Server**
* **Players:** `GetPlayerByIdentifier(id)` (alias of `GetSource`) · `GetPlayerName(src)` (alias of `GetName`) · `NotifyServer(...)` (alias of `Notify`) · `GetLocale()` · `GetVersion()`.
* **Money:** `TransferMoney(from, to, amount, reason, fee)` · `GetAccountHistory(ref, query)` → `{ rows = { { id, amount, balance, reason, actor, at } }, next }` (newest first) · `GetSharedMoney(kind, id, account)` · `AddSharedMoney(kind, id, amount, reason, account)` · `RemoveSharedMoney(kind, id, amount, reason, account)` (`kind` is `"job"` for the job society).
* **Inventory:** `GetSlot(src, slot)` · `SetItemMetadata(src, slot, metadata)` · `CanCarryItems(src, { { name, count, metadata } })` (checks weight and space of all items together) · `SaveInventory(src, cb)` · `SetMaxWeight(src, grams)` · `ClearInventory(src)`.
* **Jobs:** `GetJobs(src)` → `{ { name, label, grade, gradeLabel, onDuty } }` (the first is the current one) · `GetOnDutyCount(jobName)`.
* **Item counts (ai-core):** `ReportsItemCounts()` · `OnItemCount(handler)`.
* **Phone:** `HasPhone(src)` · `GetPhoneContacts(src)` · `IsPhoneFlightMode(src)` · `PhoneNotifyEveryone(data, save)`.
* **Security:** `RateLimit(src, key, limit, windowMs)` → `true` while the player is within the limit.

**Client**
* `StartHack(...)` (alias of `Minigame`) · `AddBlipForCoords` · `AddBlipForEntity` · `AddBlipForRadius` · `AddBlipForArea` · `StopSound3D(id)` · `GetPhoneAppsDebug()` · `GetLocale()` · `GetVersion()`.

---

## 🧰 Supported systems (auto-detected)

| Type | Options |
|---|---|
| **Framework** | ESX · QBCore · Qbox · ai-core · vRP · vRPex · Creative · Enchanted · tnet · ND_Core · ox_core · standalone |
| **Inventory & Stashes** | ox_inventory · core_inventory · one_inventory · ai-inventory · tgiann-inventory · jaksam_inventory · origen_inventory · qs-inventory · qs-inventory-pro · snt-inventory · snt-inventory-pro · tnet_inventory · codem-inventory · core_inventory · ak47_inventory · ak47_qb_inventory · ps-inventory · lj-inventory · corex-inventory · mInventory · bs-inventory · qb-inventory · (framework's) |
| **Garages & Vehicle Keys** | framezero_garage · nation-garages · zloma_garages · qs-advancedgarages · jg-advancedgarages · cd_garage · loaf_garage · okokGarage · op-garages · codem-garage · qb-garages · esx_garage · nn_garages · qbx_vehicles · vms_garagesv2 · RxGarages · mGarage · bs-garages · tgiann-realparking · `ai-core` · `qb-vehiclekeys` · `qbx_vehiclekeys` · `qs-vehiclekeys` · `Renewed-Vehiclekeys` · `dusa_vehiclekeys` · `wasabi_carlock` · `mk_vehiclekeys` · `vehicles_keys` · `mono_carkeys` · vRP |
| **Banking, Societies & Billing** | framezero_banking · wasabi_banking · omes_banking · prism_banking · pefcl · wow_banking · nn_banking · tgg-banking · okokBanking · Renewed-Banking · qb-banking · fd_banking · snipe-banking · qbx_management · qb-management · esx_addonaccount · esx_banking · codem-billingv2 · RxBilling · mBill · bs-bill · vRP/Creative |
| **Housing & Jail** | framezero_housing · mirtin_homes · ps-housing · qbx_properties · qb-houses · qs-housing · bcs_housing · loaf_housing · nolag_properties · beta_housing · bs-houses · qbx_prison · qb-prison · heyy_mdt · xt-prison · p_policejob · pickle_prisons · tk_jail · rcore_prison |
| **Notification** | ox_lib · okokNotify · mythic_notify · wasabi_notify · brutal_notify · codem-notification · vms_notifyv2 · lation_ui · t-notify · 17mov_Hud · gs-notify · core_notify · RxNotify · JustNotify · (framework's) |
| **Target** | ox_target · qb-target · qtarget · custom · none |
| **Progress** | ox_lib · framezero |
| **Anticheat** | FeloxAC · FiveGuard · FIREAC · Mengazo Shield · ElectronAC · WaveShield · Raven AC (Safe Events, VerifyToken & temporary bypasses) · none |
| **Phone & Tablet** | framezero_smartphone · framezero_tablet · lb-phone · lb-tablet · sd-phone · sd-tablet · apex_phone · ak47_phone · suty-phone · qb-phone · smartphone · qs-smartphone · qs-smartphone-pro · gksphone · npwd · yseries · yflip-phone · roadphone · okokPhone · high-phone · gfx-phone · sky_phone · oph3z-phone |
| **Computers** | framezero_computer · sd-computers (server-side desktop apps + client controls) |
| **Wearables & Audio** | framezero_smartwatch · framezero_airpods |
| **Dispatch** | cd_dispatch · ps-dispatch · qs-dispatch · linden_outlawalert · rcore_dispatch · origen_police · tk_dispatch · core_dispatch · dots-dispatch · sd_dispatch · nn_dispatch · kq_link · framezero_tablet · lb-tablet · sd-tablet · framework fallback |
| **Doorlock** | ox_doorlock · qb-doorlock · nui-doorlock · cd_doorlock · doors_creator |
| **Minigames** | ps-ui · bl_ui (9 games) · rm_minigames (12 games) · glitch-minigames (8 games) · ox-skillcheck · memorygame · sn-hacking · ran · howdy |

---

## ⚙️ Configuration (`config/shared.lua`)

Everything is `"auto"` by default. Main options:

```lua
Config.Locale    = "pt-br"   -- pt-br · en · es · fr · de · it · ru · pl · tr · nl · zh-cn
Config.Debug     = false     -- shows in the console which adapter handled each call
Config.Framework = "auto"    -- force: aicore · esx · qbcore · qbox · vrp · tnet · ndcore · oxcore · standalone
Config.Inventory = "auto"
Config.Vehicles  = "auto"
Config.Notify    = "auto"
Config.Target    = "auto"
Config.Progress  = "auto"
Config.Dispatch  = "auto"
Config.Doorlock  = "auto"
Config.Anticheat = "auto"    -- auto · feloxac · fiveguard · none
Config.Phone       = "auto"
Config.PhoneSender = "FrameZero"
Config.Tablet      = "auto"
Config.Computer    = "auto"
Config.Smartwatch  = "auto"
Config.Airpods     = "auto"

-- Webhook & Audit Logging
Config.Logger = {
    discord = {
        webhook       = "",
        name          = "FrameZero Logs",
        avatar        = "",
        color         = 3447003,
        flushInterval = 15,
    }
}

-- Security & API Limits
Config.CallbackRateLimit = 20       -- max client -> server callbacks/s per player
Config.MaxMoneyPerCall   = 10000000 -- monetary limit per call
Config.MaxItemPerCall    = 10000    -- item count limit per call
Config.AllowedResources  = nil      -- resource whitelist (nil = open)
Config.DoorlockClientJobs = {}      -- jobs allowed to use the door net event (empty = event off)
Config.Vrp.BossGroups    = {}       -- vRP groups that count as boss (exact names)
```

## 🛠️ Commands, convars and database

**Console commands**

| Command | Where | What it does |
|---|---|---|
| `fzstatus` | server console or in-game admin (ACE `command.fzstatus`) | Prints version, framework (and vRP flavor), inventory, vehicles, notify, phone, tablet, computer, dispatch, doorlock, appearance, weather, medical, locale and debug state. |
| `fzselftest` | server console or in-game admin (ACE `command.fzselftest`) | Tests Ready, Framework, Utils, CompareVersions, GetPlayers, Info, RateLimit, the database, the migrations and the groups provider, and prints PASS/FAIL. |
| `/fzzone` | client, only when `Config.Debug = true` | Starts the zone creator: `E` adds a point, `Backspace` undoes, `Enter` finishes (at least 3 points), `X` cancels. The result is copied to the clipboard. |

**Convars** (`server.cfg`)

| Convar | Use |
|---|---|
| `framezero_locale` | Overrides `Config.Locale` at runtime. |
| `framezero_anticheat` | Anticheat to use when `Config.Anticheat` is not set (`auto`, `feloxac`, `fiveguard`, `none`). |
| `framezero_bridge:debug` | `true` turns debug on for every resource. |
| `framezero_bridge:<resource>:debug` | `true` or `false` turns debug on or off for one resource. |
| `framezero_bridge:provider:<side>:<kind>:force` | Forces a provider (`<side>` = `server` or `client`; also `framezero_bridge:provider:<kind>:force` for both). |
| `framezero_bridge:provider:<side>:<kind>:disabled` | Comma-separated list of providers to ignore. |
| `framezero_fivemanage_key` | API key for `LogFivemanage`. |
| `framezero_datadog_key` · `framezero_datadog_site` | API key and site (default `datadoghq.com`) for `LogDatadog`. |
| `framezero_loki_url` | Base URL of Loki for `LogLoki`. |

**Database tables** (created automatically when a database driver is running: `oxmysql`, `mysql-async` or `ghmattimysql`)

| Table | Content |
|---|---|
| `framezero_migrations` | Which migrations were already applied (`name`, `applied_at`). |
| `framezero_coins` | Coins per character (`owner`, `amount`). |
| `framezero_xp` | XP per character and skill (`owner`, `skill`, `xp`). |
| `framezero_prefs` | Server-side preferences per character (`owner`, `pref_key`, `pref_value` as JSON). |
| `framezero_daily` | Daily claims (`owner`, `claim_key`, `claimed_at`). |
| `framezero_ledger` | Statement of transfers and shared money (`owner_type`, `owner_id`, `account`, `amount`, `balance`, `reason`, `actor`, `at`). Old rows are deleted after `Config.Ledger.keepDays` days. |

`owner` is the character id returned by `GetPlayerId`. Without a database, or with `Config.Persistence.Enabled = false`, coins, XP, preferences and daily claims stay in memory like before. Your own scripts can create tables safely with `ApplyMigration(name, statements)`.

---

## 🗂️ Project structure

```
framezero_bridge/
├── fxmanifest.lua
├── import.lua            -- shared_script "@framezero_bridge/import.lua"
├── types.lua             -- LuaLS annotations (autocomplete in VS Code)
├── config/shared.lua     -- all settings
├── custom/               -- your overrides, never replaced by updates
├── locales/              -- pt-br · en · es · fr · de · it · ru · pl · tr · nl · zh-cn
├── shared/               -- core, utils, hooks and cooldown
├── server/               -- api, core modules, frameworks, inventory, vehicles, phone, dispatch, doorlock, anticheat
├── client/               -- api, core modules, frameworks, vehicles, phone, dispatch, doorlock, minigames, streaming, anticheat
└── web/                  -- NUI used by the native interface
```

---

## 🧱 Modified base? Use `custom/`

Files under `custom/` are **never overwritten** by bridge updates.

**Override any API function** (`custom/server.lua` or `custom/client.lua`):

```lua
framezero.Custom.GiveVehicle = function(target, model, opts)
    local id = framezero.API.GetPlayerId(target) or tostring(target)
    exports["my_garage"]:AddVehicle(id, model, opts and opts.plate)
    return opts and opts.plate
end
```

## 📄 License

© PIERCER / FrameZero. All rights reserved.

<div align="center">

**FrameZero Development** · Developer: **PIERCER**

[Tebex](https://framezero.store/) · [Discord](https://discord.gg/framezerodevelopment) · [GitHub](https://github.com/PIERCER13) · [YouTube](https://www.youtube.com/@framezerodevelopment) · [Instagram](https://www.instagram.com/framezerodevelopment) · [TikTok](https://www.tiktok.com/@framezerodevelopment)

</div>
