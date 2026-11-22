Config = Config or {}

-- Times are in milliseconds
-- 1000ms = 1 second
Config.Settings = {
    -- Shows debug markers for sound positions and logs loaded sound files.
    debug = false,

    -- Warns when multiple sounds share the same file name in different folders.
    warnDuplicateSoundNames = true,

    -- Limits duplicate-name warning spam when large sound libraries are loaded.
    maxDuplicateSoundWarnings = 20,

    -- How often clients update active sound volume by distance. Lower is smoother, higher is cheaper.
    -- Can drastically affect performance if changed too much, only change if you know what you're doing.
    volumeUpdateInterval = 100,

    -- Plays world sounds from where they are, following the camera, instead of straight into both ears
    spatialAudio = {
        enabled = true,
        -- Low-pass cutoff in Hz for a sound directly behind the camera, so behind sounds duller
        -- than ahead; false turns the rear muffling off
        rearLowpass = 4000,
        -- Sounds behind walls and buildings come through quieter and muffled. Sounds pass through the entity they
        -- play on and everything attached to it, and sounds played with an occlusionIgnore key also pass through
        -- the entities clients register under it with SetOcclusionIgnore
        occlusion = {
            enabled = true,
            -- Volume multiplier for a sound fully behind a wall
            volume = 0.6,
            -- Low-pass cutoff in Hz for a sound fully behind a wall, lower is more muffled
            lowpass = 1000,
            -- Sounds inside buildings travel room to room through doorways and windows, and out through the
            -- building's doors and windows, instead of straight through its walls. false muffles a sound in
            -- another building fully, and treats every room of the same building as one
            portals = true,
            -- How much of a wall's muffling each opening on the way adds, from 0.0 for none to 1.0 for a full wall
            openPortal = 0.2,
            -- The same for a shut door or window
            shutPortal = 0.7,
            -- The same for a sound that comes around a corner or over a low wall
            corner = 0.6,
        },
        -- While inside a closed vehicle, sounds from outside it come through quieter and muffled.
        -- Replaces the wall check, and sounds from anyone seated in the same vehicle stay clear.
        -- Sounds on the vehicle itself count as outside. Motorcycles, cycles, boats and lowered convertibles are skipped
        vehicle = {
            enabled = true,
            -- Volume multiplier for sounds outside the vehicle
            volume = 0.5,
            -- Low-pass cutoff in Hz for sounds outside the vehicle, lower is more muffled
            lowpass = 800,
        },
    },

    -- Command players use to open the sound volume menu.
    commandName = "sounds",

    -- Client storage key for saved volume multipliers. Change only if you want to reset saved volumes.
    kvpKey = "zyke_sounds:volumeMultiplier",

    -- It is highly adviced to not touch any of the configs below, unless you truly know what you are doing
    -- and have an understanding of what each setting will do.
    -- If not, you might create instabilities.

    -- How often the server checks if players moved to another routing bucket for location sounds.
    routingBucketUpdateInterval = 1000,

    -- Fallback length for sounds when the real audio duration is not known yet.
    unknownSoundDurationMs = 300000,

    -- Longest sound duration the server will trust and cache from a client report.
    -- Probably don't touch, unless you're playing sounds longer than 10 min.
    maxCachedSoundDurationMs = 600000,

    -- Clients report how long sound files are. If a new report differs by more than this, it is ignored.
    soundDurationToleranceMs = 500,

    -- How often the server checks if players moved into or out of range of active location sounds.
    soundCullingUpdateInterval = 1000,

    -- Stops muted entity sounds if the entity/player leaves local scope for long enough.
    stateBagEntityStaleMs = 2500,

    -- How long stop payloads stay in state bags so scoped clients can receive fade/forceFull stop data.
    stateBagStopTtlMs = 2000,

    -- Number of temporary sync slots for quick entity sounds.
    -- Per entity (player), a group of people won't all contribute to the same pool.
    stateBagEmitSlots = 4,

    -- How long quick entity sound sync data stays available before cleanup. Higher can help slow clients, but keeps stale data longer.
    oneShotStateBagTtlMs = 10000,
}