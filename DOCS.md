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

## Database
`rsg_characters`

## Languages
en, de, el, es, fr, ja, nl, pl, pt-br, ro

## Known limitations
Not yet run on a live Enhanced server. Item labels are not translated.
