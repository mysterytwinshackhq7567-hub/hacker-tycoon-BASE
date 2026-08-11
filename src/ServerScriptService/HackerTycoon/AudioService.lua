-- AudioService - district-specific looping EDM attached to each kiosk.
--
-- SERVER ONLY. For every district in AmbientConfig.DISTRICT_TRACKS this attaches a
-- looping 3D Sound named "DistrictMusic" to that district's Kiosk_<NAME> part in
-- workspace.World, so roaming players hear each district's track swell as they
-- approach its kiosk and fade as they leave. The server creates and plays the
-- Sounds, so they replicate to all clients - fully server-authoritative. Idempotent.

local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local modules = ServerScriptService:WaitForChild("HackerTycoon")
local AmbientConfig = require(ReplicatedStorage:WaitForChild("HackerTycoon"):WaitForChild("AmbientConfig"))

local AudioService = {}

local started = false

-- Find (or create) the existing world folder where MapBuilder parents the kiosks.
local function getWorld()
	local w = workspace:FindFirstChild("World")
	if not w then
		w = Instance.new("Folder")
		w.Name = "World"
		w.Parent = workspace
	end
	return w
end

-- Resolve a kiosk part, tolerating the case where MapBuilder hasn't finished yet.
-- Retries a few times with task.wait; returns nil if still missing.
local function findKiosk(name)
	for _ = 1, 10 do
		local world = workspace:FindFirstChild("World")
		if world then
			local kiosk = world:FindFirstChild("Kiosk_" .. name)
			if kiosk then
				return kiosk
			end
		end
		task.wait(0.5)
	end
	return nil
end

-- Attach the looping DistrictMusic Sound to one kiosk. Returns true if a loop is live.
local function attachTrack(name, soundId)
	local kiosk = findKiosk(name)
	if not kiosk then
		warn("[Ambient] AudioService: kiosk Kiosk_" .. tostring(name) .. " not found; skipping")
		return false
	end

	-- Idempotent: leave an already-attached loop alone.
	local existing = kiosk:FindFirstChild("DistrictMusic")
	if existing and existing:IsA("Sound") then
		return true
	end

	local audio = AmbientConfig.DISTRICT_AUDIO

	local sound = Instance.new("Sound")
	sound.Name = "DistrictMusic"
	sound.SoundId = soundId
	sound.Looped = true
	sound.Volume = audio.VOLUME
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	sound.RollOffMinDistance = audio.ROLLOFF_MIN
	sound.RollOffMaxDistance = audio.ROLLOFF_MAX
	sound.Parent = kiosk
	-- Positional sound parented to a BasePart; server-set Playing replicates to clients.
	sound.Playing = true

	return true
end

function AudioService.Start()
	if started then
		return
	end
	started = true

	-- Ensure the world folder exists so later geometry-dependent calls are safe.
	getWorld()

	local count = 0
	for name, soundId in pairs(AmbientConfig.DISTRICT_TRACKS) do
		-- Per-district pcall: one bad asset id can't stop the other districts.
		local ok, live = pcall(attachTrack, name, soundId)
		if ok and live then
			count += 1
		elseif not ok then
			warn("[Ambient] AudioService: failed to attach " .. tostring(name) .. ": " .. tostring(live))
		end
	end

	print("[Ambient] AudioService online (" .. count .. " district loops)")
end

return AudioService
