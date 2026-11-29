# hype-dispatch

Automatic crime alerts for police and EMS, in the style of linden_outlawalert. Every alert also opens a dispatch
call in your MDT.

## MDT

`Config.MDT = 'auto'` uses the first started one of these:

| MDT | Export used | Notes |
|---|---|---|
| `hype-mdt` | `AddCall`, `AttachToCall` | Police / EMS channel, **Y** attaches you to the call |
| `wasabi_mdt` | `CreateDispatch` (server) | One call per alert, priority `low/medium/high` -> `1/3/5`. Alert type mapping is `WASABI_TYPES` in `modules/mdt/sv-main.lua` |
| `redutzu-mdt` | `CreateDispatchCall`, `GetOfficer`, `AttachUnitToDispatchCall` | One call per alert, **Y** attaches your callsign to the call. Type mapping is `REDUTZU_TYPES` |
| `lb-tablet` | `AddDispatch` | Police / EMS separately (jobs from `Config.Jobs`), call stays 300 s (`LB_DISPATCH_TIME`) |

Set a resource name to force one, or `false` to only show the on-screen alerts. Other MDTs can be added as an
adapter in `modules/mdt/sv-main.lua` (not escrowed).

## Alerts

| Alert | Code | Who gets it | Trigger |
|---|---|---|---|
| Shots fired | 10-13 | Police | Shooting on foot (no suppressor, not a blacklisted weapon) |
| Drive-by shooting | 10-13 | Police | Shooting from a car / bike |
| Fight in progress | 10-10 | Police | Melee hit on someone |
| Vehicle break-in | 10-16 | Police | Getting into the driver seat of a locked car or one with its alarm going off |
| Carjacking | 10-16 | Police | Pulling an NPC out of the driver seat |
| Explosion | 10-80 | Police + EMS | Any explosion caused by a player |
| Person injured | 10-52 | EMS | A player dies / goes into last stand (or presses G while down) |
| Officer down | 10-99 | Police + EMS | An on-duty officer dies (always sent, flashing card) |
| 911 / 311 | 911 | Police / EMS | `/911 message` and `/311 message` |

Most alerts need NPC witnesses nearby: more people around means a higher chance, night lowers it
(`Config.Witness`, `chance` per alert). On-duty police and EMS don't trigger alerts themselves.

## Keys

- **Y**: respond to the latest alert (GPS + attach to the call, if the MDT supports it)
- **G**: call EMS while you are down

Both can be rebound in the GTA settings.

## Other scripts

```lua
exports['hype-dispatch']:SendAlert({
    code = '10-90', title = 'Store robbery', coords = vector3(x, y, z), street = 'Innocence Blvd',
    lines = { { icon = 'user', text = 'Masked male' }, { icon = 'car', text = 'ABC123 Sultan', plate = true } },
    recipients = { 'leo' }, priority = 'high', blip = { sprite = 52, color = 1, scale = 1.2 },
})
```

Line icons: `user`, `car`, `palette`, `gun`, `fire`, `phone`, `message`, `globe`, `info`.

## Test

`/dispatchtest` sends every alert one after another at your position (admins only, ace `command.dispatchtest`).
`/dispatchtest shooting` sends just one. The alerts skip witnesses and cooldowns, open MDT calls and are shown to you
even if you're not on duty.
