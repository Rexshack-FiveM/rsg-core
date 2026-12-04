# rsg-core

> **Platform: FiveM for GTA V Enhanced only.** You need the Enhanced server (Cfx Server, `cfx-server`), and players need GTA V Enhanced and the FiveM for GTA V Enhanced client. This is not built for FiveM Legacy. Enhanced is in early access, and the framework has not yet been tested on a live server.

Core of the RSG Framework for FiveM for GTA V Enhanced: characters, money, jobs, needs, callbacks and items.

## Install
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

Full details are in [DOCS.md](DOCS.md).

## Support
- https://buymeacoffee.com/rexshack
- https://rexshack.tebex.store
