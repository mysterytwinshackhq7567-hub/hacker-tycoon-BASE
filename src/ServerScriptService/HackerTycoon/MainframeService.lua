-- MainframeService - Session 5A endgame director + speedrun records + hint owner.
--
-- SERVER ONLY. This module owns the single client channel (the MainframeRemote
-- RemoteEvent in ReplicatedStorage) and drives the entire endgame loop:
--   * periodic "somewhere in The Mainframe..." hint broadcast,
--   * Crack(player) -> countdown -> full server-authoritative economy reset,
--   * speedrun top-N record persistence (own DataStore, never DataService's),
--   * the current-round [SPEEDRUNNER] holder.
--
-- It only ever CALLS existing public APIs (PlayerEconomy / PlotBuilder / BuyService
-- / OrbService) - it modifies none of them. Cross-requires that would form a cycle
-- (OrbService) are done lazily inside the function body.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")

local sharedFolder = ReplicatedStorage:WaitForChild("HackerTycoon")
local InteriorConfig = require(sharedFolder:WaitForChild("InteriorConfig"))
local WorldLayout = require(sharedFolder:WaitForChild("WorldLayout"))

local modules = ServerScriptService:WaitForChild("HackerTycoon")
local PlayerEconomy = require(modules:WaitForChild("PlayerEconomy"))
local PlotBuilder = require(modules:WaitForChild("PlotBuilder"))
local BuyService = require(modules:WaitForChild("BuyService"))

local MainframeService = {}

----------------------------------------------------------------------
-- State
----------------------------------------------------------------------
local started = false
local busy = false                 -- true while a crack -> countdown -> reset is in flight
local roundStart = os.time()       -- when the current round began (for elapsed-time speedruns)
local topTimes = {}                -- sorted ascending: { { name=string, seconds=number }, ... }
local currentSpeedrunner = nil     -- the Player who won the current round (tagged until next crack)

local remote = nil                 -- the MainframeRemote RemoteEvent

-- Speedrun DataStore: GetDataStore throws in an unpublished place, so acquire it
-- lazily under pcall and degrade gracefully (warn once + skip) when unavailable.
local speedrunStore = nil
local speedrunStoreResolved = false
local speedrunStoreWarned = false

local function getSpeedrunStore()
	if speedrunStoreResolved then
		return speedrunStore
	end
	speedrunStoreResolved = true
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(InteriorConfig.SPEEDRUN_STORE)
	end)
	if ok then
		speedrunStore = result
	else
		speedrunStore = nil
		if not speedrunStoreWarned then
			speedrunStoreWarned = true
			warn("[Mainframe] Speedrun DataStore unavailable - publish the place + enable Studio API access to persist. (" .. tostring(result) .. ")")
		end
	end
	return speedrunStore
end

----------------------------------------------------------------------
-- Remote (find-or-create the single client channel)
----------------------------------------------------------------------
local function ensureRemote()
	if remote and remote.Parent then
		return remote
	end
	local existing = ReplicatedStorage:FindFirstChild(InteriorConfig.REMOTE_NAME)
	if existing and existing:IsA("RemoteEvent") then
		remote = existing
	else
		remote = Instance.new("RemoteEvent")
		remote.Name = InteriorConfig.REMOTE_NAME
		remote.Parent = ReplicatedStorage
	end
	return remote
end

local function fireAll(kind, payload)
	local r = ensureRemote()
	if r then
		r:FireAllClients(kind, payload or {})
	end
end

----------------------------------------------------------------------
-- Speedrun records
----------------------------------------------------------------------
local function loadTopTimes()
	local store = getSpeedrunStore()
	if not store then
		topTimes = {}
		return
	end
	local ok, data = pcall(function()
		return store:GetAsync(InteriorConfig.SPEEDRUN_KEY)
	end)
	if not ok then
		warn("[Mainframe] speedrun load failed: " .. tostring(data))
		return
	end
	if type(data) ~= "table" then
		topTimes = {}
		return
	end
	local clean = {}
	for _, e in ipairs(data) do
		if type(e) == "table" and type(e.name) == "string" and type(e.seconds) == "number" then
			table.insert(clean, { name = e.name, seconds = e.seconds })
		end
	end
	table.sort(clean, function(a, b)
		return a.seconds < b.seconds
	end)
	while #clean > InteriorConfig.SPEEDRUN_TOP_N do
		table.remove(clean)
	end
	topTimes = clean
end

local function saveTopTimes()
	local store = getSpeedrunStore()
	if not store then
		return
	end
	local payload = {}
	for _, e in ipairs(topTimes) do
		table.insert(payload, { name = e.name, seconds = e.seconds })
	end
	local ok, err = pcall(function()
		store:SetAsync(InteriorConfig.SPEEDRUN_KEY, payload)
	end)
	if not ok then
		warn("[Mainframe] speedrun save failed: " .. tostring(err))
	end
end

local function recordSpeedrun(name, seconds)
	table.insert(topTimes, { name = name, seconds = seconds })
	table.sort(topTimes, function(a, b)
		return a.seconds < b.seconds
	end)
	while #topTimes > InteriorConfig.SPEEDRUN_TOP_N do
		table.remove(topTimes)
	end
	saveTopTimes()
end

----------------------------------------------------------------------
-- Economy reset (every current player, using ONLY existing public APIs).
-- Each player is wrapped in pcall so one failure never aborts the rest.
----------------------------------------------------------------------
local function resetPlayer(player)
	BuyService.Cleanup(player)   -- clears owned Cores tracking
	PlotBuilder.Remove(player)   -- destroys the plot model (and its Core parts)
	PlotBuilder.Build(player)    -- rebuilds a fresh empty plot (tier-1 pad only)
	PlayerEconomy.SetBits(player, 0)  -- spendable Bits back to 0

	local char = player.Character
	if char then
		char:PivotTo(CFrame.new(WorldLayout.HUB_SPAWN_POS + Vector3.new(0, 6, 0)))
	end
end

----------------------------------------------------------------------
-- Periodic hint scheduler
----------------------------------------------------------------------
local function startHintLoop()
	task.spawn(function()
		while true do
			local span = InteriorConfig.HINT_INTERVAL_MAX - InteriorConfig.HINT_INTERVAL_MIN
			if span < 0 then
				span = 0
			end
			local wait = InteriorConfig.HINT_INTERVAL_MIN + math.random() * span
			task.wait(wait)
			fireAll("hint", { text = InteriorConfig.HINT_TEXT })
		end
	end)
end

----------------------------------------------------------------------
-- Public API
----------------------------------------------------------------------

-- A player cracked the Mainframe (called by OrbService when the orb is collected).
function MainframeService.Crack(player)
	if busy then
		return
	end
	if not player then
		return
	end
	busy = true

	local elapsed = os.time() - roundStart
	if elapsed < 0 then
		elapsed = 0
	end

	-- Begin the countdown display on all clients.
	fireAll("crack", { name = player.Name, seconds = InteriorConfig.RESET_COUNTDOWN })

	-- Record + persist the speedrun, mark this player as the round winner.
	recordSpeedrun(player.Name, elapsed)
	currentSpeedrunner = player

	-- Let the countdown play out before the wipe.
	task.wait(InteriorConfig.RESET_COUNTDOWN)

	-- Full server-authoritative economy reset for everyone currently online.
	for _, p in ipairs(Players:GetPlayers()) do
		local ok, err = pcall(function()
			resetPlayer(p)
		end)
		if not ok then
			warn("[Mainframe] reset failed for " .. tostring(p and p.Name) .. ": " .. tostring(err))
		end
	end

	-- New round.
	roundStart = os.time()
	busy = false
	fireAll("reset_done", {})

	-- Lazily respawn the orb (lazy require avoids an OrbService <-> Mainframe cycle).
	local okReq, OrbService = pcall(function()
		return require(modules:WaitForChild("OrbService"))
	end)
	if okReq and OrbService and type(OrbService.Respawn) == "function" then
		local okResp, err = pcall(function()
			OrbService.Respawn()
		end)
		if not okResp then
			warn("[Mainframe] OrbService.Respawn failed: " .. tostring(err))
		end
	end
end

-- The sorted top-N list of { name, seconds } (fastest first).
function MainframeService.GetTopTimes()
	return topTimes
end

-- The current round's speedrunner Player (tagged [SPEEDRUNNER]), or nil.
function MainframeService.GetCurrentSpeedrunner()
	return currentSpeedrunner
end

function MainframeService.Start()
	if started then
		return
	end
	started = true

	roundStart = os.time()
	ensureRemote()
	loadTopTimes()
	startHintLoop()

	print("[Mainframe] MainframeService online")
end

return MainframeService
