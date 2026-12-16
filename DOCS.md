# rsg-core documentation

> **For FiveM for GTA V Enhanced only.** Not tested on FiveM Legacy, and not for RedM.

## Overview
Player data, money, jobs, hunger and thirst, saving, respawn and callbacks.

## Configuration
Settings: `shared/config.lua`. Language: `setr rsg_locale "en"`.

## API
Server exports: `GetPlayerData(src)`, `AddMoney/RemoveMoney(src, account, amount)`, `SetJob(src, name, grade)`, `AddNeed(src, need, amount)`, `SetMetadata(src, key, value)`, `Logout(src)`, `Save(src)`. `GetCharacters`, `CreateCharacter`, `DeleteCharacter`, `Login` and `SetItems` are for the other framework resources.

Client exports: `GetPlayerData()`, `Notify(msg)`.

Commands (ace restricted): `/givemoney`, `/setjob`.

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
