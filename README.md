# rsg-core

> **For FiveM for GTA V Enhanced only.** Not tested on FiveM Legacy, and not for RedM.

Player data, money, jobs, hunger and thirst, health, death and medic revive, saving, respawn and callbacks.

Requires oxmysql. Add `ensure rsg-core` to server.cfg after its dependencies. Tables are created automatically; `sql/rsg-core.sql` is the manual option.

Admins can teleport to their map waypoint with `/tpm`.

Admins can control traffic, pedestrian and animal density live with `/density`. See DOCS.md.

Settings: `shared/config.lua`. Language: `setr rsg_locale "en"`.

See DOCS.md for the API.

See DOCS.md for saving, health and medic commands.

Checks RSG resources for updates on start and with `/rsgversion`. See DOCS.md.
