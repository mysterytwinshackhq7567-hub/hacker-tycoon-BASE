-- RiverService - data-stream rivers: a neon Beam from each plot into the Core.
--
-- SERVER ONLY. Each player's plot gets a Beam flowing to the Core base, colored
-- by that player's top Core tier and widening with progress - so everyone's
-- production visibly feeds the central machine (and it doubles as "follow your
-- river home" wayfinding). Beams live in the plot model, so they clean up with it.

local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local modules = ServerScriptService:WaitForChild("HackerTycoon")
local PlotBuilder = require(modules:WaitForChild("PlotBuilder"))
local BuyService = require(modules:WaitForChild("BuyService"))
local GeneratorConfig = require(ReplicatedStorage:WaitForChild("HackerTycoon"):WaitForChild("GeneratorConfig"))

local RiverService = {}

local CYAN = Color3.fromRGB(0, 200, 255)
local TICK = 2
local started = false
local riverHubAtt = nil

local function getWorld()
	local w = workspace:FindFirstChild("World")
	if not w then
		w = Instance.new("Folder")
		w.Name = "World"
		w.Parent = workspace
	end
	return w
end

-- The single attachment at the Core base that every river flows into.
local function ensureRiverHub()
	if riverHubAtt and riverHubAtt.Parent then
		return riverHubAtt
	end
	local world = getWorld()
	local hub = world:FindFirstChild("RiverHub")
	if not hub then
		hub = Instance.new("Part")
		hub.Name = "RiverHub"
		hub.Size = Vector3.new(1, 1, 1)
		hub.Position = Vector3.new(0, 4, 0)
		hub.Anchored = true
		hub.CanCollide = false
		hub.Transparency = 1
		hub.Parent = world
	end
	local att = hub:FindFirstChild("Att")
	if not att then
		att = Instance.new("Attachment")
		att.Name = "Att"
		att.Parent = hub
	end
	riverHubAtt = att
	return att
end

-- Create (once) and return the Beam for a player's plot.
local function ensureRiver(player)
	local plot = PlotBuilder.GetPlot(player)
	if not plot or not plot.model then
		return nil
	end
	local floor = plot.model.PrimaryPart
	if not floor then
		return nil
	end
	local existing = floor:FindFirstChild("RiverAtt")
	if existing then
		return existing:FindFirstChildOfClass("Beam")
	end

	local att = Instance.new("Attachment")
	att.Name = "RiverAtt"
	att.Position = Vector3.new(0, 1, -20) -- plot inner edge (the -Z side faces the Core)
	att.Parent = floor

	local beam = Instance.new("Beam")
	beam.Attachment0 = att
	beam.Attachment1 = ensureRiverHub()
	beam.Width0 = 2.5
	beam.Width1 = 0.6
	beam.LightEmission = 1
	beam.Transparency = NumberSequence.new(0.25)
	beam.FaceCamera = true
	beam.Segments = 14
	beam.Color = ColorSequence.new(CYAN)
	beam.Parent = att
	return beam
end

local function updateLoop()
	task.spawn(function()
		while true do
			for _, player in ipairs(Players:GetPlayers()) do
				local beam = ensureRiver(player)
				if beam then
					local top = BuyService.GetTopTier(player)
					local cfg = top > 0 and GeneratorConfig.Get(top) or nil
					local col = cfg and cfg.color or CYAN
					beam.Color = ColorSequence.new(col)
					beam.Width0 = 1.5 + math.min(top, 12) * 0.4
				end
			end
			task.wait(TICK)
		end
	end)
end

function RiverService.Start()
	if started then
		return
	end
	started = true
	ensureRiverHub()
	updateLoop()
end

return RiverService
