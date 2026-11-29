return {
    Debug = false,             -- Print alerts and witness rolls to the F8 / server console

    -- Every alert also opens a dispatch call in your MDT. 'auto' = first started of hype-mdt, wasabi_mdt, redutzu-mdt, lb-tablet.
    -- Or set the resource name ('hype-mdt' / 'wasabi_mdt' / 'redutzu-mdt' / 'lb-tablet'), or false to disable. Add more in modules/mdt/sv-main.lua
    MDT = 'auto',

    -- Jobs that receive alerts. 'leo' = police, 'ems' = ambulance. Jobs not listed here use their
    -- qbx job type ('leo' / 'ems') if they have one.
    Jobs = {
        police = 'leo',
        bcso = 'leo',
        sasp = 'leo',
        ambulance = 'ems',
    },

    OnDutyOnly = true,         -- Only on-duty police / EMS receive alerts
    IgnoreOnDutyOffenders = true, -- On-duty police / EMS don't trigger alerts themselves (shooting at work etc.)

    -- Alert cards on screen (top right)
    Display = {
        duration = 8000,       -- ms a card stays on screen (important alerts stay twice as long)
        max = 5,               -- cards shown at the same time
        sound = true,
    },

    -- Map blip of an alert: stays for `time` seconds, then fades out
    Blip = { time = 60, fade = 15 },

    RespondKey = 'Y',          -- Accept the latest alert: GPS + attach to the call in the MDT (rebind in GTA settings)

    -- Witnesses: an alert is only sent if NPCs see it. More people around = higher chance, night lowers it.
    Witness = {
        radius = 60.0,         -- meters
        nightFactor = 0.6,     -- chance multiplier between 21:00 and 05:00 (game time)
    },

    -- Detected crimes. chance = report chance with ~6 witnesses (scales with the crowd), cooldown = seconds per player.
    -- recipients: 'leo' and/or 'ems'. priority: 'high' | 'medium' | 'low' (MDT call priority).
    -- blip: GTA blip sprite / colour / scale (linden_outlawalert sprites / colour 84, smaller scale)
    Alerts = {
        shooting = {
            enabled = true, code = '10-13', title = 'Shots fired', chance = 0.85, cooldown = 30,
            recipients = { 'leo' }, priority = 'high', blip = { sprite = 648, color = 84, scale = 1.0 },
        },
        driveby = {
            enabled = true, code = '10-13', title = 'Drive-by shooting', chance = 0.85, cooldown = 30,
            recipients = { 'leo' }, priority = 'high', blip = { sprite = 649, color = 84, scale = 1.0 },
        },
        melee = {
            enabled = true, code = '10-10', title = 'Fight in progress', chance = 0.5, cooldown = 60,
            recipients = { 'leo' }, priority = 'medium', blip = { sprite = 652, color = 84, scale = 1.0 },
        },
        theft = {
            enabled = true, code = '10-16', title = 'Vehicle break-in', chance = 0.6, cooldown = 60,
            recipients = { 'leo' }, priority = 'medium', blip = { sprite = 651, color = 84, scale = 1.0 },
        },
        carjack = {
            enabled = true, code = '10-16', title = 'Carjacking', chance = 0.9, cooldown = 45,
            recipients = { 'leo' }, priority = 'high', blip = { sprite = 651, color = 84, scale = 1.0 },
        },
        explosion = {
            enabled = true, code = '10-80', title = 'Explosion', chance = 1.0, cooldown = 30,
            recipients = { 'leo', 'ems' }, priority = 'high', blip = { sprite = 436, color = 84, scale = 1.0 },
        },
        persondown = {
            enabled = true, code = '10-52', title = 'Person injured', chance = 0.7, cooldown = 90,
            recipients = { 'ems' }, priority = 'high', blip = { sprite = 153, color = 84, scale = 1.0 },
        },
        officerdown = {
            enabled = true, code = '10-99', title = 'Officer down', chance = 1.0, cooldown = 60, important = true,
            recipients = { 'leo', 'ems' }, priority = 'high', blip = { sprite = 653, color = 84, scale = 1.0 },
        },
        call911 = {
            enabled = true, code = '911', title = '911 call', recipients = { 'leo' }, priority = 'medium',
            blip = { sprite = 480, color = 84, scale = 1.2 },
        },
        call911ems = {
            enabled = true, code = '911', title = 'Medical emergency call', recipients = { 'ems' }, priority = 'high',
            blip = { sprite = 480, color = 84, scale = 1.2 },
        },
    },

    -- Weapons that never cause a shooting alert
    WeaponBlacklist = {
        'WEAPON_STUNGUN', 'WEAPON_FLARE', 'WEAPON_FLAREGUN', 'WEAPON_SNOWBALL', 'WEAPON_BALL', 'WEAPON_PETROLCAN',
        'WEAPON_FIREEXTINGUISHER', 'WEAPON_HAZARDCAN', 'WEAPON_SMOKEGRENADE', 'WEAPON_BZGAS', 'WEAPON_MOLOTOV',
        'WEAPON_GRENADE', 'WEAPON_STICKYBOMB', 'WEAPON_PIPEBOMB', 'WEAPON_PROXMINE',
    },

    -- Vehicle classes where a shot counts as a drive-by (cars, bikes, SUVs, vans...). Others count as a normal shooting.
    DrivebyClasses = { [0] = true, [1] = true, [2] = true, [3] = true, [4] = true, [5] = true, [6] = true, [7] = true,
        [8] = true, [9] = true, [10] = true, [11] = true, [12] = true, [17] = true, [19] = true, [20] = true },

    -- Players can call for help themselves
    Commands = {
        police = '911',        -- /911 [message]  -> police
        ems = '311',           -- /311 [message]  -> EMS
        cooldown = 30,         -- seconds between two calls
        downKey = 'G',         -- While dead / in last stand: call EMS (no witnesses needed)
    },

    -- Vehicle colour index -> name (used on vehicle alerts)
    Colors = {
        [0] = 'Black', [1] = 'Black', [2] = 'Black', [3] = 'Silver', [4] = 'Silver', [5] = 'Silver', [6] = 'Grey', [7] = 'Silver',
        [8] = 'Silver', [9] = 'Silver', [10] = 'Grey', [11] = 'Grey', [12] = 'Black', [13] = 'Grey', [14] = 'Grey', [15] = 'Black',
        [16] = 'Black', [17] = 'Grey', [18] = 'Grey', [19] = 'Grey', [20] = 'Grey', [21] = 'Black', [22] = 'Grey', [23] = 'Silver',
        [24] = 'Silver', [25] = 'Grey', [26] = 'Silver', [27] = 'Red', [28] = 'Red', [29] = 'Red', [30] = 'Red', [31] = 'Red',
        [32] = 'Red', [33] = 'Red', [34] = 'Red', [35] = 'Red', [36] = 'Orange', [37] = 'Gold', [38] = 'Orange', [39] = 'Red',
        [40] = 'Red', [41] = 'Orange', [42] = 'Yellow', [43] = 'Red', [44] = 'Red', [45] = 'Red', [46] = 'Red', [47] = 'Green',
        [48] = 'Green', [49] = 'Green', [50] = 'Green', [51] = 'Green', [52] = 'Green', [53] = 'Green', [54] = 'Green', [55] = 'Green',
        [56] = 'Green', [57] = 'Green', [58] = 'Green', [59] = 'Green', [60] = 'Green', [61] = 'Blue', [62] = 'Blue', [63] = 'Blue',
        [64] = 'Blue', [65] = 'Blue', [66] = 'Blue', [67] = 'Blue', [68] = 'Blue', [69] = 'Blue', [70] = 'Blue', [71] = 'Purple',
        [72] = 'Purple', [73] = 'Blue', [74] = 'Blue', [75] = 'Blue', [76] = 'Blue', [77] = 'Blue', [78] = 'Blue', [79] = 'Blue',
        [80] = 'Blue', [81] = 'Blue', [82] = 'Blue', [83] = 'Blue', [84] = 'Blue', [85] = 'Blue', [86] = 'Blue', [87] = 'Blue',
        [88] = 'Yellow', [89] = 'Yellow', [90] = 'Brown', [91] = 'Yellow', [92] = 'Green', [93] = 'Beige', [94] = 'Brown', [95] = 'Brown',
        [96] = 'Brown', [97] = 'Brown', [98] = 'Brown', [99] = 'Beige', [100] = 'Brown', [101] = 'Brown', [102] = 'Brown', [103] = 'Brown',
        [104] = 'Brown', [105] = 'Beige', [106] = 'Beige', [107] = 'Beige', [108] = 'Brown', [109] = 'Brown', [110] = 'Brown', [111] = 'White',
        [112] = 'White', [113] = 'Beige', [114] = 'Brown', [115] = 'Brown', [116] = 'Beige', [117] = 'Silver', [118] = 'Black', [119] = 'Silver',
        [120] = 'Silver', [121] = 'White', [122] = 'White', [123] = 'Orange', [124] = 'Orange', [125] = 'Green', [126] = 'Yellow', [127] = 'Blue',
        [128] = 'Green', [129] = 'Brown', [130] = 'Orange', [131] = 'White', [132] = 'White', [133] = 'Green', [134] = 'White', [135] = 'Pink',
        [136] = 'Pink', [137] = 'Pink', [138] = 'Orange', [139] = 'Green', [140] = 'Blue', [141] = 'Black', [142] = 'Purple', [143] = 'Red',
        [144] = 'Green', [145] = 'Purple', [146] = 'Blue', [147] = 'Black', [148] = 'Purple', [149] = 'Purple', [150] = 'Red', [151] = 'Green',
        [152] = 'Green', [153] = 'Brown', [154] = 'Beige', [155] = 'Green', [156] = 'Grey', [157] = 'Blue', [158] = 'Gold', [159] = 'Gold',
        [160] = 'Gold',
    },
}
