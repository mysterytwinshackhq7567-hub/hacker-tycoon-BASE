-- BuildVoid - the VOID room (Session 5A "InteriorWorld").
--
-- SERVER ONLY. Self-contained ModuleScript. Builds one enterable building:
-- KEY "VOID" - a completely empty, near-black dead-end room. No exterior sign
-- (entry.sign is the empty string). The only object inside is a single sign on a
-- thin post reading exactly "wrong one." - unsettling, deliberate emptiness.
--
-- Reads ALL coordinates/colors/sizes from InteriorConfig (single source of truth).
-- Touches nothing else: creates only new instances under the parent Model passed in.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local InteriorConfig = require(ReplicatedStorage:WaitForChild("HackerTycoon"):WaitForChild("InteriorConfig"))

local BuildVoid = {}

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

-- Near-black structural tone (darker than the standard DARK to sell the void).
local VOID_BLACK = Color3.fromRGB(6, 6, 9)

function BuildVoid.Build(parent)
	local entry = InteriorConfig.GetBuilding("VOID")
	local base = InteriorConfig.BuildingBaseCFrame("VOID")
	if not entry or not base then
		return nil
	end
	local size = entry.size
	local accent = entry.color

	-- base is at floor level (world y=1). Local -Z faces the Core (the door wall),
	-- local +Z runs deeper into the room, local +Y is up.
	local function L(x, y, z)
		return base * CFrame.new(x, y, z)
	end

	local model = Instance.new("Model")
	model.Name = "VOID_Building"
	model.Parent = parent

	local halfX = size.X / 2
	local halfZ = size.Z / 2
	local wallThick = 2
	local height = size.Y

	-- Floor slab (top at world y=1, i.e. local y=0).
	local floor = newPart({
		Name = "Floor",
		Size = Vector3.new(size.X, 1, size.Z),
		CFrame = L(0, -0.5, 0),
		Color = VOID_BLACK,
		Material = Enum.Material.Slate,
	})
	floor.Parent = model
	model.PrimaryPart = floor

	-- Ceiling slab.
	local roof = newPart({
		Name = "Roof",
		Size = Vector3.new(size.X, 1, size.Z),
		CFrame = L(0, height + 0.5, 0),
		Color = VOID_BLACK,
		Material = Enum.Material.Slate,
	})
	roof.Parent = model

	-- Back wall (local +Z, far from the Core).
	local backWall = newPart({
		Name = "BackWall",
		Size = Vector3.new(size.X, height, wallThick),
		CFrame = L(0, height / 2, halfZ),
		Color = VOID_BLACK,
		Material = Enum.Material.Slate,
	})
	backWall.Parent = model

	-- Side walls (local +/-X).
	local leftWall = newPart({
		Name = "LeftWall",
		Size = Vector3.new(wallThick, height, size.Z),
		CFrame = L(-halfX, height / 2, 0),
		Color = VOID_BLACK,
		Material = Enum.Material.Slate,
	})
	leftWall.Parent = model

	local rightWall = newPart({
		Name = "RightWall",
		Size = Vector3.new(wallThick, height, size.Z),
		CFrame = L(halfX, height / 2, 0),
		Color = VOID_BLACK,
		Material = Enum.Material.Slate,
	})
	rightWall.Parent = model

	-- Door wall (local -Z, Core-facing): two side pillars + a lintel leave a
	-- ~12 wide x 14 tall opening centered on the wall so the player can walk in.
	local doorW = 12
	local doorH = 14
	local sidePillarW = (size.X - doorW) / 2
	local pillarOffsetX = (doorW + sidePillarW) / 2

	local doorLeft = newPart({
		Name = "DoorPillarLeft",
		Size = Vector3.new(sidePillarW, height, wallThick),
		CFrame = L(-pillarOffsetX, height / 2, -halfZ),
		Color = VOID_BLACK,
		Material = Enum.Material.Slate,
	})
	doorLeft.Parent = model

	local doorRight = newPart({
		Name = "DoorPillarRight",
		Size = Vector3.new(sidePillarW, height, wallThick),
		CFrame = L(pillarOffsetX, height / 2, -halfZ),
		Color = VOID_BLACK,
		Material = Enum.Material.Slate,
	})
	doorRight.Parent = model

	local lintelH = height - doorH
	local lintel = newPart({
		Name = "DoorLintel",
		Size = Vector3.new(doorW, lintelH, wallThick),
		CFrame = L(0, doorH + lintelH / 2, -halfZ),
		Color = VOID_BLACK,
		Material = Enum.Material.Slate,
	})
	lintel.Parent = model

	-- Almost no neon: a single faint dim light, just enough to see the room is empty.
	local glowSeed = newPart({
		Name = "FaintGlow",
		Size = Vector3.new(2, 2, 2),
		CFrame = L(0, height - 4, 0),
		Color = accent,
		Material = Enum.Material.Neon,
		Transparency = 0.6,
		CanCollide = false,
	})
	glowSeed.Parent = model

	local dimLight = Instance.new("PointLight")
	dimLight.Color = Color3.fromRGB(70, 70, 95) -- faint grey-blue: dim, but actually casts light
	dimLight.Brightness = 0.7
	dimLight.Range = 26
	dimLight.Shadows = false
	dimLight.Parent = glowSeed

	-- The ONLY object inside: a thin post against the far wall carrying a small
	-- sign that reads exactly "wrong one." Nothing else at all.
	local post = newPart({
		Name = "SignPost",
		Size = Vector3.new(0.4, 9, 0.4),
		CFrame = L(0, 4.5, halfZ - 3),
		Color = Color3.fromRGB(20, 20, 26),
		Material = Enum.Material.Metal,
		CanCollide = true,
	})
	post.Parent = model

	local signBoard = newPart({
		Name = "SignBoard",
		Size = Vector3.new(8, 3, 0.2),
		CFrame = L(0, 8, halfZ - 3.1),
		Color = Color3.fromRGB(14, 14, 18),
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
	})
	signBoard.Parent = model

	-- SurfaceGui facing the door (local -Z), so the player reads it on entry.
	local surf = Instance.new("SurfaceGui")
	surf.Name = "VoidSign"
	surf.Face = Enum.NormalId.Front
	surf.CanvasSize = Vector2.new(400, 150)
	surf.LightInfluence = 0
	surf.AlwaysOnTop = false
	surf.Adornee = signBoard
	surf.Parent = signBoard

	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.Code
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(135, 135, 155) -- legible dim grey (NOT near-black accent)
	label.Text = "wrong one."
	label.Parent = surf

	return model
end

return BuildVoid
