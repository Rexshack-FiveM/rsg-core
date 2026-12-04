# rsg-core 0.1.0 - Technical Documentation

> **Platform: FiveM for GTA V Enhanced only.** You need the Enhanced server (Cfx Server, `cfx-server`), and players need GTA V Enhanced and the FiveM for GTA V Enhanced client. This is not built for FiveM Legacy. Enhanced is in early access, and the framework has not yet been tested on a live server.

## Summary
Core of the RSG Framework for FiveM for GTA V Enhanced. It holds loaded characters, money, jobs, hunger and thirst, callbacks and item definitions. The server is authoritative and other resources use `GetCoreObject`.

| | |
|---|---|
| Version | 0.1.0 |
| Platform | FiveM for GTA V Enhanced (not Legacy) |
| Dependencies | oxmysql |
| Optional | None |
| Database tables | rsg_characters |
| Exports | `GetCoreObject` |
| Commands | /givemoney, /setjob, /logout |
| Interface | None (game feed notifications) |

## Contents
1. [Installation](#1-installation)
2. [Architecture](#2-architecture)
3. [How it works](#3-how-it-works)
4. [Configuration](#4-configuration)
5. [Items and commands](#5-items-and-commands)
6. [Exports](#6-exports)
7. [Events and callbacks](#7-events-and-callbacks)
8. [Data and database](#8-data-and-database)
9. [Security](#9-security)
10. [Integration examples](#10-integration-examples)
11. [Localisation](#11-localisation)
12. [Server owner how-tos](#12-server-owner-how-tos)
13. [Troubleshooting](#13-troubleshooting)
14. [Known limitations](#14-known-limitations)

## 1. Installation
1. Install and start oxmysql with a working `mysql_connection_string`.
2. Add to server.cfg, in this order:
```
setr rsg_locale en
ensure oxmysql
ensure rsg-core
ensure rsg-character
ensure rsg-inventory
add_ace group.admin rsg.admin allow
add_principal identifier.license:YOUR_LICENSE group.admin
```
3. Tables are created automatically. Manual option: set `Config.AutoCreateTables = false` and import `sql/rsg-core.sql`.

## 2. Architecture
| File | Side | Purpose |
|---|---|---|
| config.lua | shared | Settings |
| shared/main.lua | shared | Core object and export |
| shared/items.lua, jobs.lua | shared | Item and job definitions |
| shared/locale.lua | shared | `L(key, ...)` helper |
| server/database.lua | server | Table creation |
| server/main.lua | server | Lookups, callbacks, useable items |
| server/player.lua | server | Login, logout, saving, money, job, needs |
| server/commands.lua | server | Admin commands |
| client/main.lua | client | Player data, callbacks, notify |

## 3. How it works
`Login(src, citizenid)` checks the row belongs to the player's license, builds the player object and sets the `isLoggedIn` state bag. Characters are saved every `SaveInterval` minutes, on disconnect, on logout and when the resource stops. Every `NeedsInterval` minutes hunger and thirst drop by the configured rates, never below 0.

## 4. Configuration
| Option | Default | Description |
|---|---|---|
| AutoCreateTables | true | Create tables on start |
| StartingMoney | cash 500, bank 5000 | New character balances; also defines money types |
| DefaultSpawn | -1037.74, -2737.97, 20.17, 327.0 | First spawn |
| SaveInterval | 5 | Minutes between saves |
| NeedsInterval | 5 | Minutes between needs loss |
| HungerRate | 4 | Hunger lost per interval |
| ThirstRate | 5 | Thirst lost per interval |

## 5. Items and commands
Items are defined in `shared/items.lua` (label, weight in grams, stack, useable, image, description). Jobs are in `shared/jobs.lua`.

| Command | Permission |
|---|---|
| `/givemoney id cash\|bank amount` | ace `rsg.admin` or console |
| `/setjob id job grade` | ace `rsg.admin` or console |
| `/logout` | ace `rsg.admin`, in game only |

## 6. Exports
`exports['rsg-core']:GetCoreObject()` returns `{ Config, Shared = { Items, Jobs }, Functions }`.

Server functions: `GetLicense(src)`, `GetPlayer(src)`, `GetPlayers()`, `GetPlayerByCitizenId(id)`, `Notify(src, message, kind)`, `CreateCallback(name, handler)`, `CreateUseableItem(name, handler)`, `UseItem(src, item)`, `HasPermission(src)`, `Login(src, citizenid)`, `Logout(src)`, `Save(src)`.

Client functions: `GetPlayerData()`, `TriggerCallback(name, cb, ...)`, `Notify(message, kind)`.

Player object: `PlayerData`, and `Functions.SetPlayerData(key, value)`, `SetMetaData(key, value)`, `AddMoney(type, amount, reason)`, `RemoveMoney(type, amount, reason)`, `GetMoney(type)`, `SetJob(name, grade)`, `Save()`. Money and job functions return true or false. `PlayerData` is a copy when read from another resource, so change it only through these functions.

## 7. Events and callbacks
| Name | Direction | Arguments |
|---|---|---|
| rsg-core:server:playerLoaded | server local | src |
| rsg-core:server:playerUnloaded | server local | src |
| rsg-core:server:moneyChanged | server local | src, type, amount, add/remove, reason |
| rsg-core:server:jobChanged | server local | src, job |
| rsg-core:client:playerLoaded | to client | PlayerData |
| rsg-core:client:playerData | to client | PlayerData |
| rsg-core:client:playerUnloaded | to client | none |
| rsg-core:client:notify | to client | message, kind |
| rsg-core:server:callback | internal | name, id, ... |
| rsg-core:client:callback | internal | id, ... |

No NUI callbacks.

## 8. Data and database
Table `rsg_characters`: citizenid, license, slot, charinfo, money, job, metadata, position, skin, inventory, last_updated. All structured values are JSON.

## 9. Security
Money amounts must be finite and not negative. Login checks ownership and blocks double logins. Callbacks are callable by any client, so every handler must check its own permissions and arguments.

## 10. Integration examples
```lua
-- server
local Core = exports['rsg-core']:GetCoreObject()
Core.Functions.CreateCallback('my:buy', function(src, cb)
    local player = Core.Functions.GetPlayer(src)
    cb(player ~= nil and player.Functions.RemoveMoney('cash', 10, 'my-shop'))
end)
-- client
Core.Functions.TriggerCallback('my:buy', function(ok) print(ok) end)
```

## 11. Localisation
en, de, el, es, fr, ja, nl, pl, pt-br, ro. Set with `setr rsg_locale de` in server.cfg (default en). Translations are machine-written and not checked by native speakers.

## 12. Server owner how-tos
Add an item: add a line to `shared/items.lua` and a PNG to `rsg-inventory/html/images`. Add a job: add it to `shared/jobs.lua`. Restart the server.

## 13. Troubleshooting
| Problem | Cause / fix |
|---|---|
| Characters never load | Check oxmysql started before rsg-core and the connection string |
| No permission on commands | Add the `rsg.admin` ace shown in Installation |

## 14. Known limitations
- Not yet run on a live FiveM for GTA V Enhanced server.
- FiveM Legacy is not a target and is not supported.
- Do not restart rsg-core with players online; they must reconnect and dependent resources must restart.
- No paychecks, duty toggle, death/respawn handling or hunger/thirst HUD. With spawnmanager autospawn off, a dead player stays dead until they reconnect or another resource revives them.
- Hunger and thirst have no gameplay effect at 0.
- Item and job labels are English only.

Support: https://rexshack.tebex.store
