-- BuyService - server-authoritative purchase flow for Cores.
--
-- SERVER ONLY. Listens for ProximityPrompt triggers on buy pads, validates the
-- purchase entirely on the server (plot ownership + affordability via
-- PlayerEconomy.TrySpend), and on success spawns the tier's neon Core at its
-- anchor, marks it owned, hides the bought pad, and reveals the next tier.
-- The client only ever triggers a prompt; it can never set Bits or force a buy.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local TweenService = game:GetService("TweenService")

local modules = ServerScriptService:WaitForChild("HackerTycoon")
local GeneratorConfig = require(ReplicatedStorage:WaitForChild("HackerTycoon"):WaitForChild("GeneratorConfig"))
local PlayerEconomy = require(modules:WaitForChild("PlayerEconomy"))
local PlotBuilder = require(modules:WaitForChild("PlotBuilder"))

local BuyService = {}

-- userId -> { [tier] = true }
local owned = {}
local started = false

local function spawnCore(player, tier, cfg)
	local plot = PlotBuilder.GetPlot(player)
	if not plot then
		return
	end
	local anchor = plot.anchors[tier]
	if not anchor then
		return
	end

	local core = Instance.new("Part")
	core.Name = "Core_" .. tier
	core.Anchored = true
	core.CanCollide = false
	core.Size = Vector3.new(0.5, 0.5, 0.5) -- starts small; ignition tween pops it to full
	core.Position = anchor.Position + Vector3.new(0, 2, 0)
	core.Material = Enum.Material.Neon
	core.Color = cfg.color
	core:SetAttribute("Tier", tier)

	local light = Instance.new("PointLight")
	light.Color = cfg.color
	light.Range = 14
	light.Brightness = 3
	light.Shadows = false
	light.Parent = core

	local pe = Instance.new("ParticleEmitter")
	pe.Color = ColorSequence.new(cfg.color)
	pe.Lifetime = NumberRange.new(0.6, 1.0)
	pe.Rate = 12
	pe.Speed = NumberRange.new(1, 2)
	pe.SpreadAngle = Vector2.new(20, 20)
	pe.Size = NumberSequence.new(0.4)
	pe.Transparency = NumberSequence.new(0.3)
	pe.Parent = core

	local bg = Instance.new("BillboardGui")
	bg.Name = "Label"
	bg.Size = UDim2.fromScale(5, 1.4)
	bg.StudsOffsetWorldSpace = Vector3.new(0, 2.5, 0)
	bg.AlwaysOnTop = true
	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.Code
	lbl.TextColor3 = cfg.color
	lbl.TextStrokeTransparency = 0.4
	lbl.TextScaled = true
	lbl.Text = string.format("%s  +%d/s", cfg.name, cfg.rate)
	lbl.Parent = bg
	bg.Parent = core

	core.Parent = plot.model

	-- ignition: pop the Core in with a scale-up, light flash, and particle burst
	TweenService:Create(core, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = Vector3.new(3, 3, 3) }):Play()
	light.Brightness = 8
	TweenService:Create(light, TweenInfo.new(0.6), { Brightness = 3 }):Play()
	pe:Emit(25)

	return core
end

-- Server-validated purchase. Returns true on success, or false + a reason code.
function BuyService.TryBuy(player, tier)
	local plot = PlotBuilder.GetPlot(player)
	if not plot then
		return false, "noplot"
	end
	local padInfo = plot.pads[tier]
	if not padInfo then
		return false, "nopad"
	end
	if padInfo.part:GetAttribute("Locked") then
		return false, "locked"
	end

	local set = owned[player.UserId]
	if set and set[tier] then
		return false, "owned"
	end

	local cfg = GeneratorConfig.Get(tier)
	if not cfg then
		return false, "nocfg"
	end

	if not PlayerEconomy.TrySpend(player, cfg.cost) then
		return false, "broke"
	end

	if not set then
		set = {}
		owned[player.UserId] = set
	end
	set[tier] = true

	spawnCore(player, tier, cfg)
	PlotBuilder.HidePad(player, tier)
	if tier < GeneratorConfig.MaxTier then
		PlotBuilder.RevealPad(player, tier + 1)
	end
	return true
end

local function onPromptTriggered(prompt, player)
	local pad = prompt.Parent
	if not pad or pad.Name ~= "BuyPad" then
		return
	end
	local plotModel = pad.Parent
	local ownerId = plotModel and plotModel:GetAttribute("OwnerUserId")
	if ownerId ~= player.UserId then
		return -- you can only buy on your own plot
	end
	local tier = pad:GetAttribute("Tier")
	if tier then
		BuyService.TryBuy(player, tier)
	end
end

-- Sum of rates for every Core a player owns (used by the income loop in Chunk 4).
function BuyService.GetTotalRate(player)
	local set = owned[player.UserId]
	if not set then
		return 0
	end
	local sum = 0
	for tier in pairs(set) do
		local cfg = GeneratorConfig.Get(tier)
		if cfg then
			sum += cfg.rate
		end
	end
	return sum
end

function BuyService.GetOwnedCount(player)
	local set = owned[player.UserId]
	if not set then
		return 0
	end
	local n = 0
	for _ in pairs(set) do
		n += 1
	end
	return n
end

-- Highest Core tier a single player owns (drives that player's data-stream river).
function BuyService.GetTopTier(player)
	local set = owned[player.UserId]
	if not set then
		return 0
	end
	local top = 0
	for tier in pairs(set) do
		if tier > top then
			top = tier
		end
	end
	return top
end

-- Highest Core tier owned by ANY player on the server (drives the Core monolith).
function BuyService.GetServerTopTier()
	local top = 0
	for _, set in pairs(owned) do
		for tier in pairs(set) do
			if tier > top then
				top = tier
			end
		end
	end
	return top
end

-- Grant a Core with NO cost (used when loading a save): mark owned, spawn it,
-- hide its pad, reveal the next tier. Idempotent per tier.
function BuyService.GrantCore(player, tier)
	local cfg = GeneratorConfig.Get(tier)
	if not cfg then
		return
	end
	local set = owned[player.UserId]
	if not set then
		set = {}
		owned[player.UserId] = set
	end
	if set[tier] then
		return
	end
	set[tier] = true
	spawnCore(player, tier, cfg)
	PlotBuilder.HidePad(player, tier)
	if tier < GeneratorConfig.MaxTier then
		PlotBuilder.RevealPad(player, tier + 1)
	end
end

-- Sorted list of tiers a player owns (used when saving).
function BuyService.GetOwnedTiers(player)
	local set = owned[player.UserId]
	local list = {}
	if set then
		for tier in pairs(set) do
			list[#list + 1] = tier
		end
	end
	table.sort(list)
	return list
end

function BuyService.Cleanup(player)
	owned[player.UserId] = nil
end

function BuyService.Start()
	if started then
		return
	end
	started = true
	ProximityPromptService.PromptTriggered:Connect(onPromptTriggered)
end

return BuyService
