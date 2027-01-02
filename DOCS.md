# rsg-core documentation

> **For FiveM for GTA V Enhanced only.** Not tested on FiveM Legacy, and not for RedM.

## Overview
Player data, money, jobs, hunger and thirst, saving, respawn and callbacks.

## Configuration
Settings: `shared/config.lua`. Language: `setr rsg_locale "en"`.

## API
Server exports: `GetPlayerData(src)`, `AddMoney/RemoveMoney(src, account, amount, reason)` (the optional `reason` string, for example `shop:general` or `transfer:bank_deposit`, is recorded by rsg-economy; reasons starting with `transfer` do not count as money created or removed, and `refund` lowers the money removed), `SetJob(src, name, grade)` (works the job and holds it; setting the default job leaves the one being worked), `AddJob`, `RemoveJob(src, name)`, `SwitchJob(src, name)`, `GetPlayerJobs(src)`, `HasJob(src, name, minGrade)` (held, not necessarily active), `GetJobs()`, `IsDead(src)` (true, false, or nil before login; cheaper than `GetPlayerData`), `GetJob(src)`, `GetCitizenId(src)` and `GetMoney(src, account)` (cheap reads that do not copy the whole record, use them in per-request checks), `AddNeed(src, need, amount)`, `SetMetadata(src, key, value)`, `Logout(src)`, `Save(src)`. `GetCharacters`, `CreateCharacter`, `DeleteCharacter`, `Login`, `SetItems` and `SetAppearance` are for the other framework resources.

Client exports: `GetPlayerData()`, `Notify(msg | data, type, duration)` (see Notifications below).

Server exports for notifications: `Notify`, `NotifyMany`, `NotifyAll`, `NotifyJob`, `NotifyUpdate`, `NotifyDismiss`, `NotifyClear` (see Notifications below).

Server event: `rsg-core:server:moneyChanged (src, account, balance, change, reason, by, citizenid)` fires after every money change (rsg-inventory uses it to keep the cash item in step). Balances above `Config.MaxBalance` (2,000,000,000) are refused. Other server-only events (clients cannot fire them): `rsg-core:server:playerSpawned (src)` after a character is placed, `rsg-core:server:playerDied (src)` when a player goes down (after the death was checked) or logs in while down, `rsg-core:server:respawned (src)` after a respawn or revive, and `rsg-core:server:characterDeleted (citizenid)` after a character is deleted (rsg-phone, rsg-banking, rsg-inventory and rsg-dealership clear their data for it).

Commands (ace restricted): `/givemoney`, `/setjob`, `/addjob`, `/removejob`, `/tpm`, `/density`, `/pvp`. Player commands: `/jobs`, `/notifications`, `/dnd`. Staff also have `/notify`.

Server exports for density: `GetDensity()`, `SetDensity(key, percent)`.

Server exports for PVP: `GetPvp()` (true or false), `SetPvp(on)`.

## Multi job
Characters can hold several jobs. `player.job` is the one being worked (everything else in the framework keeps reading it), `player.jobs` is `{ [name] = grade }` for every job held. The default job (unemployed) is always available and does not count. `Config.MultiJob`: `MaxJobs` (3), `SwitchCooldown` (30 s), `AllowQuit`, `Command` (`jobs`) and `Key` (for example `'F6'`). The `/jobs` panel lists the held jobs; the player can work one or quit it. Switching is refused while dead and during the cooldown.
- `SetJob(src, name, grade)` works a job and holds it (returns false when the limit is reached and the job is new; `JobLimitReached(src, name)` says whether that was the reason). `AddJob` holds a job without switching, `RemoveJob` drops it (the player becomes unemployed if it was the job worked), `SwitchJob` works a held job, `GetPlayerJobs(src)` returns `{ name, label, grade, gradeLabel, active }` for each job.
- Event `rsg-core:server:jobChanged (src, newJob, oldJob)` fires whenever the job worked changes. Existing characters are upgraded on login (their current job becomes the first held job).
- Pay (rsg-economy) and job-locked features follow the job being worked, so players cannot collect two wages at once. Resources that should recognise every held job can use `HasJob`.
- rsg-admin's Set job action has the modes set, add and remove.

## Teleport to waypoint
Set a waypoint on the map, then type `/tpm`. If you are driving, the vehicle comes with you; as a passenger you teleport alone. Over water you arrive at the surface. If no ground or water is found, you are returned to where you started.

## World density
Controls traffic, parked cars, pedestrians, scenario pedestrians and ambient animals, for everyone on the server.

- Defaults and switches: `Config.Density` (percent, 100 is the game default, 0 removes it), `Config.DensityPersist`, `Config.AmbientExtras` (random cops, boats, trains, garbage trucks).
- `/density` shows the current values.
- `/density [traffic|parked|pedestrians|scenario|animals|all] [0-100]` changes one value, or all of them, live.
- `/density reset` restores the values in the config.
- Changes are sent to every player at once and to players who join later. With `DensityPersist` they are kept across restarts (table `rsg_core_settings`, created automatically; an old key-value value is migrated once); `reset` clears them back to the config.
- Lowering a value stops new spawns straight away; ones already in the world despawn as the game cycles them. Animals are thinned out by the script, ambient only: pets and animals spawned by scripts are never removed.
- From other resources: `exports['rsg-core']:SetDensity('traffic', 30)`.

## PVP
One switch for the whole server decides whether players can hurt each other. It is on by default (`Config.Pvp`).

- `/pvp` shows the state, `/pvp on` and `/pvp off` change it (ace `command.pvp`; group.admin has it through `command`). rsg-admin 1.19.0 has the same switch in the Server tab.
- It reaches everybody within a second, also players who join later, and is kept across restarts (`Config.Pvp.Persist`, table `rsg_core_settings`). Every player gets a message (`Config.Pvp.Announce`).
- The clients turn friendly fire off. The server also drops weapon hits of a player on another player, or on a vehicle with another player in it.
- NPCs still hurt players and players still hurt NPCs. Falls, fire, hunger and staff kills are not affected.
- What stops while it is off: the stun gun on players, gang points for killing a rival (rsg-gangs), and shooting at a player who drives an armoured van (sticky bombs still open the van). Cuffing does not need damage and keeps working.
- Other resources read `GlobalState.rsg_pvp` (client and server) or the export `GetPvp()`.
- Discord log: channel `core`, event `pvp` (switch: `Config.Pvp.Log`). A change in rsg-admin is in the channel `admin`.

## Health and death
- Health and death are saved with the character, so relogging does not heal or revive.
- While hunger or thirst is 0 the player takes damage until they eat or drink.
- The server checks a death report against the ped's real health; a false report is refused and flagged to rsg-anticheat as `fake_death`.
- A downed player waits for a medic, or presses E to respawn after `RespawnSeconds`. Meanwhile the camera can be turned around the body (`Config.DeathCam`).
- Medic commands (job in `MedicJobs`): `/medrevive`, `/medheal` on the closest player, once every `MedicCooldown` seconds (30). With rsg-medic running the medic also has to be on duty there; `MedicDutyOnly = false` turns that off, which you need when `MedicJobs` holds a job that rsg-medic does not use. Admin: `/revive [id]`, `/kill [id]` (no id means yourself).
- Server export: `Revive(src)`. A custom character resource must trigger the client event `rsg-core:client:spawned` after placing the player.

## Database
`rsg_characters`, `rsg_core_settings` (saved world density and PVP)

## Languages
en, de, el, es, fr, ja, nl, pl, pt-br, ro

## Known limitations
Not yet run on a live Enhanced server. Item labels are not translated.

## Saving
Characters save every `SaveInterval`, on death, on logout, on disconnect and when rsg-core stops.

## Version check
About 10 seconds after `rsg-core` starts, each RSG resource's version is compared with `fxmanifest.lua` on its GitHub `main` branch and the result is printed in the server console.

- Run it again with `/rsgversion` (admin only; console: `rsgversion`).
- Turn off the start-up check with `set rsg_version_check 0` in server.cfg.
- To publish an update, raise `version` in that resource's fxmanifest (`major.minor.patch`) and push to `main`.
- To track another resource, add `repository 'https://github.com/Rexshack-FiveM/<name>'` to its fxmanifest.
- The account is set by `Config.VersionOwner`. Repositories must be public.

## Discord webhooks
Every RSG resource logs to Discord through one shared system in rsg-core. Nothing is sent until you set a webhook URL. Put the URLs in server.cfg with `set` (never `setr`, which would show them to players):

```
set rsg_webhook "https://discord.com/api/webhooks/..."            # default for every channel
set rsg_webhook_banking "https://discord.com/api/webhooks/..."    # one channel only
set rsg_webhook_role "123456789012345678"                         # optional: role pinged on alerts
```

Channels: `core`, `character`, `inventory`, `voice`, `phone`, `taxi`, `pizza`, `newspaper`, `forklift`, `armouredvan`, `medcourier`, `bounty`, `tow`, `salvage`, `garbage`, `medic`, `deaths`, `firefighter`, `mechanic`, `police`, `anpr`, `sirens`, `jobcentre`, `housing`, `realestate`, `doorlock`, `chat`, `dj`, `drone`, `hunting`, `fishing`, `stashhouse`, `storerobbery`, `atmrobbery`, `streetdealer`, `outdoorweed`, `drugs`, `securityvan`, `cartheft`, `hotwire`, `getaway`, `smuggling`, `races`, `darts`, `golf`, `range`, `vending`, `storage`, `smoking`, `cooking`, `carmeet`, `chopshop`, `weaponplant`, `importexport`, `gangs`, `casinoheist`, `kortzheist`, `jewelheist`, `paletoheist`, `customs`, `carwash`, `weedshop`, `helitours`, `arcade`, `business`, `banking`, `admin`, `weather`, `economy`, `anticheat`, `dealership`, `garages`, `cctv`, `fuel`, `casino`, `reputation`, `screenshot`, `hud`. A channel uses its own URL, then the default one, so you can send everything to one Discord channel or give each resource its own. `rsg_inventory_webhook` and `rsg_admin_webhook` from older versions still work.

What an entry looks like: an embed with a title, colour by level (info blue, success green, warn yellow, alert red, admin purple), the player block (name and id, character and citizen id, job, Discord mention, license, position), the event fields and a timestamp. Discord mentions inside embeds never ping, and `@everyone` or `@here` in anything a player types is neutralised.

What core logs: players connecting and leaving (with the reason), characters loading and logging out, large money changes (`Config.Webhooks.MoneyMin`, and alert level from `MoneyAlert`), respawns, job changes, and start and stop of resources starting with `rsg-`.

Delivery: entries are grouped (up to 10 embeds per message, every `BatchSeconds`), a rate limit from Discord is waited out and retried, server errors are retried up to three times, and a deleted webhook is paused for five minutes. The queue holds `MaxQueue` entries per webhook; past that the oldest are dropped and a note is added to the next message. Only real Discord webhook URLs are accepted.

Options in `Config.Webhooks` (shared/config.lua): `Enabled`, `Username`, `Avatar`, `BatchSeconds`, `MaxQueue`, `IncludeIdentifiers`, `IncludeDiscord`, `IncludeCoords`, `PingOnAlert`, `LogConnections`, `MoneyMin`, `MoneyAlert`, `LogResources`, `Channels`, `Disabled` and `Legacy`. Turn off a whole channel with `Disabled = { voice = true }` or one event with `Disabled = { ['banking:deposit'] = true }`.

Command: `/webhooktest [channel]` (admin, or console) sends a test entry to one channel or all of them and tells you which have no webhook.

For your own resources (server side only):

```lua
exports['rsg-core']:Log('mychannel', 'event_name', {
    src = source,                 -- player who did it (optional)
    target = otherId,             -- another player involved (optional)
    title = 'Something happened',
    text = 'Longer description',  -- optional
    level = 'warn',               -- info, success, warn, alert or admin
    fields = { { name = 'Amount', value = '$500' }, { name = 'Note', value = 'text', inline = false } },
    ping = false,                 -- true pings rsg_webhook_role
})
```
Add the channel name to `Config.Webhooks.Channels` so `/webhooktest` knows it, and use `set rsg_webhook_mychannel`. Entries are English; text typed by players is cut and cleaned before it is sent.

## Economy helper
`@rsg-core/shared/economy.lua` (add it to `server_scripts`) gives a global `Economy` that talks to rsg-economy when it is running and does nothing when it is not: `Price(category, base, item)` (categories `shop`, `fare`, `service`; `shop` and `service` include the sales tax), `Collect(total, reason)` (moves the sales-tax part of a sale to the treasury), `Fee(kind, amount)` (`transfer` or `withdraw`), `Deposit(amount, reason)`, `Demand(item, count)` and `Treasury()`. `rsg-core:server:moneyChanged` now passes `(src, account, balance, amount, reason, resource)`.

## Needs sync
The hunger and thirst tick sends only the two values (`rsg-core:client:needs`) and updates `PlayerData.metadata` in place; the full record is sent only when something else changes.

## Colour blindness
Good and bad states use a teal and an orange (and a vermillion for solid buttons with white text) instead of green and red, so they stay apart for red-green colour blindness. State is also shown by a sign, symbol, label or position, not by colour alone.

## Health regeneration while starving (2.7.2)
`client/main.lua` checks hunger and thirst once a second. While either is 0 the player's native health recharge multiplier is 0, so `Config.StarveDamage` sticks; otherwise it is the game's default 1.0. Other scripts that change the recharge multiplier may conflict.

## Revive and needs (2.8.0)
`Revive(src, fillNeeds)`: with `fillNeeds` true hunger and thirst are set to 100 before the player is revived. Used by `/revive` and the rsg-admin Revive action. `/medrevive` keeps the needs as they are, and the hospital respawn only raises them to `Config.RespawnNeeds`.

## Notifications (2.11.0)
One notification system for the whole framework. Toasts and the history panel are drawn by rsg-core's NUI, which never takes input focus (the panel keeps push-to-talk working). `Config.Notify` holds the settings; players keep their own position, sound and do-not-disturb choice (client KVP).

### Client exports
```lua
exports['rsg-core']:Notify('Saved')                                  -- plain text, info
exports['rsg-core']:Notify('Saved', 'success', 3000)                 -- text, type, duration in ms
exports['rsg-core']:Notify({
    id = 'download',            -- optional: the same id replaces the toast instead of adding another
    title = 'Download',         -- up to 60 characters
    description = 'Starting',   -- up to 300 characters ('text' and 'message' also work)
    type = 'info',              -- info, success, warn, error
    duration = 5000,            -- ms; 0 stays until dismissed
    icon = 'money',             -- info, success, warn, error, bell, money, car, briefcase, heart, phone, mail, lock, star, shield
    position = 'top-right',     -- top-right, top-left, top, bottom-right, bottom-left, bottom (default: the player's choice)
    sound = false,              -- false for no sound
    priority = true,            -- shown even when the player is in do not disturb
    progress = true,            -- show the time-left bar
    value = 40,                 -- 0-100: a progress bar instead of the timer
})
exports['rsg-core']:NotifyUpdate('download', { description = 'Halfway', value = 50 })  -- change one still on screen; value 100 closes it after 2.5 s
exports['rsg-core']:NotifyDismiss('download')
exports['rsg-core']:NotifyClear()
exports['rsg-core']:OpenNotifications()          -- the history and settings panel
exports['rsg-core']:SetDoNotDisturb(true)        -- and IsDoNotDisturb()
```
Do not disturb hides info and success toasts (they still go to the history). Warnings, errors and `priority` notifications always show. Identical notifications without an id are merged into one with a counter (`Config.Notify.Stack`). Each corner shows at most `MaxVisible`; the oldest goes first.

### Server exports
All of them validate the target and clean the data; they return false or 0 when nothing was sent. A client can never trigger them.
```lua
exports['rsg-core']:Notify(src, data, kind, duration)       -- data is text or the table above
exports['rsg-core']:NotifyMany({ 1, 2, 3 }, data)           -- returns how many were reached
exports['rsg-core']:NotifyAll(data)
exports['rsg-core']:NotifyJob('police', data, includeHeld)  -- players working that job (includeHeld: everyone who holds it); returns how many
exports['rsg-core']:NotifyUpdate(src, id, data)
exports['rsg-core']:NotifyDismiss(src, id)
exports['rsg-core']:NotifyClear(src)
```
The old way still works: `TriggerClientEvent('rsg-core:client:notify', src, 'text')` (a string or a table). Anything that does not fit (unknown type, icon or position, too long, control characters) is corrected or dropped by `shared/notify.lua` before it reaches the NUI; text is shown as plain text only.

### Commands
- `/notifications` opens the history (last `Config.Notify.History`) and settings; `/dnd` toggles do not disturb. Both can be renamed or switched off (`Command`, `DndCommand`), and `Key` gives the panel a rebindable key.
- Staff (ace restricted): `/notify [id|all] [info|success|warn|error] [text]`. Logged to the Discord channel `core` (event `notify`, admin level) when `LogAdmin` is on. Exports are not logged.

### Notes
- `Config.Notify.Mode = 'feed'` falls back to the plain GTA feed.
- The sounds in `Config.Notify.Sounds` and the layout have not been checked in game. The toasts share the screen with rsg-hud, so pick the corner that suits your HUD.
- Types are told apart by icon shape and a text label as well as colour (red-green colour blind safe).
- New locale keys: `notify_*` (all 10 languages).

## 2.11.4: pizza delivery job
Added the job `pizza` (Pizza Rider) to `Config.Jobs` and the Discord channel `pizza` (`set rsg_webhook_pizza`), used by rsg-pizza.

## 2.11.5: tow truck job
Added the job `tow` (Tow Truck Driver) to `Config.Jobs` and the Discord channel `tow` (`set rsg_webhook_tow`), used by rsg-tow.


## 2.14.4: fixes

- A character whose working job or grade is no longer in `Config.Jobs` becomes unemployed on login. Before, the old job stayed active and could break the jobs panel.
- When the server does not confirm a death, the player is no longer stuck on the respawn screen: the death is reported again, or the player is let go when they are alive.

## 2.16.0: job centre
Junior, normal and senior ranks for `taxi`, `pizza`, `tow`, `salvage`, `garbage` and `mechanic`. Everybody who had one of these jobs is now a junior. New: `@rsg-core/shared/employment.lua` for jobs that work with rsg-jobcentre, the server event `rsg-core:server:heldJobsChanged (src)` when a player gets, loses or changes a held job, and the Discord channel `jobcentre`. Update rsg-banking to 2.0.2 at the same time.

## 2.18.0: characters that are offline
Server exports for staff tools (`server/offline.lua`). Both return true, or false and a reason (`online`, `busy`, `not_found`, `invalid`, `funds`, `max_jobs`, `not_held`, `failed`):
- `OfflineMoney(citizenid, 'cash', 'bank' or 'dirty', amount, reason)`: a negative amount takes money. Fires the server event `rsg-core:server:offlineMoneyChanged (citizenid, account, amount, reason, resource)`.
- `OfflineJob(citizenid, 'set', 'add' or 'remove', job, grade)`
A login waits for a change that is going on.

## 2.18.1: drones
Added the Discord channel `drone` (`set rsg_webhook_drone`), used by rsg-drone.

## 2.18.2: hunting
Added the Discord channel `hunting` (`set rsg_webhook_hunting`), used by rsg-hunting.

## 2.18.5: automatic balance
Comment only in `shared/economy.lua`: pass `'cost'` as the item to `Economy.Price('fare', ...)` when a player pays the amount (see rsg-economy 1.4.0).

## 2.18.6: chop shop
Added the Discord channel `chopshop` (`set rsg_webhook_chopshop`), used by rsg-chopshop.

## 2.19.0: weapons plant
Added the Discord channel `weaponplant` (`set rsg_webhook_weaponplant`), used by rsg-weaponplant.

## 2.19.5: garages
Added the Discord channel `garages` (`set rsg_webhook_garages`), used by rsg-garages.

## 2.19.6: security cameras
Added the Discord channel `cctv` (`set rsg_webhook_cctv`), used by rsg-cctv.

## 2.28.1: vending machines
Added the Discord channel `vending` (`set rsg_webhook_vending`), used by rsg-vending.

## 2.28.2: storage units
Added the Discord channel `storage` (`set rsg_webhook_storage`), used by rsg-storage.

## 2.29.1: smoking
Added the Discord channel `smoking` (`set rsg_webhook_smoking`), used by rsg-smoking.

## 2.29.6: cooking
Added the Discord channel `cooking` (`set rsg_webhook_cooking`), used by rsg-cooking.

## Support
https://buymeacoffee.com/rexshack · https://rexshack.tebex.store

## 2.11.1
Added the `hud` Discord channel (`set rsg_webhook_hud`), used by rsg-hud for server default layout changes.

## 2.11.2: fixes

- Item and money changes send only that part of the character record to the client (`rsg-core:client:patch`) instead of the whole record. `rsg-core:client:dataChanged` fires as before.
- `/medrevive` and `/medheal` are logged to the Discord `core` channel (event `medic`). Switch: `Config.LogMedic`.

## 2.11.3: taxi driver job
Added the job `taxi` (Taxi Driver) to `Config.Jobs`, used by the driver job in rsg-taxi.

## 2.11.6: player owned businesses
Added the Discord channel `business` (`set rsg_webhook_business`), used by rsg-business.

## 2.11.7: underwater salvage job
Added the job `salvage` (Salvage Diver) to `Config.Jobs` and the Discord channel `salvage` (`set rsg_webhook_salvage`), used by rsg-salvage.

## 2.11.8: stash house raids
Added the Discord channel `stashhouse` (`set rsg_webhook_stashhouse`), used by rsg-stashhouse.

## 2.12.0: medic job
Added the server event `rsg-core:server:playerDied (src)` and the Discord channel `medic` (`set rsg_webhook_medic`), used by rsg-medic.

## 2.13.0: garbage collection job
Added the job `garbage` (Garbage Collector) to `Config.Jobs` and the Discord channel `garbage` (`set rsg_webhook_garbage`), used by rsg-garbage.

## 2.13.1: store robberies
Added the Discord channel `storerobbery` (`set rsg_webhook_storerobbery`), used by rsg-storerobbery.

## 2.13.2: street dealers
Added the Discord channel `streetdealer` (`set rsg_webhook_streetdealer`), used by rsg-streetdealer.

## 2.13.3: security vans
Added the Discord channel `securityvan` (`set rsg_webhook_securityvan`), used by rsg-securityvan.

## 2.13.4: car theft to order
Added the Discord channel `cartheft` (`set rsg_webhook_cartheft`), used by rsg-cartheft.

## 2.13.5: casino heist
Added the Discord channel `casinoheist` (`set rsg_webhook_casinoheist`), used by rsg-casinoheist.

## 2.14.0: medic commands
`Config.MedicCooldown` and `Config.MedicDutyOnly` limit `/medrevive` and `/medheal`. With rsg-medic open for hiring, anybody could sign up and revive friends at once and without going on duty.

## 2.14.1: jewel store heist
Added the Discord channel `jewelheist` (`set rsg_webhook_jewelheist`), used by rsg-jewelheist.

## 2.14.2: Paleto Bay bank heist
Added the Discord channel `paletoheist` (`set rsg_webhook_paletoheist`), used by rsg-paletoheist.

## 2.14.3: car customs
Added the Discord channel `customs` (`set rsg_webhook_customs`), used by rsg-customs.

## 2.15.0: mechanic job
Added the job `mechanic` and the Discord channel `mechanic` (`set rsg_webhook_mechanic`), used by rsg-mechanic.

## 2.15.1: police job
Added the Discord channel `police` (`set rsg_webhook_police`), used by rsg-police. The job `police` was already there.

## 2.17.0: housing and estate agents
Added the job `realestate` (Junior Agent, Agent, Senior Agent), used by rsg-realestate, the Discord channels `housing` and `realestate` (`set rsg_webhook_housing`, `set rsg_webhook_realestate`) and the notification icon `home`.

## 2.17.1: door locks
Added the Discord channel `doorlock` (`set rsg_webhook_doorlock`), used by rsg-doorlock.

## 2.17.2: chat
Added the Discord channel `chat` (`set rsg_webhook_chat`), used by rsg-chat.

## 2.17.3: drug labs
Added the Discord channel `drugs` (`set rsg_webhook_drugs`), used by rsg-drugs.

## 2.17.4: DJ system
Added the Discord channel `dj` (`set rsg_webhook_dj`), used by rsg-nightclubs.

## 2.18.3: economy
The server event `rsg-core:server:offlineMoneyChanged (citizenid, account, amount, reason, resource)` now also fires for the money of a new character (`character:start`) and of a deleted one (`character:deleted`, negative), so rsg-economy sees it. Other resources can trigger it for money that appears or disappears outside the cash and bank of an online player. Reasons starting with `refund` lower the money removed; only `transfer` is neutral.

## 2.18.4: start money once
`Config.StartMoney` is given once per character slot of a player (table `rsg_start_money`, made on start, also in `sql/rsg-core.sql`). Characters that exist already count. A new character in a slot that was used before starts with $0. To give a player the start money again, delete their row in that table. `Config.StartMoneyOnce = false` turns the rule off.

## 2.19.1: import and export company
Added the Discord channel `importexport` (`set rsg_webhook_importexport`), used by rsg-importexport.

## 2.19.2: fixes
- A key bound to `/jobs` or to the notification panel no longer opens it while you type on another page.

## 2.19.3: gangs
Added the Discord channel `gangs` (`set rsg_webhook_gangs`), used by rsg-gangs.

## 2.19.4: fishing
Added the Discord channel `fishing` (`set rsg_webhook_fishing`), used by rsg-fishing.

## 2.19.7: Kortz Center heist
Added the Discord channel `kortzheist` (`set rsg_webhook_kortzheist`), used by rsg-kortzheist.

## 2.20.0: firefighter job
Added the job `fire` (Fire Department: Recruit, Firefighter, Captain) and the Discord channel `firefighter` (`set rsg_webhook_firefighter`), used by rsg-firefighter.

## 2.20.1: getaway driver
Added the Discord channel `getaway` (`set rsg_webhook_getaway`), used by rsg-getaway.

## 2.21.0: newspaper round and forklift jobs
Added the jobs `newspaper` (Newspaper Rider) and `forklift` (Forklift Driver) to `Config.Jobs`, and the Discord channels `newspaper` and `forklift` (`set rsg_webhook_newspaper`, `set rsg_webhook_forklift`), used by rsg-newspaper and rsg-forklift.

## 2.22.0: dirty money
Crimes pay dirty money: a third account, `dirty`, next to `cash` and `bank`. No shop, bank, dealership or estate agent takes it. rsg-carwash washes it.
- **One switch:** `Config.DirtyMoney.Enabled`. With `false`, crimes pay ordinary cash again, and dirty money players still have turns into cash.
- `AddMoney` puts every payment whose reason starts with an entry of `Config.DirtyMoney.Reasons` (`crime:`) in the account `dirty`. A crime needs no change of its own. Keep a reason clean with `Config.DirtyMoney.Except`, for example `['crime:streetdealer'] = true`.
- `AddMoney`, `RemoveMoney`, `GetMoney` and `OfflineMoney` know the account `dirty`. `exports['rsg-core']:DirtyMoney()` tells whether it is on.
- Players are told that their money is dirty at most every 15 minutes (`NotifyMinutes`).
- Update rsg-inventory (2.19.0) and rsg-economy (1.7.0) together with this version.
- New Discord channel `carwash` (`set rsg_webhook_carwash`), used by rsg-carwash.

## 2.22.1
New Discord channel `weedshop` (`set rsg_webhook_weedshop`), used by rsg-weedshop.

## 2.22.2
New Discord channel `helitours` (`set rsg_webhook_helitours`), used by rsg-helitours.

## 2.23.0: armoured van and medicine courier jobs
Added the jobs `armouredvan` (Armoured Van Driver) and `medcourier` (Medicine Courier) to `Config.Jobs`, and the Discord channels `armouredvan` and `medcourier` (`set rsg_webhook_armouredvan`, `set rsg_webhook_medcourier`), used by rsg-armouredvan and rsg-medcourier. If you keep your own config, add them there.

## 2.23.1: weapon smuggling
Added the Discord channel `smuggling` (`set rsg_webhook_smuggling`), used by rsg-smuggling.

## 2.23.2: races
Added the Discord channel `races` (`set rsg_webhook_races`), used by rsg-races.

## 2.23.3: number plate recognition
Added the Discord channel `anpr` (`set rsg_webhook_anpr`), used by rsg-anpr.

## 2.24.0: money for characters who left
New server export `PayCharacter(citizenid, account, amount, reason)`: pays a character who may have left while a resource waited for the database. Somebody who plays gets the money at once; otherwise it goes into the saved record as soon as that is free (the last save, or a login that is going on). `OfflineMoney` refuses the first 5 seconds after somebody left, so it could not do this. Returns true when it is paid or on its way. When it cannot be paid in the end, that is in the console and in the Discord channel `core` (event `unpaid`).

## 2.24.1: car meet
Added the Discord channel `carmeet` (`set rsg_webhook_carmeet`), used by rsg-carmeet.

## 2.24.2: locked street cars
Added the Discord channel `hotwire` (`set rsg_webhook_hotwire`), used by rsg-hotwire.

## 2.24.3: siren control
Added the Discord channel `sirens` (`set rsg_webhook_sirens`), used by rsg-sirens.

## 2.25.0: flipped cars
A car, truck or trailer on its roof or side can be pushed back onto its wheels. Stand next to it on foot, hold Left Alt, aim at the car, left click and choose "Push back onto its wheels". It takes 6 seconds; X stops it. Without rsg-target there is an E prompt instead. Settings: `Config.Flip`.

- Everybody can do it, for any car. It costs nothing and repairs nothing: damage stays for a mechanic. People may still be inside.
- Refused: bikes, boats, aircraft and trains, a car that still moves, is attached to something or is under water, and players who are dead, cuffed or in a vehicle.
- The server checks distance, angle, speed, the pushing time and a cooldown per car (`Cooldown`), then asks the player whose game controls the car to turn it over (client event `rsg-core:client:flip`).
- Discord log: channel `core`, event `flip` (switch: `Config.Flip.Log`).

## 2.26.0: death cam
While a player is down they can look around: the mouse or the right stick turns the camera around their own body, and the mouse wheel moves it closer or farther away. Settings: `Config.DeathCam` (`Enabled = false` brings the game's fixed camera back).

- The camera stays with the body (at most `MaxDistance` metres, plus `VehicleExtra` inside a vehicle) and stops at walls, the ground and objects. Vehicles do not block it.
- It ends on every revive, on the hospital respawn and on logout. E to respawn, the chat and push-to-talk are not touched. The camera holds still while a menu or the chat has the mouse.
- When another resource shows its own camera, the death cam waits until that one is gone. It is also off while staff spectate.
- It runs on the player's own game only; there is nothing to log and no server part. Code: `client/deathcam.lua`.

## 2.27.0: death log
Every death the server accepts is written to the table `rsg_deaths` (created automatically, also in `sql/rsg-core.sql`) and to the Discord channel `deaths`, event `death`. A character who logs in while still down is not logged a second time. Code: `server/deaths.lua`.

- Convar: `set rsg_webhook_deaths "https://discord.com/api/webhooks/..."`. Without it deaths go to `rsg_webhook_core`, where they were before, and then to `rsg_webhook`. The event `core:death` no longer exists; to silence deaths use `Config.DeathLog.Discord = false`.
- `Config.DeathLog`: `Enabled`, `Discord`, `KeepDays` (90; older rows are deleted on start, 0 keeps them).
- Causes: `weapon`, `animal`, `vehicle` (hit by one), `crash` (inside a vehicle), `explosion`, `fire`, `fall`, `drown`, `starve`, `staff` (`/kill` or the Kill button), `unknown`.
- Killer: `player`, `npc`, `self`, `staff` or empty. It is only given for a weapon, animal, vehicle, crash, explosion or fire, because the game can still name an older attacker after a fall or drowning.
- The server reads cause and killer itself. Only when it sees neither, it uses what the victim's game reported, and then the killer is marked as not confirmed, because a modified game could name anybody.
- Discord colours: yellow when another player did it, purple for staff, blue for the rest.
- Server exports: `GetDeaths(search, page, playersOnly)` returns up to 50 rows, newest first, and whether there are more. `Kill(src, by)` kills a player for staff and logs who did it (`by` is a server ID, 0 for the console). `Log` takes the new option `targetName`, the heading of the target block.

## 2.27.1: darts
Added the Discord channel `darts` (`set rsg_webhook_darts`), used by rsg-darts.

## 2.27.2: golf
Added the Discord channel `golf` (`set rsg_webhook_golf`), used by rsg-golf.

## 2.29.0: no cinematic view
Players can no longer use the cinematic view: the key in vehicles (R, or B on a controller) does nothing, and the camera no longer starts to pan around by itself when a player stands still or rides along. The normal camera views (V) are not changed. Setting: `Config.BlockCinematicView` (`false` brings it back).

- It applies to every player, staff too. It runs on the player's own game, so there is nothing to log. Code: `client/cinematic.lua`.
- Control 80 is disabled every frame. A resource that wants that key reads it with `IsDisabledControlJustPressed(0, 80)`, as rsg-forklift does for its fork camera.
- Cameras of other resources (death cam, security cameras, drones) are not affected.

## 2.29.2: shooting range
Added the Discord channel `range` (`set rsg_webhook_range`), used by rsg-range.

## 2.29.3: drone shows
Added the Discord channel `droneshow` (`set rsg_webhook_droneshow`), used by rsg-droneshow.

## 2.29.4: arcades
Added the Discord channel `arcade` (`set rsg_webhook_arcade`), used by rsg-arcade.

## 2.29.5: outdoor weed
Added the Discord channel `outdoorweed` (`set rsg_webhook_outdoorweed`), used by rsg-outdoorweed.

## 2.29.7: ATM robberies
Added the Discord channel `atmrobbery` (`set rsg_webhook_atmrobbery`), used by rsg-atmrobbery.

## 2.29.8: bounty hunting job
Added the job `bountyhunter` (Bounty Hunter) to `Config.Jobs` and the Discord channel `bounty` (`set rsg_webhook_bounty`), used by rsg-bounty. If you keep your own config, add them there.
