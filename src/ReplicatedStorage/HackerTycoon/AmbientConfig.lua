--!strict
-- AmbientConfig - shared tuning data for the "AmbientLife" world layer of
-- Hacker Tycoon (UFOs, zombies, dinos, district audio, and chaos events).
-- Pure data only: no instances, no side effects, no requires. Every ambient
-- module reads its numbers / asset IDs / colors from here so there are no
-- magic numbers duplicated across the server modules. This is NOT a security
-- boundary -- all ambient entities are created, owned, and moved on the server.

local AmbientConfig = {}

-- Neon palette (matches the game palette in Color3.fromRGB).
local CYAN    = Color3.fromRGB(0, 200, 255)
local GREEN   = Color3.fromRGB(0, 255, 120)
local AMBER   = Color3.fromRGB(255, 160, 0)
local RED     = Color3.fromRGB(255, 40, 90)
local MAGENTA = Color3.fromRGB(255, 0, 200)
local PURPLE  = Color3.fromRGB(180, 90, 255)
local WHITE   = Color3.fromRGB(235, 235, 255)

AmbientConfig.Palette = { CYAN, GREEN, AMBER, RED, MAGENTA, PURPLE, WHITE }

-- Server movement update rate (Hz) for the throttled critter loops.
AmbientConfig.CRITTER_HZ = 20

AmbientConfig.UFO = {
	COUNT = 3,
	ORBIT_RADIUS = 72,        -- around the Core (origin)
	ORBIT_HEIGHT = 78,        -- base height; each UFO offsets a bit (see HEIGHT_JITTER)
	HEIGHT_JITTER = 10,
	ORBIT_SPEED = 0.25,       -- radians/sec base
	BODY_COLOR = Color3.fromRGB(150, 200, 255),
	GLOW_COLOR = Color3.fromRGB(0, 255, 200),
	BEAM_COLOR = Color3.fromRGB(120, 255, 180),
	ABDUCT_INTERVAL_MIN = 180, -- 3 min
	ABDUCT_INTERVAL_MAX = 300, -- 5 min
	LIFT_DURATION = 2.5,       -- seconds to tractor a player up
	HOLD_DURATION = 1.2,
	HUM_ID = "rbxassetid://9116386800", -- Magic Force Field hum (UFO tractor)
	HUM_VOLUME = 0.5,
	SPIN_SPEED = 1.5,          -- dome / underglow spin (radians/sec)
	BOB_AMPLITUDE = 1.5,       -- gentle vertical hover bob
	SPEED_JITTER = 0.4,        -- per-UFO orbit-speed variance
	HOVER_HEIGHT = 40,         -- studs above the target while abducting
	MOVE_DURATION = 1.2,       -- seconds to swoop a UFO over its target
}

AmbientConfig.ZOMBIES = {
	COUNT = 6,
	COLOR = Color3.fromRGB(80, 255, 90),
	WANDER_RADIUS = 64,    -- within the plaza (plaza is 150 wide / radius ~75)
	INNER_KEEPOUT = 18,    -- stay outside the Core dais
	SPEED = 6,             -- studs/sec
	HEIGHT = 6,            -- approx body height; feet rest near plaza top (y~1)
	HZ = 12,               -- per-zombie movement update rate (overrides CRITTER_HZ)
	WANDER_TIME_MIN = 4,   -- seconds before re-rolling a wander target
	WANDER_TIME_MAX = 9,
	ARRIVE_DIST = 3,       -- distance at which a zombie counts as "arrived"
	BOB_SPEED = 5,         -- shamble bob frequency
	BOB_HEIGHT = 0.6,      -- shamble vertical bob amplitude
	WOBBLE = 0.12,         -- side-to-side roll amplitude (radians)
}

AmbientConfig.DINOS = {
	COUNT = 4,
	COLOR = Color3.fromRGB(180, 90, 255),
	RING_RADIUS = 150,     -- just inside the plot ring (160) so they patrol between plots
	SPEED = 0.06,          -- radians/sec along the ring
	BOB = 0.8,
}

-- District -> looping EDM track. Keys MUST be the kiosk suffixes (incl. "/root").
AmbientConfig.DISTRICT_TRACKS = {
	EXCHANGE   = "rbxassetid://73122560742107",  -- Euphoric Dance Hits
	["/root"]  = "rbxassetid://122744554860013", -- Neon Ghost Protocol
	BREACH     = "rbxassetid://135372842155369", -- Data Leak Detected
	COLLECTIVE = "rbxassetid://131382488044099", -- DARK RAVER
	ARENA      = "rbxassetid://86755771374306",  -- Dark Warehouse Detroit Techno
	TRADING    = "rbxassetid://133622391043741", -- Cyberpunk Synthwave 1
}

AmbientConfig.DISTRICT_AUDIO = { VOLUME = 0.45, ROLLOFF_MIN = 12, ROLLOFF_MAX = 70 }

AmbientConfig.SFX = {
	ALARM     = "rbxassetid://9114024708",      -- Damage Zone Alarm (breach, loop while alert)
	EXPLOSION = "rbxassetid://138533090376585", -- meteor impact
	ZAP       = "rbxassetid://9114237487",      -- electric arc (power surge)
}

AmbientConfig.CHAOS = {
	INTERVAL_MIN = 100,   -- seconds between random chaos events
	INTERVAL_MAX = 200,
	WEIGHTS = { meteor = 3, surge = 3, breach = 2 }, -- relative pick weights
	METEOR = { COUNT = 14, DURATION = 9, START_HEIGHT = 260, SPREAD = 200, FALL_TIME_MIN = 1.2, FALL_TIME_MAX = 2.0 },
	SURGE  = { DURATION = 6, FLICKER_MIN = 0.05, FLICKER_MAX = 0.22 },
	BREACH = { DURATION = 10, TINT = Color3.fromRGB(255, 30, 40) },
}

return AmbientConfig
