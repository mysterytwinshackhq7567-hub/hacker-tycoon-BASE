-- PlotBuilder - generates each player's plot entirely at runtime.
--
-- SERVER ONLY. Every part is created with Instance.new (neon BaseParts +
-- lights), so nothing is placed manually in Studio. Each player gets a 40x40
-- neon-trimmed floor + (disabled) spawn marker, a grid of buy pads + Core
-- anchors (one cell per tier), and a "Return to NEXUS" pad.
--
-- The plot is built in LOCAL space (centred on origin, facing +Z) and then
-- PivotTo'd onto its ring slot (facing the Core) via WorldLayout. Players spawn
-- at the Nexus hub and teleport here via the recall pad (see HubService).
-- Nonstrict: heavy dynamic instance construction.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GeneratorConfig = require(ReplicatedStorage:WaitForChild("HackerTycoon"):WaitForChild("GeneratorConfig"))
local WorldLayout = require(ReplicatedStorage:WaitForChild("HackerTycoon"):WaitForChild("WorldLayout"))

local PlotBuilder = {}

local PLOT_SIZE = 40
local FLOOR_THICKNESS = 1
local FLOOR_CENTER_Y = FLOOR_THICKNESS / 2
local FLOOR_TOP = FLOOR_THICKNESS

local TRIM_COLOR = Color3.fromRGB(0, 200, 255)
local FLOOR_COLOR = Color3.fromRGB(18, 20, 26)
local SPAWN_COLOR = Color3.fromRGB(0, 255, 120)
local RETURN_COLOR = Color3.fromRGB(255, 160, 0)

local PADS_PER_ROW = 4
local CELL_X = 9
local CELL_Z = 8
local GRID_CENTER_Z = -2
local SPAWN_Z = 14

local plots = {}
local usedSlots = {}
local defaultSpawnsCleared = false

-- The stock Baseplate ships with a SpawnLocation at the origin; remove any such
-- Workspace-level spawns once. Our hub/plot spawns live inside folders/models.
local function clearDefaultSpawns()
	if defaultSpawnsCleared then
		return
	end
	defaultSpawnsCleared = true
	for _, c in ipairs(workspace:GetChildren()) do
		if c:IsA("SpawnLocation") then
			c:Destroy()
		end
	end
end

local function allocateSlot(userId)
	local i = 0
	while usedSlots[i] ~= nil do
		i += 1
	end
	usedSlots[i] = userId
	return i
end

local function cellPosition(tier)
	-- lay tiers out in a grid (PADS_PER_ROW per row), centered on the plot
	local col = (tier - 1) % PADS_PER_ROW
	local row = math.floor((tier - 1) / PADS_PER_ROW)
	local numRows = math.ceil(GeneratorConfig.MaxTier / PADS_PER_ROW)
	local x = (col - (PADS_PER_ROW - 1) / 2) * CELL_X
	local z = GRID_CENTER_Z + (row - (numRows - 1) / 2) * CELL_Z
	return x, z
end

local function newPart(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	local any = p :: any
	for k, v in pairs(props) do
		any[k] = v
	end
	return p
end

local function buildFloor(centerX, parent)
	local floor = newPart({
		Name = "Floor",
		Size = Vector3.new(PLOT_SIZE, FLOOR_THICKNESS, PLOT_SIZE),
		Position = Vector3.new(centerX, FLOOR_CENTER_Y, 0),
		Color = FLOOR_COLOR,
		Material = Enum.Material.SmoothPlastic,
	})
	floor.Parent = parent

	local half = PLOT_SIZE / 2
	local trimY = FLOOR_TOP + 0.3
	local edges = {
		{ size = Vector3.new(PLOT_SIZE, 0.6, 1), pos = Vector3.new(centerX, trimY, -half) },
		{ size = Vector3.new(PLOT_SIZE, 0.6, 1), pos = Vector3.new(centerX, trimY, half) },
		{ size = Vector3.new(1, 0.6, PLOT_SIZE), pos = Vector3.new(centerX - half, trimY, 0) },
		{ size = Vector3.new(1, 0.6, PLOT_SIZE), pos = Vector3.new(centerX + half, trimY, 0) },
	}
	for _, e in ipairs(edges) do
		newPart({
			Name = "Trim",
			Size = e.size,
			Position = e.pos,
			Color = TRIM_COLOR,
			Material = Enum.Material.Neon,
		}).Parent = parent
	end

	for _, sx in ipairs({ -1, 1 }) do
		for _, sz in ipairs({ -1, 1 }) do
			local post = newPart({
				Name = "Post",
				Size = Vector3.new(1, 6, 1),
				Position = Vector3.new(centerX + sx * half, FLOOR_TOP + 3, sz * half),
				Color = TRIM_COLOR,
				Material = Enum.Material.Neon,
			})
			local light = Instance.new("PointLight")
			light.Color = TRIM_COLOR
			light.Range = 18
			light.Brightness = 2
			light.Shadows = false
			light.Parent = post
			post.Parent = parent
		end
	end

	return floor
end

local function buildSpawn(centerX, parent)
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "PlotSpawn"
	spawn.Size = Vector3.new(6, 1, 6)
	spawn.Position = Vector3.new(centerX, FLOOR_TOP + 0.5, SPAWN_Z)
	spawn.Anchored = true
	spawn.Enabled = false -- players spawn at the Nexus hub; this is the recall target
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Color = SPAWN_COLOR
	spawn.Material = Enum.Material.Neon
	spawn.Parent = parent
	return spawn
end

local function buildReturnPad(centerX, parent)
	local pad = newPart({
		Name = "ReturnPad",
		Size = Vector3.new(5, 1, 5),
		Position = Vector3.new(centerX, FLOOR_TOP + 0.5, SPAWN_Z + 5),
		Color = RETURN_COLOR,
		Material = Enum.Material.Neon,
		Transparency = 0.2,
	})
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Jack Out"
	prompt.ObjectText = "Return to NEXUS"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = 0.2
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = pad
	pad.Parent = parent
end

local function setPadLocked(info, locked)
	info.part.Transparency = locked and 1 or 0.2
	info.part.CanCollide = not locked
	info.prompt.Enabled = not locked
	info.billboard.Enabled = not locked
	info.part:SetAttribute("Locked", locked)
end

local function buildPad(tier, centerX, parent)
	local cfg = GeneratorConfig.Get(tier)
	local xOff, zPos = cellPosition(tier)
	local xpos = centerX + xOff

	local pad = newPart({
		Name = "BuyPad",
		Size = Vector3.new(5, 1, 5),
		Position = Vector3.new(xpos, FLOOR_TOP + 0.5, zPos),
		Color = cfg.color,
		Material = Enum.Material.Neon,
	})
	pad:SetAttribute("Tier", tier)

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Buy"
	prompt.ObjectText = string.format("%s  -  %d Bits", cfg.name, cfg.cost)
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = 0.3
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = pad

	local billboard = Instance.new("BillboardGui")
	billboard.Name = "Label"
	billboard.Size = UDim2.fromScale(6, 2)
	billboard.StudsOffsetWorldSpace = Vector3.new(0, 3, 0)
	billboard.AlwaysOnTop = true
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.Code
	label.TextColor3 = cfg.color
	label.TextStrokeTransparency = 0.4
	label.TextScaled = true
	label.Text = string.format("%s  -  %d Bits", cfg.name, cfg.cost)
	label.Parent = billboard
	billboard.Parent = pad

	pad.Parent = parent

	local anchor = newPart({
		Name = "Anchor",
		Size = Vector3.new(1, 1, 1),
		Position = Vector3.new(xpos, FLOOR_TOP + 1.5, zPos),
		Transparency = 1,
		CanCollide = false,
	})
	anchor:SetAttribute("Tier", tier)
	anchor.Parent = parent

	return { part = pad, prompt = prompt, billboard = billboard }, anchor
end

function PlotBuilder.Build(player)
	if plots[player.UserId] then
		return
	end

	clearDefaultSpawns()

	local plotsFolder = workspace:FindFirstChild("Plots")
	if not plotsFolder then
		plotsFolder = Instance.new("Folder")
		plotsFolder.Name = "Plots"
		plotsFolder.Parent = workspace
	end

	local slot = allocateSlot(player.UserId)

	local model = Instance.new("Model")
	model.Name = "Plot_" .. player.UserId
	model:SetAttribute("OwnerUserId", player.UserId)

	-- Build in LOCAL space (centred on origin), then pivot the whole model onto
	-- its ring slot facing the Core. Anchored parts move with PivotTo.
	local floor = buildFloor(0, model)
	local spawn = buildSpawn(0, model)
	buildReturnPad(0, model)

	local pads = {}
	local anchors = {}
	for tier = 1, GeneratorConfig.MaxTier do
		local info, anchor = buildPad(tier, 0, model)
		pads[tier] = info
		anchors[tier] = anchor
		setPadLocked(info, tier ~= 1)
	end

	model.PrimaryPart = floor
	model:PivotTo(WorldLayout.GetPlotCFrame(slot) + Vector3.new(0, FLOOR_CENTER_Y, 0))
	model.Parent = plotsFolder

	plots[player.UserId] = {
		slot = slot,
		model = model,
		pads = pads,
		anchors = anchors,
		spawn = spawn,
	}
end

function PlotBuilder.Remove(player)
	local info = plots[player.UserId]
	if not info then
		return
	end
	usedSlots[info.slot] = nil
	if info.model then
		info.model:Destroy()
	end
	plots[player.UserId] = nil
end

function PlotBuilder.GetPlot(player)
	return plots[player.UserId]
end

function PlotBuilder.GetSpawnPosition(player)
	local info = plots[player.UserId]
	return info and info.spawn and info.spawn.Position or nil
end

function PlotBuilder.GetAnchor(player, tier)
	local info = plots[player.UserId]
	return info and info.anchors[tier] or nil
end

function PlotBuilder.RevealPad(player, tier)
	local info = plots[player.UserId]
	if info and info.pads[tier] then
		setPadLocked(info.pads[tier], false)
	end
end

function PlotBuilder.HidePad(player, tier)
	local info = plots[player.UserId]
	if info and info.pads[tier] then
		setPadLocked(info.pads[tier], true)
	end
end

return PlotBuilder
