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

## Multi job
Players can hold up to `Config.MultiJob.MaxJobs` jobs (default 3) and switch between them with `/jobs`. Staff use `/setjob`, `/addjob` and `/removejob` or the rsg-admin Set job action. Pay and job features follow the job being worked. See DOCS.md.

## Discord log
One shared webhook system for every RSG resource: `set rsg_webhook "https://discord.com/api/webhooks/..."` in server.cfg (or one `rsg_webhook_<channel>` per resource), `/webhooktest` to check. Core logs joins and leaves, logins, large money changes, deaths, job changes and resource starts. See DOCS.md.
