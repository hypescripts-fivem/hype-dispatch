<div align="center">

<img src="tebex/thumbnail-1920x1080.png" alt="hype-dispatch" width="100%">

# hype-dispatch

**Automatic crime alerts and 911 calls for FiveM**

Shootings, fights, vehicle theft, explosions and injured players are reported to police and EMS
the way linden_outlawalert did it, and every alert also opens a dispatch call in your MDT.

![FiveM](https://img.shields.io/badge/FiveM-cerulean-f40552?style=flat-square)
![Lua](https://img.shields.io/badge/Lua-5.4-2c2d72?style=flat-square&logo=lua)
![Frameworks](https://img.shields.io/badge/ESX%20·%20QB%20·%20QBX-auto%20detected-3b82f6?style=flat-square)
![Version](https://img.shields.io/badge/version-1.0.0-22c55e?style=flat-square)
![License](https://img.shields.io/badge/license-GPL--3.0-eab308?style=flat-square)

[Features](#features) · [Installation](#installation) · [Configuration](#configuration) · [Controls](#controls) · [Developers](#developers)

</div>

---

## Features

| | |
| --- | --- |
| **Crime detection** | Shootings, drive-bys, fights, vehicle break-ins, carjackings and explosions are picked up automatically, with the street, suspect gender, weapon type and the vehicle's plate, model and colour. |
| **NPC witnesses** | Most alerts are only sent if NPCs nearby see it. More people around means a higher chance, night (21:00 to 05:00) lowers it. Every alert has its own chance and cooldown. |
| **Injured players** | EMS get an alert when a player goes down. A downed player can also call EMS with <kbd>G</kbd>, no witnesses needed. |
| **Officer down** | An on-duty officer going down always alerts police and EMS, with a pulsing card that stays twice as long. |
| **911 / 311** | Players call police with `/911` and EMS with `/311`. The message, caller name and phone number (`qbx_core`, `qb-core`) are attached. |
| **Alert cards** | Cards in the top right with code, title, street, distance, plate and colour swatches, a countdown bar and a sound. Up to 5 at once. |
| **Map blips** | Every alert gets its own blip sprite and colour. It stays for 60 seconds, then fades out. |
| **Respond key** | <kbd>Y</kbd> sets a GPS waypoint to the latest alert, marks the card as responding and attaches you to the MDT call if your MDT supports it. |
| **MDT calls** | Every alert opens a call in `hype-mdt`, `wasabi_mdt`, `redutzu-mdt` or `lb-tablet`. Other MDTs can be added as an adapter. |
| **Duty aware** | Only on-duty police and EMS receive alerts, and on-duty police and EMS don't trigger alerts themselves. |
| **Server checks** | Alert types, cooldowns and text are checked on the server, and reported positions more than 80 m from the player are replaced with the player's position. |

**Alerts**

| Alert | Code | Sent to | Trigger |
| --- | --- | --- | --- |
| Shots fired | 10-13 | Police | Shooting on foot (no suppressor, not a blacklisted weapon) |
| Drive-by shooting | 10-13 | Police | Shooting from a car or bike |
| Fight in progress | 10-10 | Police | Hitting someone in melee |
| Vehicle break-in | 10-16 | Police | Getting into the driver seat of a locked car or one with its alarm going off |
| Carjacking | 10-16 | Police | Pulling an NPC out of the driver seat |
| Explosion | 10-80 | Police + EMS | Any explosion caused by a player |
| Person injured | 10-52 | EMS | A player dies, or presses <kbd>G</kbd> while down |
| Officer down | 10-99 | Police + EMS | An on-duty officer dies |
| 911 call | 911 | Police | `/911 [message]` |
| Medical emergency call | 911 | EMS | `/311 [message]` |

## Requirements

| Type | Supported | Notes |
| --- | --- | --- |
| Required | [`ox_lib`](https://github.com/overextended/ox_lib/releases/latest) | The only hard dependency |
| Framework | `qbx_core`, `qb-core`, `es_extended` | Detected automatically |
| MDT | `hype-mdt`, `wasabi_mdt`, `redutzu-mdt`, `lb-tablet` | Optional, without one only the on-screen alerts are shown |
| Notifications | `ox_lib`, `okokNotify`, `ps-ui` | Picked automatically |

## Installation

**1. Download** or clone this repository and place it in your `resources` folder.

**2. Start it** in `server.cfg`, after its dependencies:

```cfg
setr ox:locale "en"     # en, tr, de, es, fr, pt, ar, zh, hi, bn

ensure ox_lib
ensure qbx_core          # or qb-core / es_extended
ensure hype-mdt          # optional, or another supported MDT
ensure hype-dispatch
```

**3. Jobs.** In `config/config.lua`, list your police jobs as `'leo'` and your EMS jobs as `'ems'` under `Jobs`. On `qbx_core` and `qb-core`, jobs that aren't listed fall back to their job type (`leo` / `ems`).

**4. Test it** (optional). `/dispatchtest` is ace restricted, so allow it for your admins:

```cfg
add_ace group.admin command.dispatchtest allow
```

## Configuration

Everything lives in [`config/config.lua`](config/config.lua). The most important options:

| Option | Description |
| --- | --- |
| `MDT` | `'auto'` (first started supported MDT), a resource name to force one, or `false` for on-screen alerts only |
| `Jobs` | Job name -> `'leo'` or `'ems'` |
| `OnDutyOnly` / `IgnoreOnDutyOffenders` | Only on-duty players receive alerts / on-duty police and EMS don't trigger them |
| `Alerts` | Per alert: `enabled`, `code`, `title`, `chance`, `cooldown` (seconds per player), `recipients`, `priority`, `blip` and `important` |
| `Witness` | Witness radius and the night chance multiplier |
| `Display` | How long a card stays (important ones twice as long), how many are shown at once, sound on or off |
| `Blip` | Seconds a blip stays on the map and how long it fades out |
| `RespondKey` | Default key to respond to the latest alert |
| `Commands` | `/911` and `/311` command names, cooldown between calls and the key to call EMS while down |
| `WeaponBlacklist` | Weapons that never cause a shooting alert (taser, flare gun, grenades, ...) |
| `DrivebyClasses` | Vehicle classes where a shot counts as a drive-by, others count as a normal shooting |
| `Colors` | Vehicle colour index -> name shown on vehicle alerts |
| `Debug` | Print alerts and witness rolls to the F8 / server console |

The `chance` of an alert applies with about 6 witnesses and scales with the crowd. An alert with a chance of `1.0` (explosion, officer down) skips the witness check.

<details>
<summary><b>MDT support</b></summary>

| MDT | Exports used | Notes |
| --- | --- | --- |
| `hype-mdt` | `AddCall`, `AttachToCall` | One call per department (police / EMS), <kbd>Y</kbd> attaches you to the call |
| `wasabi_mdt` | `CreateDispatch` | One call per alert, priority `low` / `medium` / `high` -> `1` / `3` / `5`. Alert type mapping is `WASABI_TYPES` |
| `redutzu-mdt` | `CreateDispatchCall`, `GetOfficer`, `AttachUnitToDispatchCall` | One call per alert, <kbd>Y</kbd> attaches your callsign to the call. Type mapping is `REDUTZU_TYPES` |
| `lb-tablet` | `AddDispatch` | One call per department, sent to the jobs from `Jobs`. A call stays 300 seconds (`LB_DISPATCH_TIME`) |

All adapters live in [`modules/mdt/sv-main.lua`](modules/mdt/sv-main.lua).

</details>

## Controls

| Key | Action |
| --- | --- |
| <kbd>Y</kbd> | Respond to the latest alert: GPS waypoint and attach to the MDT call |
| <kbd>G</kbd> | Call EMS while you are down |
| `/911 [message]` | Call the police |
| `/311 [message]` | Call EMS |
| `/dispatchtest [alert]` | Send every alert, or just one (e.g. `shooting`), at your position. Admins only |

Both keys can be rebound in the GTA settings. Test alerts skip witnesses and cooldowns, open MDT calls and are shown to you even if you're not on duty.

## Developers

Other scripts send their own alerts through `exports['hype-dispatch']`.

| Export | Side | Description |
| --- | --- | --- |
| `SendAlert(data)` | server | Send a custom alert to police and / or EMS and open an MDT call. Returns the alert ID |

```lua
-- Server: a store robbery alert from your own script
exports['hype-dispatch']:SendAlert({
    code = '10-90',
    title = 'Store robbery',
    coords = vector3(x, y, z),
    street = 'Innocence Blvd',
    lines = {
        { icon = 'user', text = 'Masked male' },
        { icon = 'car', text = 'ABC123 Sultan', plate = true },
    },
    recipients = { 'leo' },     -- 'leo' and / or 'ems'
    priority = 'high',          -- 'high' | 'medium' | 'low'
    blip = { sprite = 52, color = 1, scale = 1.2 },
})
```

Up to 5 lines are shown. Line icons: `user`, `car`, `palette`, `gun`, `fire`, `phone`, `message`, `globe`, `info`.

To support another MDT, add an adapter with `create(resource, data)` and an optional `attach(resource, src, callId)` to [`modules/mdt/sv-main.lua`](modules/mdt/sv-main.lua).

## Support

This project is free and will stay that way. If it saved you some time and you'd like to say thanks, you can buy me a coffee. Most of what comes in is passed on to stray animals, children fighting cancer and women affected by violence, so even a small coffee goes a long way.

<a href="https://buymeacoffee.com/vezironidev"><img src=".github/assets/bmc-button.svg" alt="Buy me a coffee" height="48"></a>

## License

Free and open source, released under the [GNU General Public License v3.0](LICENSE).

<div align="center">
<sub>Made by <b>HypeScripts</b></sub>
</div>
