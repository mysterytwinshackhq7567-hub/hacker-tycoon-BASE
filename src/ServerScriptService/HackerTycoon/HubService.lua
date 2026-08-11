-- HubService - server-authoritative hub<->plot teleport pads.
--
-- SERVER ONLY. Handles the Nexus "MY RIG" recall pad and each plot's
-- "Return to NEXUS" pad via ProximityPrompt triggers. Teleporting is an
-- in-place character PivotTo (same server), so it's instant.

local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ProximityPromptService = game:GetService("ProximityPromptService")

local modules = ServerScriptService:WaitForChild("HackerTycoon")
local PlotBuilder = require(modules:WaitForChild("PlotBuilder"))
local WorldLayout = require(ReplicatedStorage:WaitForChild("HackerTycoon"):WaitForChild("WorldLayout"))

local HubService = {}

local started = false

local function teleport(player, pos)
	local char = player.Character
	if char then
		char:PivotTo(CFrame.new(pos))
	end
end

local function onPromptTriggered(prompt, player)
	local pad = prompt.Parent
	if not pad then
		return
	end
	if pad.Name == "RecallPad" then
		local pos = PlotBuilder.GetSpawnPosition(player)
		if pos then
			teleport(player, pos + Vector3.new(0, 5, 0))
		end
	elseif pad.Name == "ReturnPad" then
		teleport(player, WorldLayout.HUB_SPAWN_POS + Vector3.new(0, 6, 0))
	end
end

function HubService.Start()
	if started then
		return
	end
	started = true
	ProximityPromptService.PromptTriggered:Connect(onPromptTriggered)
end

return HubService
