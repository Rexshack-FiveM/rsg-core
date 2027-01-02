# rsg-core

> **For FiveM for GTA V Enhanced only.** Not tested on FiveM Legacy, and not for RedM.

Player data, money, jobs, hunger and thirst, health, death and medic revive, saving, respawn and callbacks.

Requires oxmysql. Add `ensure rsg-core` to server.cfg after its dependencies. Tables are created automatically; `sql/rsg-core.sql` is the manual option.

Admins can teleport to their map waypoint with `/tpm`.

Admins can control traffic, pedestrian and animal density live with `/density`. See DOCS.md.

Admins can turn fighting between players on and off with `/pvp on` and `/pvp off`. See DOCS.md.

Settings: `shared/config.lua`. Language: `setr rsg_locale "en"`.

See DOCS.md for the API.

See DOCS.md for saving, health and medic commands.

Checks RSG resources for updates on start and with `/rsgversion`. See DOCS.md.

## Multi job
Players can hold up to `Config.MultiJob.MaxJobs` jobs (default 3) and switch between them with `/jobs`. Staff use `/setjob`, `/addjob` and `/removejob` or the rsg-admin Set job action. Pay and job features follow the job being worked. See DOCS.md.

## Discord log
One shared webhook system for every RSG resource: `set rsg_webhook "https://discord.com/api/webhooks/..."` in server.cfg (or one `rsg_webhook_<channel>` per resource), `/webhooktest` to check. Core logs joins and leaves, logins, large money changes, respawns, job changes (deaths have their own channel, `deaths`) and resource starts. See DOCS.md.

## 2.7.2: starvation damage no longer regenerates
GTA's native health regeneration refilled players to about 50% health while starving or dehydrated. It is now switched off (`SetPlayerHealthRechargeMultiplier` 0) while hunger or thirst is 0 and restored once both are above 0.

## 2.8.0: staff revive refills food and water
`/revive` and the rsg-admin Revive button now set hunger and thirst to 100 as well as health. `exports['rsg-core']:Revive(src, fillNeeds)` takes the new optional second argument (default false, so the medic revive and the hospital respawn are unchanged).

## 2.11.0: notification system
`exports['rsg-core']:Notify` now draws stacked toasts (info, success, warning, error) in the top right, with an icon, a title and text, a time-left bar, a sound, a x2/x3 counter for repeats and a dismiss button. Players open a history and settings panel with `/notifications` (position, sound, do not disturb) and toggle do not disturb with `/dnd`. Plain strings still work, so no existing resource needs changing. Other resources can send from the client or the server, to one player, a list, everyone or a job, and can update a notification that is still on screen (progress bars, countdowns). Staff use `/notify [id|all] [type] [text]`. Settings: `Config.Notify`. See DOCS.md.

## 2.11.2: fixes

- Item and money changes send only that part of the character record to the client (`rsg-core:client:patch`) instead of the whole record. `rsg-core:client:dataChanged` fires as before.
- `/medrevive` and `/medheal` are logged to the Discord `core` channel (event `medic`). Switch: `Config.LogMedic`.

## 2.14.4: fixes

- A character whose working job or grade is no longer in `Config.Jobs` becomes unemployed on login. Before, the old job stayed active and could break the jobs panel.
- When the server does not confirm a death, the player is no longer stuck on the respawn screen: the death is reported again, or the player is let go when they are alive.

## 2.16.0: job centre
Junior, normal and senior ranks for `taxi`, `pizza`, `tow`, `salvage`, `garbage` and `mechanic`. Everybody who had one of these jobs is now a junior. New: `@rsg-core/shared/employment.lua` for jobs that work with rsg-jobcentre, the server event `rsg-core:server:heldJobsChanged (src)` when a player gets, loses or changes a held job, and the Discord channel `jobcentre`. Update rsg-banking to 2.0.2 at the same time.

## 2.18.1: drones
Added the Discord channel `drone` (`set rsg_webhook_drone`), used by rsg-drone.

## 2.18.2: hunting
Added the Discord channel `hunting` (`set rsg_webhook_hunting`), used by rsg-hunting.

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


## 2.29.0: no cinematic view
Players can no longer use the cinematic view: the key in vehicles (R, or B on a controller) does nothing, and the camera no longer starts to pan around by itself when a player stands still or rides along. The normal camera views (V) are not changed. Setting: `Config.BlockCinematicView` (`false` brings it back).

## 2.29.6: cooking
Added the Discord channel `cooking` (`set rsg_webhook_cooking`), used by rsg-cooking.

## Support
https://buymeacoffee.com/rexshack · https://rexshack.tebex.store

## 2.11.1
Added the `hud` Discord channel (`set rsg_webhook_hud`), used by rsg-hud for server default layout changes.

## 2.11.3: taxi driver job
Added the job `taxi` (Taxi Driver) to `Config.Jobs`, used by the driver job in rsg-taxi.

## 2.11.4: pizza delivery job
Added the job `pizza` (Pizza Rider) to `Config.Jobs` and the Discord channel `pizza` (`set rsg_webhook_pizza`), used by rsg-pizza.

## 2.11.5: tow truck job
Added the job `tow` (Tow Truck Driver) to `Config.Jobs` and the Discord channel `tow` (`set rsg_webhook_tow`), used by rsg-tow.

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
`/medrevive` and `/medheal` have a cooldown (`Config.MedicCooldown`, 30 seconds). When rsg-medic runs they only work for medics who are on duty (`Config.MedicDutyOnly`).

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

## 2.26.0: death cam
While a player is down they can look around: the mouse or the right stick turns the camera around their own body, and the mouse wheel moves it closer or farther away. Settings: `Config.DeathCam` (`Enabled = false` brings the game's fixed camera back).

## 2.27.0: death log
Every player death is saved in the table `rsg_deaths` and posted to Discord: who died, the cause, the weapon, who did it and from how far, and where. Staff read it in the Deaths tab of rsg-admin 1.18.0. Give it its own Discord channel with `set rsg_webhook_deaths "https://discord.com/api/webhooks/..."` in server.cfg; without that it uses `rsg_webhook_core`, then `rsg_webhook`. Check it with `/webhooktest deaths`. Settings: `Config.DeathLog`. If you keep your own config, add `Config.DeathLog` and the channel `deaths`. Update rsg-admin to 1.18.0 at the same time.

## 2.27.1: darts
Added the Discord channel `darts` (`set rsg_webhook_darts`), used by rsg-darts.

## 2.27.2: golf
Added the Discord channel `golf` (`set rsg_webhook_golf`), used by rsg-golf.

## 2.28.0: PVP switch
Admins can stop players from hurting each other, for the whole server, with `/pvp on` and `/pvp off` or in rsg-admin 1.19.0. PVP is on by default, and this version is also the first that turns it on itself instead of leaving it to the game. Settings: `Config.Pvp`.

## 2.29.1: smoking
Added the Discord channel `smoking` (`set rsg_webhook_smoking`), used by rsg-smoking.

## 2.29.2: shooting range
Added the Discord channel `range` (`set rsg_webhook_range`), used by rsg-range.

## 2.29.4: arcades
Added the Discord channel `arcade` (`set rsg_webhook_arcade`), used by rsg-arcade.

## 2.29.5: outdoor weed
Added the Discord channel `outdoorweed` (`set rsg_webhook_outdoorweed`), used by rsg-outdoorweed.

## 2.29.7: ATM robberies
Added the Discord channel `atmrobbery` (`set rsg_webhook_atmrobbery`), used by rsg-atmrobbery.

## 2.29.8: bounty hunting job
Added the job `bountyhunter` (Bounty Hunter) to `Config.Jobs` and the Discord channel `bounty` (`set rsg_webhook_bounty`), used by rsg-bounty. If you keep your own config, add them there.

## License
Copyright (C) 2026 RexShack. Released under the [GNU General Public License v3.0](LICENSE) (GPLv3).
