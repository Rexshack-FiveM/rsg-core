# rsg-core documentation

> **For FiveM for GTA V Enhanced only.** Not tested on FiveM Legacy, and not for RedM.

## Overview
Player data, money, jobs, hunger and thirst, saving, respawn and callbacks.

## Configuration
Settings: `shared/config.lua`. Language: `setr rsg_locale "en"`.

## API
Server exports: `GetPlayerData(src)`, `AddMoney/RemoveMoney(src, account, amount)`, `SetJob(src, name, grade)`, `AddNeed(src, need, amount)`, `SetMetadata(src, key, value)`, `Logout(src)`, `Save(src)`. `GetCharacters`, `CreateCharacter`, `DeleteCharacter`, `Login`, `SetItems` and `SetAppearance` are for the other framework resources.

Client exports: `GetPlayerData()`, `Notify(msg)`.

Server event: `rsg-core:server:moneyChanged (src, account, balance, change)` fires after every money change (rsg-inventory uses it to keep the cash item in step).

Commands (ace restricted): `/givemoney`, `/setjob`, `/tpm`.

## Teleport to waypoint
Set a waypoint on the map, then type `/tpm`. If you are driving, the vehicle comes with you; as a passenger you teleport alone. Over water you arrive at the surface. If no ground or water is found, you are returned to where you started.

## Health and death
- Health and death are saved with the character, so relogging does not heal or revive.
- While hunger or thirst is 0 the player takes damage until they eat or drink.
- A downed player waits for a medic, or presses E to respawn after `RespawnSeconds`.
- Medic commands (job in `MedicJobs`): `/medrevive`, `/medheal` on the closest player. Admin: `/revive [id]`, `/kill [id]` (no id means yourself).
- Server export: `Revive(src)`. A custom character resource must trigger the client event `rsg-core:client:spawned` after placing the player.

## Database
`rsg_characters`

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
