-- DataService - DataStore persistence (Session 2).
--
-- SERVER ONLY. Loads a player's saved Bits + owned Core tiers on join (after
-- their plot is built), and saves on leave / autosave / shutdown. Every call is
-- pcall-wrapped, so with no API access (Studio default) players just start fresh
-- and nothing crashes.
--
-- NOTE: to TEST persistence in Studio, enable
--   Game Settings > Security > "Enable Studio Access to API Services".

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")

local modules = ServerScriptService:WaitForChild("HackerTycoon")
local PlayerEconomy = require(modules:WaitForChild("PlayerEconomy"))
local BuyService = require(modules:WaitForChild("BuyService"))

local DataService = {}

local AUTOSAVE = 60
local started = false

-- GetDataStore throws "must publish place" in an unpublished Studio place, so
-- acquire it lazily under pcall. If unavailable, store stays nil and Load/Save
-- no-op (players just start fresh) - the module must never fail to load.
local store = nil
do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore("HackerTycoon_v1")
	end)
	if ok then
		store = result
	else
		warn("[Data] DataStore unavailable - publish the place + enable Studio API access to persist. (" .. tostring(result) .. ")")
	end
end

local function keyFor(player)
	return "p_" .. player.UserId
end

function DataService.Load(player)
	if not store then
		return
	end
	local ok, data = pcall(function()
		return store:GetAsync(keyFor(player))
	end)
	if not ok then
		warn("[Data] load failed for " .. player.Name .. ": " .. tostring(data))
		return
	end
	if type(data) ~= "table" then
		return -- new player / no save
	end
	if type(data.bits) == "number" then
		PlayerEconomy.SetBits(player, data.bits)
	end
	if type(data.tiers) == "table" then
		table.sort(data.tiers)
		for _, tier in ipairs(data.tiers) do
			BuyService.GrantCore(player, tier)
		end
	end
end

function DataService.Save(player)
	if not store then
		return
	end
	local payload = {
		bits = PlayerEconomy.GetBits(player),
		tiers = BuyService.GetOwnedTiers(player),
	}
	local ok, err = pcall(function()
		store:SetAsync(keyFor(player), payload)
	end)
	if not ok then
		warn("[Data] save failed for " .. player.Name .. ": " .. tostring(err))
	end
end

function DataService.Start()
	if started then
		return
	end
	started = true

	task.spawn(function()
		while true do
			task.wait(AUTOSAVE)
			for _, p in ipairs(Players:GetPlayers()) do
				DataService.Save(p)
			end
		end
	end)

	game:BindToClose(function()
		for _, p in ipairs(Players:GetPlayers()) do
			DataService.Save(p)
		end
		task.wait(1)
	end)
end

return DataService
