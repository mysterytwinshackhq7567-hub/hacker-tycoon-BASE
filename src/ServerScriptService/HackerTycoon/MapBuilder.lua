-- MapBuilder - builds the static shared world once on server start.
--
-- SERVER ONLY. Mirrors PlotBuilder's runtime-neon style. Idempotent.
--   M1: lighting / atmosphere.
--   M2: the Nexus hub (plaza, global spawn, MY RIG recall pad, Directory board).
--   M3: district stub kiosks + the Leaderboard Spire.
-- Later: M4 Core monolith, M5 data rivers.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WorldLayout = require(ReplicatedStorage:WaitForChild("HackerTycoon"):WaitForChild("WorldLayout"))

local MapBuilder = {}

local CYAN = Color3.fromRGB(0, 200, 255)
local GREEN = Color3.fromRGB(0, 255, 120)
local DARK = Color3.fromRGB(14, 16, 22)

local built = false
local hubSpawn = nil
local leaderboardLabel = nil

-- District stubs (shared, always present; each "ignites" when its system ships).
local DISTRICTS = {
	{ name = "EXCHANGE", color = Color3.fromRGB(255, 160, 0), tag = "OFFLINE [S4]" },
	{ name = "/root", color = Color3.fromRGB(0, 255, 120), tag = "OFFLINE [S6]" },
	{ name = "BREACH", color = Color3.fromRGB(255, 40, 90), tag = "OFFLINE [S7]" },
	{ name = "COLLECTIVE", color = Color3.fromRGB(255, 0, 200), tag = "OFFLINE [S8]" },
	{ name = "ARENA", color = Color3.fromRGB(235, 235, 255), tag = "OFFLINE" },
	{ name = "TRADING", color = Color3.fromRGB(0, 200, 255), tag = "LOCKED" },
}

local function ensure(parent, className)
	local inst = parent:FindFirstChildOfClass(className)
	if not inst then
		inst = Instance.new(className)
		inst.Parent = parent
	end
	return inst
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

local function getWorld()
	local w = workspace:FindFirstChild("World")
	if not w then
		w = Instance.new("Folder")
		w.Name = "World"
		w.Parent = workspace
	end
	return w
end

-- Dark neon-cyberpunk mood: midnight, cold ambient, hazy atmosphere, bloom so
-- Neon parts glow. All settable in code; no assets required.
local function setupAtmosphere()
	Lighting.ClockTime = 0
	Lighting.Brightness = 1
	Lighting.Ambient = Color3.fromRGB(18, 22, 32)
	Lighting.OutdoorAmbient = Color3.fromRGB(18, 22, 32)
	Lighting.EnvironmentDiffuseScale = 0.25
	Lighting.EnvironmentSpecularScale = 0.25
	Lighting.FogEnd = 1200

	local atmo = ensure(Lighting, "Atmosphere") :: Atmosphere
	atmo.Density = 0.34
	atmo.Offset = 0.1
	atmo.Color = Color3.fromRGB(45, 50, 80)
	atmo.Decay = Color3.fromRGB(20, 22, 45)
	atmo.Glare = 0.1
	atmo.Haze = 2.5

	local bloom = ensure(Lighting, "BloomEffect") :: BloomEffect
	bloom.Intensity = 0.35
	bloom.Size = 14
	bloom.Threshold = 1.2

	local sky = ensure(Lighting, "Sky") :: Sky
	sky.CelestialBodiesShown = false
	sky.StarCount = 3000
end

-- THE NEXUS: central plaza, global spawn, recall pad, directory, and a
-- placeholder dais where the Core monolith rises in M4.
local function buildHub()
	local world = getWorld()
	local PLAZA = 150
	local half = PLAZA / 2

	newPart({
		Name = "HubFloor",
		Size = Vector3.new(PLAZA, 1, PLAZA),
		Position = Vector3.new(0, 0.5, 0),
		Color = DARK,
		Material = Enum.Material.SmoothPlastic,
	}).Parent = world

	local edges = {
		{ Vector3.new(PLAZA, 0.7, 1.5), Vector3.new(0, 1.35, -half) },
		{ Vector3.new(PLAZA, 0.7, 1.5), Vector3.new(0, 1.35, half) },
		{ Vector3.new(1.5, 0.7, PLAZA), Vector3.new(-half, 1.35, 0) },
		{ Vector3.new(1.5, 0.7, PLAZA), Vector3.new(half, 1.35, 0) },
	}
	for _, e in ipairs(edges) do
		newPart({
			Name = "HubTrim",
			Size = e[1],
			Position = e[2],
			Color = CYAN,
			Material = Enum.Material.Neon,
		}).Parent = world
	end

	for i = 0, 7 do
		local a = (i / 8) * math.pi * 2
		local r = half - 8
		local post = newPart({
			Name = "HubPillar",
			Size = Vector3.new(2, 18, 2),
			Position = Vector3.new(math.sin(a) * r, 9.5, math.cos(a) * r),
			Color = CYAN,
			Material = Enum.Material.Neon,
		})
		local light = Instance.new("PointLight")
		light.Color = CYAN
		light.Range = 28
		light.Brightness = 2
		light.Shadows = false
		light.Parent = post
		post.Parent = world
	end

	newPart({
		Name = "CoreDais",
		Size = Vector3.new(22, 2, 22),
		Position = Vector3.new(0, 1, 0),
		Color = Color3.fromRGB(28, 32, 46),
		Material = Enum.Material.Metal,
	}).Parent = world
	newPart({
		Name = "CoreDaisRing",
		Size = Vector3.new(24, 0.6, 24),
		Position = Vector3.new(0, 2.2, 0),
		Color = CYAN,
		Material = Enum.Material.Neon,
	}).Parent = world

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "HubSpawn"
	spawn.Size = Vector3.new(8, 1, 8)
	spawn.Position = WorldLayout.HUB_SPAWN_POS + Vector3.new(0, 1.5, 0)
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Color = GREEN
	spawn.Material = Enum.Material.Neon
	spawn.Parent = world
	hubSpawn = spawn

	local recall = newPart({
		Name = "RecallPad",
		Size = Vector3.new(7, 1, 7),
		Position = WorldLayout.HUB_SPAWN_POS + Vector3.new(0, 1, 14),
		Color = GREEN,
		Material = Enum.Material.Neon,
		Transparency = 0.2,
	})
	local rprompt = Instance.new("ProximityPrompt")
	rprompt.ActionText = "Recall"
	rprompt.ObjectText = "MY RIG"
	rprompt.KeyboardKeyCode = Enum.KeyCode.E
	rprompt.HoldDuration = 0.2
	rprompt.MaxActivationDistance = 10
	rprompt.RequiresLineOfSight = false
	rprompt.Parent = recall
	recall.Parent = world

	local dirPillar = newPart({
		Name = "Directory",
		Size = Vector3.new(2, 12, 2),
		Position = WorldLayout.HUB_SPAWN_POS + Vector3.new(22, 6, 0),
		Color = CYAN,
		Material = Enum.Material.Neon,
	})
	dirPillar.Parent = world
	local dirGui = Instance.new("BillboardGui")
	dirGui.Name = "DirectoryBoard"
	dirGui.Size = UDim2.fromScale(18, 11)
	dirGui.StudsOffsetWorldSpace = Vector3.new(0, 9, 0)
	dirGui.MaxDistance = 220
	local dirLabel = Instance.new("TextLabel")
	dirLabel.Size = UDim2.fromScale(1, 1)
	dirLabel.BackgroundColor3 = Color3.fromRGB(6, 8, 12)
	dirLabel.BackgroundTransparency = 0.25
	dirLabel.Font = Enum.Font.Code
	dirLabel.TextColor3 = GREEN
	dirLabel.TextXAlignment = Enum.TextXAlignment.Left
	dirLabel.TextYAlignment = Enum.TextYAlignment.Top
	dirLabel.TextScaled = true
	local lines = {
		"> ls /districts",
		"",
		"NEXUS........ ONLINE",
		"STACKS....... ONLINE",
		"EXCHANGE..... OFFLINE [S4]",
		"/root........ OFFLINE [S6]",
		"BREACH....... OFFLINE [S7]",
		"COLLECTIVE... OFFLINE [S8]",
		"ARENA........ OFFLINE",
	}
	dirLabel.Text = table.concat(lines, string.char(10))
	dirLabel.Parent = dirGui
	dirGui.Parent = dirPillar
end

-- Six labeled district terminals ringing the plaza (stubs until their session).
local function buildDistrictKiosks()
	local world = getWorld()
	local R = 60
	for i, d in ipairs(DISTRICTS) do
		local a = math.rad(30 + (i - 1) * 60)
		local kiosk = newPart({
			Name = "Kiosk_" .. d.name,
			Size = Vector3.new(5, 8, 1.5),
			Position = Vector3.new(math.sin(a) * R, 4.5, math.cos(a) * R),
			Color = d.color,
			Material = Enum.Material.Neon,
			Transparency = 0.45, -- dim = "offline"
		})
		kiosk.CFrame = CFrame.lookAt(kiosk.Position, Vector3.new(0, 4.5, 0))
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Access"
		prompt.ObjectText = d.name .. "  " .. d.tag
		prompt.KeyboardKeyCode = Enum.KeyCode.E
		prompt.HoldDuration = 0.2
		prompt.MaxActivationDistance = 10
		prompt.RequiresLineOfSight = false
		prompt.Parent = kiosk
		local bg = Instance.new("BillboardGui")
		bg.Size = UDim2.fromScale(9, 3)
		bg.StudsOffsetWorldSpace = Vector3.new(0, 6, 0)
		bg.MaxDistance = 200
		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.fromScale(1, 1)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.Code
		lbl.TextColor3 = d.color
		lbl.TextStrokeTransparency = 0.4
		lbl.TextScaled = true
		lbl.Text = d.name .. string.char(10) .. d.tag
		lbl.Parent = bg
		bg.Parent = kiosk
		kiosk.Parent = world
	end
end

-- Leaderboard Spire: a neon obelisk with a live top-Bits board (LeaderboardService).
local function buildLeaderboard()
	local world = getWorld()
	local spire = newPart({
		Name = "LeaderboardSpire",
		Size = Vector3.new(3, 18, 3),
		Position = WorldLayout.HUB_SPAWN_POS + Vector3.new(-22, 9, 0),
		Color = CYAN,
		Material = Enum.Material.Neon,
	})
	spire.Parent = world
	local bg = Instance.new("BillboardGui")
	bg.Name = "Board"
	bg.Size = UDim2.fromScale(16, 12)
	bg.StudsOffsetWorldSpace = Vector3.new(0, 13, 0)
	bg.MaxDistance = 220
	local lbl = Instance.new("TextLabel")
	lbl.Name = "LeaderboardLabel"
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundColor3 = Color3.fromRGB(6, 8, 12)
	lbl.BackgroundTransparency = 0.25
	lbl.Font = Enum.Font.Code
	lbl.TextColor3 = GREEN
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.TextYAlignment = Enum.TextYAlignment.Top
	lbl.TextScaled = true
	lbl.Text = "> top --bits" .. string.char(10) .. "(loading...)"
	lbl.Parent = bg
	bg.Parent = spire
	leaderboardLabel = lbl
end

-- Bright neon orientation trim: a glowing ring around the Core base + a bold border
-- and tall lit corner beacons around the Nexus plaza, so players can find the centre
-- of the map from anywhere. Pure cosmetic; does not touch the Core's own logic.
local function buildOrientationTrim()
	local world = getWorld()
	local PLAZA = 150
	local half = PLAZA / 2

	-- Plaza border: a bright neon rail running the full perimeter.
	local borderY = 2.2
	local borderSpecs = {
		{ Vector3.new(PLAZA + 2, 1.2, 1.2), Vector3.new(0, borderY, -half) },
		{ Vector3.new(PLAZA + 2, 1.2, 1.2), Vector3.new(0, borderY, half) },
		{ Vector3.new(1.2, 1.2, PLAZA + 2), Vector3.new(-half, borderY, 0) },
		{ Vector3.new(1.2, 1.2, PLAZA + 2), Vector3.new(half, borderY, 0) },
	}
	for _, b in ipairs(borderSpecs) do
		newPart({
			Name = "PlazaBorder",
			Size = b[1],
			Position = b[2],
			Color = CYAN,
			Material = Enum.Material.Neon,
			CanCollide = false,
		}).Parent = world
	end
	-- Tall lit corner beacons at the 4 plaza corners (visible from afar).
	for _, cx in ipairs({ -half, half }) do
		for _, cz in ipairs({ -half, half }) do
			local beacon = newPart({
				Name = "PlazaBeacon",
				Size = Vector3.new(1.5, 26, 1.5),
				Position = Vector3.new(cx, 13, cz),
				Color = CYAN,
				Material = Enum.Material.Neon,
				CanCollide = false,
			})
			local pl = Instance.new("PointLight")
			pl.Color = CYAN
			pl.Brightness = 3
			pl.Range = 40
			pl.Shadows = false
			pl.Parent = beacon
			beacon.Parent = world
		end
	end

	-- Core base: stacked bright neon rings around the foot of the Core shaft so the
	-- monolith's base glows and reads as the map's centre.
	for i = 0, 2 do
		newPart({
			Name = "CoreBaseRing",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.8, 13 - i * 2, 13 - i * 2),
			CFrame = CFrame.new(0, 3 + i * 2, 0) * CFrame.Angles(0, 0, math.rad(90)),
			Color = CYAN,
			Material = Enum.Material.Neon,
			CanCollide = false,
		}).Parent = world
	end
	local baseGlow = newPart({
		Name = "CoreBaseGlow",
		Size = Vector3.new(1, 1, 1),
		Position = Vector3.new(0, 5, 0),
		Transparency = 1,
		CanCollide = false,
	})
	local bl = Instance.new("PointLight")
	bl.Color = CYAN
	bl.Brightness = 4
	bl.Range = 45
	bl.Shadows = false
	bl.Parent = baseGlow
	baseGlow.Parent = world
end

function MapBuilder.GetHubSpawn()
	return hubSpawn
end

function MapBuilder.GetLeaderboardLabel()
	return leaderboardLabel
end

function MapBuilder.Build()
	if built then
		return
	end
	built = true
	setupAtmosphere()
	buildHub()
	buildDistrictKiosks()
	buildLeaderboard()
	buildOrientationTrim()
end

return MapBuilder
