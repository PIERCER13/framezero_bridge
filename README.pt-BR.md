<div align="center">

# 🌉 FrameZero Bridge

**Uma camada única entre os scripts FrameZero e o seu servidor.**

Escreva o script uma vez e ele roda em **ESX, QBCore, Qbox, vRP, vRPex, Creative** e mais — a bridge
detecta automaticamente o framework, inventário, garagem, sistema de notificação, target, celular, dispatch e doorlock ativos.

![FiveM](https://img.shields.io/badge/FiveM-resource-F40552?style=for-the-badge)
![Frameworks](https://img.shields.io/badge/ESX%20%C2%B7%20QBCore%20%C2%B7%20Qbox%20%C2%B7%20vRP%20%C2%B7%20Creative-2b2b2b?style=for-the-badge)
![Lua](https://img.shields.io/badge/Lua-5.4-000080?style=for-the-badge&logo=lua&logoColor=white)
[![Discord](https://img.shields.io/badge/Discord-join-5865F2?style=for-the-badge&logo=discord&logoColor=white)](https://discord.gg/framezerodevelopment)

[![Read in English](https://img.shields.io/badge/Read%20in%20English-5865F2?style=for-the-badge&logo=googletranslate&logoColor=white)](README.md)

</div>

---

## 🎯 Para que serve

Cada script da FrameZero conversa com o seu servidor através de **uma** API, em vez de cada um reinventar suporte
a cada framework, inventário e sistema de notificação. Você instala a bridge uma vez; os scripts usam apenas a
global `framezero`. Na maioria dos servidores não há **nada para configurar** — tudo no `config/shared.lua` fica como `"auto"`.

> Autor: **piercer** · Versão atual: **1.9.0**

## 🚀 Instalação

1. Coloque a pasta `framezero_bridge` em `resources/`.
2. No seu `server.cfg`, inicie a bridge **antes** dos scripts que dependem dela:
   ```cfg
   ensure framezero_bridge
   ensure seu_script_framezero
   ```
3. Na maioria dos servidores **nada mais é necessário** — tudo no `config/shared.lua` já vem em `"auto"`. Só mexa para
   forçar alguma opção específica ou caso utilize uma base fortemente modificada.

## 🧩 Usando nos seus scripts

No `fxmanifest.lua` do seu script, importe a bridge:

```lua
shared_script "@framezero_bridge/import.lua"
```

A global `framezero` fica disponível no **servidor** e no **cliente**:

```lua
-- Servidor
framezero.Notify(source, "success", "Pronto!")
framezero.AddItem(source, "water", 2)
framezero.Dispatch({ code = "10-90", title = "Assalto a Loja", coords = vec3(100, 200, 30) })

-- Cliente
if framezero.Minigame("ps-circle", 2, 10) then
    framezero.Notify("success", "Hacking concluído!")
end
```

Se o seu script executa no momento do boot do servidor, aguarde a bridge concluir a detecção (dentro de uma thread):

```lua
CreateThread(function()
    framezero.WaitReady()          -- opcional: timeout em ms (padrão 15000)
    -- ... seu código ...
end)
```

## 🖧 API de Servidor

### Jogador
| Função | Retorno |
|---|---|
| `GetPlayerId(src)` | id do personagem (identifier/citizenid/passaporte), string |
| `GetSource(id)` | source online a partir do id |
| `GetPlayers()` | lista de sources online |
| `GetName(src)` | nome do personagem |
| `GetGender(src)` | `"Male"` ou `"Female"` |
| `IsPlayerDead(src)` | `bool` (se o jogador está morto/em coma) |
| `HasPermission(src, perm)` | `bool` (grupo/job/ACE, conforme o framework) |
| `GetJob(src)` | `{ name, label, grade, gradeLabel, onDuty }` |
| `SetDuty(src, onDuty)` | `bool` (altera status de serviço do jogador) |
| `IsBoss(src, jobName)` | `bool` (verifica cargo de liderança/chefe no job) |
| `SetJob(target, job, grade)` / `RemoveJob(target, job)` | define ou remove o emprego do personagem |
| `GetJobDefinition(jobName)` / `GetAllJobs()` / `GetJobMembers(jobName)` | definição de cargos/graus e lista de membros |
| `GetGang(src)` / `HasGang(src, gang, minGrade)` | consulta dados e vínculo de facção/gangue |
| `GetNeeds(src)` | `{ hunger, thirst, stress? }` |
| `OnPlayerLoaded(cb)` / `OnPlayerUnloaded(cb)` | registra callback `(src, id)` |

### Dinheiro, Banco Pessoal, Faturas & Sociedades 💼
* **Dinheiro do Framework (`account`: `"cash"` padrão · `"bank"` · `"dirty"`):**
  `GetMoney(src, account)` · `AddMoney(src, amount, account)` · `RemoveMoney(src, amount, account)`
* **Recursos Bancários Pessoais (com fallback na conta `"bank"` do framework):**
  `GetBankBalance(src)` · `AddBankMoney(src, amount, reason)` · `RemoveBankMoney(src, amount, reason)`
  *(suporta `framezero_banking`, `wasabi_banking`, `omes_banking`, `prism_banking`, `tgg-banking`, `okokBanking`, `Renewed-Banking`, `qb-banking`, `fd_banking`, `snipe-banking`, `esx_banking`)*
* **Faturas & Billing Externo:**
  `GetPendingInvoices(src)` · `PayInvoice(src, invoiceId, sys)` (`codem-billingv2`, `RxBilling`, `mBill`, `bs-bill`)
* **Sociedade e Empresas:**
  `GetSocietyMoney(societyName)` · `AddSocietyMoney(societyName, amount, reason)` · `RemoveSocietyMoney(societyName, amount, reason)`
  * Suporta `framezero_banking`, `ai-core`, `Renewed-Banking`, `qb-banking`, `snipe-banking`, `fd_banking`, `qbx_management`, `qb-management`, `okokBanking`, `esx_addonaccount` e fallback vRP/`society_money`.
  * `Add`/`Remove` só retornam `true` quando o saldo mudou de fato. Sem nenhum sistema bancário dedicado (vRP/Creative), utiliza a tabela `society_money` (`society` como chave única, `money`), que precisa existir.

### Itens & Stashes — usa o inventário detectado (ox, qs, snt, etc.) ou o do framework
* `GetItemCount(src, item, metadata)` · `HasItem(src, item, amount, metadata)` · `CanCarry(src, item, amount, metadata)` · `AddItem(src, item, amount, metadata)` · `RemoveItem(src, item, amount, metadata)` · `GetInventory(src)` · `GetItemLabel(item)` · `GetItemWeight(item)`
* `CloseInventory(src)` — Fecha a interface do inventário ativo (evita telas sobrepostas).
* `RegisterUsableItem(item, function(src) end)` — Registra item usável no framework ativo.
* **Stashes Compartilhados (Baús/Cofres):**
  * `RegisterStash(id, label, slots, maxWeight, owner)` — Registra ou prepara um stash compartilhado (`ox_inventory`, `qs-inventory`, `snt-inventory`).
  * `StashCount(id, item)` — Consulta a quantidade de um item no stash.
  * `StashAdd(id, item, count, metadata)` — Deposita itens no stash.
  * `StashRemove(id, item, count, metadata)` — Retira itens do stash.

### Veículos, Garagens e Chaves 🔑
* `GeneratePlate()` — Gera placa aleatória ou com prefixo (`Config.VehicleDefaults`).
* `GiveVehicle(target, model, opts)` — Entrega veículo ao jogador (`opts { plate?, garage?, type?, keys? }`, entrega de chaves automática por padrão).
* `HasVehicle(target, model)` — Verifica posse do veículo.
* `GetVehicleOwner(plate)` — Retorna o identificador único do proprietário (`citizenid`, `identifier`, `charid` ou `user_id`).
* `GetPlayerVehicles(target)` — Lista os veículos do jogador via garagem ativa ou banco SQL.
* `TransferVehicleOwnership(plate, fromOwner, toOwner, toSrc)` — Transfere a propriedade de um veículo entre personagens no banco (`ESX`, `QBCore`/`Qbox`, `vRP`/`Creative`, `ox_core` e `ND_Core`).
* `GiveVehicleKeys(target, plate)` · `RemoveVehicleKeys(target, plate)` — Entrega ou remove chaves de veículo (`ai-core`, `qbx_vehiclekeys`, `qb-vehiclekeys`, `qs-vehiclekeys`, `Renewed-Vehiclekeys`, `dusa_vehiclekeys`, `wasabi_carlock`, `mk_vehiclekeys`, `vehicles_keys`, `mono_carkeys`, `nation-garages`, `framezero_garage`, vRP).
> `target` = source online **ou** id do personagem.

### Casas (Housing) & Prisão (Jail) 🏠🔒
* `GetOwnedProperties(src)` · `HasPropertyAccess(src, propId)` — Consulta imóveis e acessos do jogador (`framezero_housing`, `mirtin_homes`, `ps-housing`, `qbx_properties`, `qb-houses`, `qs-housing`, `bcs_housing`, `loaf_housing`, `nolag_properties`, `beta_housing`, `bs-houses`).
* `CanJail()` · `JailPlayer(target, minutes, reason, officer)` — Envia suspeito para prisão no sistema detectado (`ai-core`, `qbx_prison`, `qb-prison`, `xt-prison`, `p_policejob`, `pickle_prisons`, `tk_jail`, `esx_tk_jail`, `qb-policejob`, `ps-policejob`, `esx_jail`, `esx-qalle-jail`, `rcore_prison`).

### Interface
`Notify(src, kind, message, duration)` · `Prompt(src, title, placeholder)` (retorna texto ou nil) ·
`Request(src, message, timeoutSeconds)` (Sim/Não → bool) · `Revive(src, health)`
> `kind`: `success` · `error` · `warning` · `info` (também aceita `sucesso`/`erro`/`aviso`...).

### Celular 📱
`GetPhoneNumber(src)` · `GetSourceByPhoneNumber(number)` · `IsInCall(src)` · `SendMail(target, { subject, message, sender })` ·
`SendMessage(target, message, sender)` (SMS) · `SendPhoneLocation(target, x, y, opts)` · `PhoneNotify(src, { app, title, content })` · `EmergencyPhoneAlert(src, { title, content })`
> `target` = source **ou** número. Suporta `framezero_smartphone`, `lb-phone`, `sd-phone`, `qb-phone`, `smartphone`, `qs-smartphone`, `gksphone`, `npwd`, `yseries`, `roadphone`, `okokPhone`, `high-phone`, `ak47_phone`, `apex_phone`, entre outros.

### Apps de Celular (client) 📲
Registre o seu app em todos os celulares do servidor com uma chamada:
```lua
framezero.RegisterPhoneApp("auto", {
    id = "meu_app", name = "Meu App", description = "O que ele faz",
    uiPath = "web/index.html", iconPath = "web/icon.svg",
    defaultApp = true, game = false, size = 1200, landscape = false,
})
```
* `RegisterPhoneApp(celular, spec)` — `"auto"` registra em todos os celulares iniciados; um nome (ex.: `"lb-phone"`) registra só nele. Se o celular iniciar ou reiniciar depois, o app é registrado de novo sozinho. `spec.overrides = { ["lb-phone"] = { size = 6000 } }` muda o spec só para um celular. `spec.onRegistered(celular, resourceDoCelular)` roda a cada registro bem-sucedido (também quando o celular reinicia).
* `UnregisterPhoneApp(celular, appId)` · `SendPhoneAppMessage(appId, payload)` · `PhoneAppNotify(appId, título, texto)` (banner de notificação, retorna `true` se algum celular mostrou) · `SetPhoneOpen(bool)` · `OpenPhone()` · `ClosePhone()` · `IsPhoneOpen()` · `OpenPhoneApp(appId, link)` · `GetActivePhone()` · `IsPhoneStarted(celular)` · `GetStartedPhones()`
* `RegisterPhoneAdapter(nome, def)` — ensina ao bridge um celular que ele não conhece. Exemplo em `custom/client.lua` (nunca é substituído pelas atualizações); todo app que usa `"auto"` passa a aparecer nele, sem mexer em nada.
> Já vêm prontos: **FrameZero** (`framezero_smartphone`, `framezero_tablet`) · **LB** (`lb-phone`, `lb-tablet`) · **SD / Samuels Development** (`sd-phone`, `sd-tablet`) · `smartphone` (Jester) · `yseries` / `yflip-phone` · `gksphone` · `qs-smartphone` / `qs-smartphone-pro`.
> Portados da documentação oficial, **sem teste em servidor**: `gfx-phone` · `suty-phone` · `sky_phone` · `oph3z-phone` (este sem canal de mensagem/notificação). Sem registro pelo cliente: `sd-computers` (Samuels Development), Pulse, aw_phone (registram só no servidor; para `sd-computers` e `framezero_computer` use `RegisterComputerApp` no servidor), piotreq_phone, JPResources, CodeM mPhone, Apex, OXLYN (sem documentação pública) — adicione adaptadores de cliente com `RegisterPhoneAdapter` no `custom/client.lua`.

### Computadores, Tablets, Smartwatch & AirPods 💻⌚🎧
* **Computadores (`framezero_computer` · `sd-computers`):**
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


### Alerta Policial (Dispatch) & Trancas (Doorlock) 🚨
* `Dispatch(data)` — Emite chamada policial unificada (`code`, `title`, `message`, `coords`, `jobs`, `blipText`, `time`).
* `SetDoorState(doorId, locked, options)` — Tranca/destranca portas no servidor (`ox_doorlock`, `qb-doorlock`, `nui-doorlock`, `cd_doorlock`, `doors_creator`).

### Logs & Auditoria (Discord / Loki) 📋
* `LogDiscord(title, message, options)` — Envia logs com buffer e lote inteligente (anti-rate limit do Discord) ou imediato (`options.immediate = true`).

### Compatibilidade com Anticheat (Server) 🛡️
Evita banimentos injustos comunicando ações legítimas do servidor ao anticheat ativo:
`Anticheat.Teleport(src)` · `Anticheat.PedModel(src, model)` · `Anticheat.Entity(entity, model)` · `Anticheat.Weapon(src, hash, given)` · `Anticheat.Heal(src)` · `Anticheat.HasBypass(src)` · `Anticheat.Ban(src, reason)` · `Anticheat.Kick(src, reason)`

### Callbacks e Banco de Dados
`RegisterCallback(name, fn)` · `AwaitClient(src, name, timeout, ...)` · `DB` · `Info()`

---

## 🖥️ API de Cliente

### Minigames & Hacking 🎮
Executa mais de 30 minigames populares sob uma mesma interface. Suporta chamada síncrona (espera o resultado) ou com callback:
```lua
-- Síncrono:
local venceu = framezero.Minigame("ps-circle", 2, 10)

-- Ou com callback:
framezero.Minigame("rm-typinggame", function(sucesso)
    print("Resultado:", sucesso)
end)
```
* **ps-ui**: `ps-circle`, `ps-maze`, `ps-varhack`, `ps-thermite`, `ps-scrambler`
* **rm_minigames**: `rm-typinggame`, `rm-timedlockpick`, `rm-timedaction`, `rm-quicktimeevent`, `rm-combinationlock`, `rm-buttonmashing`, `rm-angledlockpick`, `rm-fingerprint`, `rm-circleClick`, `rm-hotwirehack`, `rm-hackerminigame`, `rm-safecrack`
* **bl_ui**: `bl-circlesum`, `bl-digitdazzle`, `bl-lightsout`, `bl-minesweeper`, `bl-pathfind`, `bl-printlock`, `bl-untangle`, `bl-wavematch`, `bl-wordwiz`
* **glitch-minigames**: `gl-firewall-pulse`, `gl-backdoor-sequence`, `gl-circuit-rhythm`, `gl-surge-override`, `gl-circuit-breaker`, `gl-data-crack`, `gl-brute-force`, `gl-var-hack`
* **Outros**: `ox-skillcheck`, `memorygame-thermite`, `ran-memorycard`, `ran-openterminal`, `hacking-opengame`, `howdy-begin`, `sn-memorygame`, `sn-skillcheck`, `sn-thermite`, `sn-keypad`, `sn-colorpicker`

### Alerta Policial (Dispatch) & Trancas (Doorlock) 🚨
* `Dispatch(data)` — Aciona o sistema policial ativo no cliente (`cd_dispatch`, `ps-dispatch`, `qs-dispatch`, `linden_outlawalert` ou fallback com som e blip).
* `SetDoorState(doorId, locked, options)` — Atualiza estado da porta a partir do cliente.

### Streaming Seguro & Peds Inteligentes 🧍
* `AwaitLoad(checkFn, errorMsg, timeoutMs)` — Aguarda condição com timeout seguro (evita loops infinitos).
* `LoadModel(model, timeoutMs)` · `LoadAnim(dict, timeoutMs)` · `LoadPtfx(asset, timeoutMs)` — Carregam recursos com verificação de integridade e timeout.
* `GetItemImage(item)` — Retorna a URL `nui://` da imagem do item de acordo com o inventário rodando no servidor.
* `CreatePed(data)` — Spawna ped com congelamento, cenário, invulnerabilidade e limpeza automática ao parar a resource.
* `CreatePedAtPoint(data)` — **Spawn inteligente por proximidade**: o ped só é criado na memória quando o jogador entra no raio configurado (`distance`) e é removido ao se afastar, economizando FPS e memória de streaming.

### Chaves e Trancas de Veículos (Client) 🔑
* `GiveVehicleKeys(plate)` — Adiciona chave do veículo para o cliente.
* `RemoveVehicleKeys(plate)` — Remove posse da chave do cliente.
* `HasVehicleKeys(plate)` — Verifica se o jogador possui a chave do veículo localmente.
* `LockVehicle(veh, locked)` — Tranca/destranca a entidade do veículo usando o adaptador ativo ou nativos de fallback.

### Interface & Estado do Jogador
`Notify(kind, message, duration)` · `Progress(label, duration, opts)` (retorna `true` se completou;
opts `{ canCancel, disableControls, disableMove, disableCar }`) · `ShowText(text)` · `HideText()` ·
`CloseInventory()` (fecha a interface da mochila/inventário na tela) · `IsRestrained()` · `IsPlayerDead()` · `GetJob()` · `GetNeeds()`

### Compatibilidade com Anticheat (Client) 🛡️
Avisa o anticheat antes de executar ações de minigames, cutscenes ou perseguições:
`Anticheat.Teleport()` · `Anticheat.SetInvincible(on)` · `Anticheat.SetVisible(visible)` · `Anticheat.SetSpectating(on)` · `Anticheat.PedModel(model)` · `Anticheat.Spawn(kind, model)` · `Anticheat.Camera(cam)` · `Anticheat.CameraDestroyed(cam)` · `Anticheat.Weapon(hash, given)` · `Anticheat.Heal()` · `Anticheat.Revive()` · `Anticheat.ReleaseAll()`

### Target
`AddSphere(id, coords, radius, options)` · `AddModel(id, models, options)` · `RemoveTarget(id)`

Cada `option`: `{ label, icon?, distance?, onSelect = function(entity) end, canInteract? = function(entity) end }`.
Funciona com **ox_target**, **qb-target**, target **próprio** (ver custom) ou fallback de texto na tela + tecla **E**.

### Callbacks e Jogador
`TriggerCallback(name, timeoutMs, ...)` · `RegisterCallback(name, fn)` · `OnPlayerLoaded(cb)` · `IsLoaded()` · `GetGender()` · `Info()`

---

## 🧱 Slots, metadados e target extra (1.7.0)

**Servidor:** `SupportsMetadata()` · `GetSlots(src)` → `{ slot, name, amount, metadata, durability }` · `AddItemToSlot(src, item, amount, metadata, slot, durability)` · `RemoveItemFromSlot(src, item, amount, slot)` · `SetSlotMetadata(src, slot, metadata)` · `OpenStash(src, id, pesoKg, slots, webhook)` · `VaryNeeds(src, fome, sede)` (positivo = mais fome) · `GetItemList()` · `GetInventoryName()`

**Cliente:** `SetInventoryBusy(bool)` · `AddTargetZone(id, coords, raio, options, distancia)` · `RemoveTargetZone(id)` · `AddTargetPlayer(id, option)` · `RemoveTargetPlayer(id)` · `AddTargetEntity(entity, options)` · `RemoveTargetEntity(entity)` · `GetTargetName()`

As funções de slot funcionam com `ox_inventory`, `qb-inventory`/`ps-inventory`, `qs-inventory`, `codem-inventory`, `core_inventory`, `ak47_inventory`, `tnet_inventory`, `tgiann-inventory` e `jaksam_inventory`. Os inventários padrão do ESX, do vRP e standalone e o `snt-inventory` não têm suporte a metadados por item aqui. Esses adaptadores ainda não foram testados no jogo.

---

## 🚀 Novos módulos e utilitários

* **Combustível (`Fuel` - client):** `GetFuel(veh)` · `SetFuel(veh, amount)` · `GetFuelName()` (`ox_fuel`, `cdn-fuel`, `ps-fuel`, `qs-fuelstations`, `frkn-fuelstationv4`, `LegacyFuel`, `lc_fuel`, `Renewed-Fuel`, `ti_fuel`, `ND_Fuel`, `lj-fuel`, `rcore_fuel`, `okokGasStation` + statebag/native fallback).
* **Propriedades e Deformação de Veículos (client):** `GetVehicleProps(veh)` · `SetVehicleProps(veh, props)` · `SaveVehicleDeformation(veh)` · `ApplyVehicleDeformation(veh, deformation)`.
* **Aparência / Roupas (`Appearance`):** `GetAppearance(target)` · `SetAppearance(data, ped)` · `SaveAppearance(src, data)` (`illenium-appearance`, `fivem-appearance`, `esx_skin`, `qb-clothing`, `rcore_clothing`, `tgiann-clothing`, `dirk_charCreator`).
* **Clima / Tempo (`Weather`):** Server `SetWeather(type, transition)` · `SetTime(h, m)` · `SetTimeFreeze(bool)` | Client `SetWeatherSync(bool)` · `SetLocalWeather(type)` · `SetLocalTime(h, m)` (`av_weather`, `cd_easytime`, `qb-weathersync`, `Renewed-Weathersync`, `vSync`).
* **Médico / Ambulância (`Medical`):** `Heal(src, amount)` · `MedicalRevive(src)` · `OnPlayerDeath(cb)` · `OnPlayerRevive(cb)` (`qbx_medical`, `wasabi_ambulance`, `qb-ambulancejob`, `esx_ambulancejob` + fallback).
* **Shops server-authoritative & Itens:** `RegisterShop(id, def)` · `OpenShop(src, id)` · `BuyFromShop(src, shopId, item, count, account)` · `RegisterItems(items)` (gera `generated/ox_items.lua`, `generated/qb_items.lua` e `generated/esx_items.sql`).
* **UI complementar (client):** `ShowTextUI(text, opts)` · `HideTextUI()` · `ContextMenu(data)` · `InputDialog(title, rows, opts)` · `AlertDialog(data)` (`ox_lib`, `jg-textui`, `okokTextUI`, `cd_drawtextui`, `lation_ui`, `qb-menu`, `qb-input`, `envi-interact`).
* **Segurança & DX:** `DistanceCheck(src, coords, maxDistance, origin)` · `RequireVersion(minVer)` · `OnSettings(keys, cb, opts)` · `SetSetting(key, val)` · `Require(moduleName)` · `Utils` (`FormatCurrency`, `CdnUrl`, `GetGridCell`, `GetNearbyCells`, `CreateCache`, `WithLock`).
* **Mundo / Dev tools (client):** `AddBlipForCoords/Entity/Radius/Area` · `RemoveBlip` · `Raycast` · `PlaceObject` · `CreateDuiSurface`.
* **Anticheat extra (client):** `Anticheat.Explosion(type)` · `Anticheat.Particle(dict, name)`.
* **Diagnóstico & Tipos:** comando `fzstatus` (console ou ACE `command.fzstatus`), `fzselftest` (autoteste dos módulos) e arquivo `types.lua` para autocomplete LuaLS no VS Code.
* **Voz, Emotes, Som 3D & Radial:** `SetCallChannel` · `SetRadioChannel` · `GetVoiceRange` · `SetVoiceMute` (`pma-voice`, `saltychat`, `mumble-voip`) | `PlayEmote` · `CancelEmote` (`rpemotes`, `dpemotes`, `scully_emotemenu`) | `PlaySound3D` · `PlaySoundWithin` (`xsound`, `interact-sound`) | `AddRadialItem` · `RemoveRadialItem` (`ox_lib`, `qb-radialmenu`).
* **Helpers extras, Hooks & Cooldown:** `GetCamDirection` · `GetClosestEntity` · `GetClosestVehiclesInfo` · `ShowScaleformMessage` · `PlayCutscene` · `GetPedHeadshot` · `DrawKeyHints` · `CopyToClipboard` | `Hooks` (`Register`/`Run`) | `Cooldown` (`Set`/`GetRemaining`/`IsActive`/`Clear`).
* **Progressão & Preferências:** `GetCoins`/`AddCoins`/`RemoveCoins` · `GetXP`/`GetLevel`/`AddXP` · `GetPref`/`SetPref`/`DeletePref` (KVP no cliente; no servidor gravam em `framezero_coins`, `framezero_xp`, `framezero_prefs` e `framezero_daily`, criadas sozinhas, com `Config.Persistence`; sem banco ficam em memória).
* **Limpeza, Close-up, Daily/Payout, Logger & Cron:** `TrackEntity` · `TrackBlip` · `ReleaseCleanup` | `StartCloseup` · `StopCloseup` | `CanClaimDaily` · `MarkDailyClaimed` · `GivePayout` | `LogFivemanage` · `LogDatadog` · `LogLoki` | `Cron.Every` · `Cron.At` · `Cron.Cancel`.
* **Adapters extras:** Dispatches `codem-dispatchv2`, `dusa_dispatch`, `emergencydispatch`, `l2s-dispatch`, `piotreq_gpt`; inventários `codem-inventoryv2`, `hex_4_inventory`, `jpr-inventory`; interação `lation_interact`; celular `jpr-phonesystem`.
* **Licenças, BossMenu, Attach, Loot & Frameworks extras:** `HasLicense` · `AddLicense` · `RemoveLicense` (`esx_license`, QB/Qbox `metadata.licences`, vRP) | `OpenBossMenu` (`esx_society`, `qb-management`, `qbx_management`, `okokBossMenu`, `codem-bossmenu`, `vms_bossmenu`) | `AttachProp` · `DetachProp` · `ClearAttachedProps` | `RollLoot` | frameworks extras `kora_core`, `whip_core` e `nfw`.
* **Migrations & persistência:** `ApplyMigration` · `RegisterMigration` (idempotentes, registradas em `framezero_migrations`) · `FlushProgression` · `IsProgressionPersistent`. O `fzselftest` confere o banco.
* **Grupos:** `GetPlayerGroup` · `GetGroupMembers` · `IsGroupLeader` · `NotifyGroup` · `TriggerGroupEvent` · `SetGroupJobStatus` (`slrn_groups`, `ps-playergroups`, `qb-phone` Renewed; sem nenhum, cada jogador é um grupo). Config: `Config.Groups`.
* **Barras de tempo, Diálogo NPC & Dev tools (cliente):** `SetTimerBar` · `RemoveTimerBar` · `ClearTimerBars` | `OpenDialogue` · `CloseDialogue` (close-up + menu do provider) | `EditGizmo` (`object_gizmo` ou teclado) · `StartZoneCreator` (comando `/fzzone` com `Config.Debug`) · `SpawnShell` · `EnterShell` · `RemoveShell`.
* **Convars de override/blacklist:** `setr framezero_bridge:provider:<side>:<kind>:force <nome>`, `...:disabled <a,b>` e `setr framezero_bridge:<resource>:debug true`.

---

## 📤 Exports

Além do `import.lua`, toda função pública da API também é um **export direto**. Scripts em Lua, JavaScript e C# chamam a bridge sem importar nada:

```lua
exports.framezero_bridge:AddItem(source, "water", 2)   -- servidor
exports.framezero_bridge:Notify("success", "Pronto!")  -- cliente
local version = exports.framezero_bridge:GetVersion()
```

```js
exports.framezero_bridge.AddItem(source, "water", 2);
```

* `GetFramezero()` devolve o objeto completo da API (é o que o `import.lua` usa) e `IsReady()` informa se a bridge terminou de detectar o framework.
* Toda função listada em **API de Servidor** é exportada no servidor, e toda função de **API de Cliente** no cliente, com o próprio nome.
* Funções dentro de namespaces são exportadas como `NamespaceFuncao`: `CronEvery` · `CronAt` · `CronCancel` · `HooksRegister` · `HooksRun` · `CooldownSet` · `CooldownGetRemaining` · `CooldownIsActive` · `CooldownClear` · `UtilsFormatCurrency` · `UtilsCdnUrl` · `UtilsGetGridCell` · `UtilsGetNearbyCells` · `UtilsCreateCache` · `UtilsIsLocked` · `UtilsWithLock`.
* O resource que chama vale como invocador, então `Config.AllowedResources` continua protegendo dinheiro, itens, jobs, SQL e as demais chamadas sensíveis. Os overrides feitos em `custom/` por `framezero.Custom` também valem para os exports.

---

## 🧾 Mais funções da API

**Servidor**
* **Jogadores:** `GetPlayerByIdentifier(id)` (alias de `GetSource`) · `GetPlayerName(src)` (alias de `GetName`) · `NotifyServer(...)` (alias de `Notify`) · `GetLocale()` · `GetVersion()`.
* **Dinheiro:** `TransferMoney(from, to, amount, reason, fee)` · `GetAccountHistory(ref, query)` → `{ rows = { { id, amount, balance, reason, actor, at } }, next }` (mais novo primeiro) · `GetSharedMoney(kind, id, account)` · `AddSharedMoney(kind, id, amount, reason, account)` · `RemoveSharedMoney(kind, id, amount, reason, account)` (`kind` é `"job"` para a sociedade do job).
* **Inventário:** `GetSlot(src, slot)` · `SetItemMetadata(src, slot, metadata)` · `CanCarryItems(src, { { name, count, metadata } })` (confere peso e espaço de todos os itens juntos) · `SaveInventory(src, cb)` · `SetMaxWeight(src, gramas)` · `ClearInventory(src)`.
* **Jobs:** `GetJobs(src)` → `{ { name, label, grade, gradeLabel, onDuty } }` (o primeiro é o atual) · `GetOnDutyCount(jobName)`.
* **Contagem de itens (ai-core):** `ReportsItemCounts()` · `OnItemCount(handler)`.
* **Celular:** `HasPhone(src)` · `GetPhoneContacts(src)` · `IsPhoneFlightMode(src)` · `PhoneNotifyEveryone(data, save)`.
* **Segurança:** `RateLimit(src, key, limit, windowMs)` → `true` enquanto o jogador estiver dentro do limite.

**Cliente**
* `StartHack(...)` (alias de `Minigame`) · `AddBlipForCoords` · `AddBlipForEntity` · `AddBlipForRadius` · `AddBlipForArea` · `StopSound3D(id)` · `GetPhoneAppsDebug()` · `GetLocale()` · `GetVersion()`.

---

## 🧰 Sistemas suportados (detecção automática)

| Tipo | Opções |
|---|---|
| **Framework** | ESX · QBCore · Qbox · ai-core · vRP · vRPex · Creative · Enchanted · tnet · ND_Core · ox_core · standalone |
| **Inventário & Stashes** | ox_inventory · core_inventory · one_inventory · ai-inventory · tgiann-inventory · jaksam_inventory · origen_inventory · qs-inventory · qs-inventory-pro · snt-inventory · snt-inventory-pro · tnet_inventory · codem-inventory · core_inventory · ak47_inventory · ak47_qb_inventory · ps-inventory · lj-inventory · corex-inventory · mInventory · bs-inventory · qb-inventory · (do framework) |
| **Garagem & Chaves** | framezero_garage · nation-garages · zloma_garages · qs-advancedgarages · jg-advancedgarages · cd_garage · loaf_garage · okokGarage · op-garages · codem-garage · qb-garages · esx_garage · nn_garages · qbx_vehicles · vms_garagesv2 · RxGarages · mGarage · bs-garages · tgiann-realparking · `ai-core` · `qb-vehiclekeys` · `qbx_vehiclekeys` · `qs-vehiclekeys` · `Renewed-Vehiclekeys` · `dusa_vehiclekeys` · `wasabi_carlock` · `mk_vehiclekeys` · `vehicles_keys` · `mono_carkeys` · vRP |
| **Bancos, Sociedades & Billing** | framezero_banking · wasabi_banking · omes_banking · prism_banking · pefcl · wow_banking · nn_banking · tgg-banking · okokBanking · Renewed-Banking · qb-banking · fd_banking · snipe-banking · qbx_management · qb-management · esx_addonaccount · esx_banking · codem-billingv2 · RxBilling · mBill · bs-bill · vRP/Creative |
| **Casas & Prisão** | framezero_housing · mirtin_homes · ps-housing · qbx_properties · qb-houses · qs-housing · bcs_housing · loaf_housing · nolag_properties · beta_housing · bs-houses · qbx_prison · qb-prison · heyy_mdt · xt-prison · p_policejob · pickle_prisons · tk_jail · rcore_prison |
| **Notificação** | ox_lib · okokNotify · mythic_notify · wasabi_notify · brutal_notify · codem-notification · vms_notifyv2 · lation_ui · t-notify · 17mov_Hud · gs-notify · core_notify · RxNotify · JustNotify · (do framework) |
| **Target** | ox_target · qb-target · qtarget · custom · none |
| **Progresso** | ox_lib · framezero |
| **Anticheat** | FeloxAC · FiveGuard · FIREAC · Mengazo Shield · ElectronAC · WaveShield · Raven AC (com Safe Events, VerifyToken e bypass temporário) · none |
| **Celular & Tablet** | framezero_smartphone · framezero_tablet · lb-phone · lb-tablet · sd-phone · sd-tablet · apex_phone · ak47_phone · suty-phone · qb-phone · smartphone (jesters-lab) · qs-smartphone · qs-smartphone-pro · gksphone · npwd · yseries · yflip-phone · roadphone · okokPhone · high-phone · gfx-phone · sky_phone · oph3z-phone |
| **Computador** | framezero_computer · sd-computers (apps desktop no servidor e controles no cliente) |
| **Wearables & Áudio** | framezero_smartwatch · framezero_airpods |
| **Dispatch** | cd_dispatch · ps-dispatch · qs-dispatch · linden_outlawalert · rcore_dispatch · origen_police · tk_dispatch · core_dispatch · dots-dispatch · sd_dispatch · nn_dispatch · kq_link · framezero_tablet · lb-tablet · sd-tablet · framework fallback |
| **Doorlock** | ox_doorlock · qb-doorlock · nui-doorlock · cd_doorlock · doors_creator |
| **Minigames** | ps-ui · bl_ui (9 jogos) · rm_minigames (12 jogos) · glitch-minigames (8 jogos) · ox-skillcheck · memorygame · sn-hacking · ran · howdy |

---

## ⚙️ Configuração (`config/shared.lua`)

Tudo em `"auto"` por padrão. Principais opções:

```lua
Config.Locale    = "pt-br"   -- pt-br · en · es · fr · de · it · ru · pl · tr · nl · zh-cn
Config.Debug     = false     -- mostra no console qual adaptador atendeu cada chamada
Config.Framework = "auto"    -- forçar: aicore · esx · qbcore · qbox · vrp · tnet · ndcore · oxcore · standalone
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

-- Logs e Webhooks
Config.Logger = {
    discord = {
        webhook       = "",
        name          = "FrameZero Logs",
        avatar        = "",
        color         = 3447003,
        flushInterval = 15,
    }
}

-- Segurança e Limites de API
Config.CallbackRateLimit = 20       -- chamadas client -> server/s por jogador
Config.MaxMoneyPerCall   = 10000000 -- limite monetário por chamada
Config.MaxItemPerCall    = 10000    -- limite de itens por chamada
Config.AllowedResources  = nil      -- whitelist de resources (nil = liberado)
Config.DoorlockClientJobs = {}      -- jobs que podem usar o evento de porta (vazio = evento desligado)
Config.Vrp.BossGroups    = {}       -- grupos vRP que contam como chefia (nome exato)
```

## 🛠️ Comandos, convars e banco de dados

**Comandos de console**

| Comando | Onde | O que faz |
|---|---|---|
| `fzstatus` | console do servidor ou admin in-game (ACE `command.fzstatus`) | Mostra versão, framework (e variante do vRP), inventário, veículos, notificação, celular, tablet, computador, dispatch, doorlock, aparência, clima, médico, idioma e estado do debug. |
| `fzselftest` | console do servidor ou admin in-game (ACE `command.fzselftest`) | Testa Ready, Framework, Utils, CompareVersions, GetPlayers, Info, RateLimit, o banco, as migrations e o provider de grupos, e mostra PASS/FAIL. |
| `/fzzone` | cliente, só com `Config.Debug = true` | Abre o criador de zonas: `E` adiciona ponto, `Backspace` desfaz, `Enter` termina (mínimo 3 pontos), `X` cancela. O resultado vai para a área de transferência. |

**Convars** (`server.cfg`)

| Convar | Uso |
|---|---|
| `framezero_locale` | Troca o `Config.Locale` em tempo de execução. |
| `framezero_anticheat` | Anticheat a usar quando `Config.Anticheat` não está definido (`auto`, `feloxac`, `fiveguard`, `none`). |
| `framezero_bridge:debug` | `true` liga o debug para todos os resources. |
| `framezero_bridge:<resource>:debug` | `true` ou `false` liga ou desliga o debug de um resource. |
| `framezero_bridge:provider:<side>:<kind>:force` | Força um provider (`<side>` = `server` ou `client`; também vale `framezero_bridge:provider:<kind>:force` para os dois). |
| `framezero_bridge:provider:<side>:<kind>:disabled` | Lista, separada por vírgula, de providers a ignorar. |
| `framezero_fivemanage_key` | Chave de API do `LogFivemanage`. |
| `framezero_datadog_key` · `framezero_datadog_site` | Chave de API e site (padrão `datadoghq.com`) do `LogDatadog`. |
| `framezero_loki_url` | URL base do Loki para o `LogLoki`. |

**Tabelas do banco** (criadas sozinhas quando há driver de banco rodando: `oxmysql`, `mysql-async` ou `ghmattimysql`)

| Tabela | Conteúdo |
|---|---|
| `framezero_migrations` | Quais migrations já foram aplicadas (`name`, `applied_at`). |
| `framezero_coins` | Coins por personagem (`owner`, `amount`). |
| `framezero_xp` | XP por personagem e habilidade (`owner`, `skill`, `xp`). |
| `framezero_prefs` | Preferências do servidor por personagem (`owner`, `pref_key`, `pref_value` em JSON). |
| `framezero_daily` | Resgates diários (`owner`, `claim_key`, `claimed_at`). |
| `framezero_ledger` | Extrato de transferências e dinheiro compartilhado (`owner_type`, `owner_id`, `account`, `amount`, `balance`, `reason`, `actor`, `at`). Linhas antigas são apagadas após `Config.Ledger.keepDays` dias. |

`owner` é o id do personagem devolvido por `GetPlayerId`. Sem banco, ou com `Config.Persistence.Enabled = false`, coins, XP, preferências e resgates diários ficam só em memória como antes. Seus scripts podem criar tabelas com segurança usando `ApplyMigration(name, statements)`.

---

## 🗂️ Estrutura do projeto

```
framezero_bridge/
├── fxmanifest.lua
├── import.lua            -- shared_script "@framezero_bridge/import.lua"
├── types.lua             -- anotações LuaLS (autocomplete no VS Code)
├── config/shared.lua     -- todas as configurações
├── custom/               -- seus overrides, nunca substituídos pelas atualizações
├── locales/              -- pt-br · en · es · fr · de · it · ru · pl · tr · nl · zh-cn
├── shared/               -- núcleo, utils, hooks e cooldown
├── server/               -- api, módulos core, frameworks, inventário, veículos, celular, dispatch, doorlock, anticheat
├── client/               -- api, módulos core, frameworks, veículos, celular, dispatch, doorlock, minigames, streaming, anticheat
└── web/                  -- NUI usada pela interface nativa
```

---

## 🧱 Base modificada? Use `custom/`

Arquivos dentro de `custom/` **nunca são sobrescritos** em atualizações da bridge.

**Sobrescreva qualquer função da API** (`custom/server.lua` ou `custom/client.lua`):

```lua
framezero.Custom.GiveVehicle = function(target, model, opts)
    local id = framezero.API.GetPlayerId(target) or tostring(target)
    exports["minha_garagem"]:AddVehicle(id, model, opts and opts.plate)
    return opts and opts.plate
end
```

## 📄 Licença

© PIERCER / FrameZero. Todos os direitos reservados.

<div align="center">

**FrameZero Development** · Developer: **PIERCER**

[Tebex](https://framezero.store/) · [Discord](https://discord.gg/framezerodevelopment) · [GitHub](https://github.com/PIERCER13) · [YouTube](https://www.youtube.com/@framezerodevelopment) · [Instagram](https://www.instagram.com/framezerodevelopment) · [TikTok](https://www.tiktok.com/@framezerodevelopment)

</div>
