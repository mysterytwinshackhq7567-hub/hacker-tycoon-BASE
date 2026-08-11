--!strict
-- Main - Hacker Tycoon server bootstrap.
--
-- Wires the player lifecycle into the game systems and builds the shared world.

local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")

local modules = ServerScriptService:WaitForChild("HackerTycoon")
local PlayerEconomy = require(modules:WaitForChild("PlayerEconomy"))
local PlotBuilder = require(modules:WaitForChild("PlotBuilder"))
local BuyService = require(modules:WaitForChild("BuyService"))
local IncomeService = require(modules:WaitForChild("IncomeService"))
local CacheService = require(modules:WaitForChild("CacheService"))
local MapBuilder = require(modules:WaitForChild("MapBuilder"))
local HubService = require(modules:WaitForChild("HubService"))
local LeaderboardService = require(modules:WaitForChild("LeaderboardService"))
local CoreService = require(modules:WaitForChild("CoreService"))
local RiverService = require(modules:WaitForChild("RiverService"))
local DataService = require(modules:WaitForChild("DataService"))

-- AmbientLife layer (runtime-built, server-authoritative ambient world life).
local AudioService = require(modules:WaitForChild("AudioService"))
local UFOService = require(modules:WaitForChild("UFOService"))
local ZombieService = require(modules:WaitForChild("ZombieService"))
local DinoService = require(modules:WaitForChild("DinoService"))
local ChaosService = require(modules:WaitForChild("ChaosService"))

-- Session 5A InteriorWorld (enterable buildings + hidden under-map tunnels).
local BuildingService = require(modules:WaitForChild("BuildingService"))
local TunnelService = require(modules:WaitForChild("TunnelService"))

-- Session 5A endgame loop + progression (Mainframe crack/reset, ranks, speedrun board).
local MainframeService = require(modules:WaitForChild("MainframeService"))
local OrbService = require(modules:WaitForChild("OrbService"))
local ProgressionService = require(modules:WaitForChild("ProgressionService"))
local SpeedrunService = require(modules:WaitForChild("SpeedrunService"))

local function onPlayerAdded(player: Player)
	PlayerEconomy.Setup(player)
	PlotBuilder.Build(player)
	CacheService.Setup(player)
	DataService.Load(player) -- restore saved Bits + Cores onto the fresh plot
	local hubSpawn = MapBuilder.GetHubSpawn()
	if hubSpawn then
		player.RespawnLocation = hubSpawn
	end
end

local function onPlayerRemoving(player: Player)
	DataService.Save(player)
	CacheService.Cleanup(player)
	PlotBuilder.Remove(player)
	BuyService.Cleanup(player)
	PlayerEconomy.Cleanup(player)
end

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(onPlayerRemoving)

MapBuilder.Build()
CoreService.Start()
RiverService.Start()
HubService.Start()
BuyService.Start()
IncomeService.Start()
CacheService.Start()
LeaderboardService.Start()
DataService.Start()

-- AmbientLife: ChaosService first so ReplicatedStorage.AmbientRemote exists before
-- AmbientClient waits on it; AudioService after MapBuilder.Build (kiosks exist).
ChaosService.Start()
AudioService.Start()
UFOService.Start()
ZombieService.Start()
DinoService.Start()

-- Session 5A: build the interior world (buildings out past the plot ring + tunnels below).
BuildingService.Start()
TunnelService.Start()

-- Session 5A endgame: MainframeService first (creates the MainframeRemote the others + the
-- client rely on), then the orb, the Nexus speedrun board, and per-player progression.
MainframeService.Start()
OrbService.Start()
SpeedrunService.Start()
ProgressionService.Start()

-- Catch any players who already joined before this script ran
-- (common in Studio "Play Solo").
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(onPlayerAdded, player)
end

print("[HackerTycoon] Persistence online - Session 2 (DataStore).")
print("[HackerTycoon] AmbientLife online - UFOs, zombies, dinos, district audio, chaos events.")
