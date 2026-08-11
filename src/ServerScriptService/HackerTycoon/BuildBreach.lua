-- BuildBreach - assembles THE BREACH HQ interior (Session 5A "InteriorWorld").
--
-- SERVER ONLY. Self-contained ModuleScript. Reads ALL coordinates/colors/sizes
-- from ReplicatedStorage.HackerTycoon.InteriorConfig (the single source of truth)
-- and touches NOTHING else - no existing gameplay module, no existing instance.
--
-- KEY "BREACH": a dark, intimidating RAID-PLANNING ROOM (82 x 26 x 82, red neon,
-- dead end). Central planning table under a floating red holo-map (grid + thin
-- translucent neon), fake weapons mounted on wall racks (geometric gun/blade
-- silhouettes in dark parts with red neon edges), harsh red rim lighting, and ONE
-- SECRET ROOM concealed behind a sliding wall-mounted weapon rack (gap leads into
-- a small hidden room with an ominous neon sign). Clear walk path door -> table.
--
-- Interface: M.Build(parent) -> Model (named "BREACH_Building"). Prints nothing.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local InteriorConfig = require(ReplicatedStorage:WaitForChild("HackerTycoon"):WaitForChild("InteriorConfig"))

local BuildBreach = {}

local KEY = "BREACH"
local WALL_THICK = 1.5
local DOOR_WIDTH = 12
local DOOR_HEIGHT = 14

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

local function addLight(parent, color, range, brightness)
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = range or 24
	light.Brightness = brightness or 2
	light.Shadows = false
	light.Parent = parent
	return light
end

-- A small posed geometric neon zombie figure (sickly green, CanCollide=false).
local function buildZombie(model, base, cf)
	local green = Color3.fromRGB(70, 170, 60)
	local function limb(name, size, localCF)
		local p = newPart({
			Name = "Zombie_" .. name,
			Size = size,
			CFrame = cf * localCF,
			Color = green,
			Material = Enum.Material.Neon,
			CanCollide = false,
			Transparency = 0.1,
			Parent = model,
		})
		return p
	end
	limb("Torso", Vector3.new(1.8, 2.6, 1), CFrame.new(0, 3.1, 0))
	limb("Head", Vector3.new(1.1, 1.1, 1.1), CFrame.new(0, 4.9, 0))
	-- Arms reaching forward (toward -Z local of the figure cf).
	limb("ArmL", Vector3.new(0.7, 2.2, 0.7), CFrame.new(-1.3, 3.4, -0.6) * CFrame.Angles(math.rad(-60), 0, 0))
	limb("ArmR", Vector3.new(0.7, 2.2, 0.7), CFrame.new(1.3, 3.4, -0.6) * CFrame.Angles(math.rad(-60), 0, 0))
	limb("LegL", Vector3.new(0.8, 2.4, 0.8), CFrame.new(-0.6, 1.1, 0))
	limb("LegR", Vector3.new(0.8, 2.4, 0.8), CFrame.new(0.6, 1.1, 0))
end

-- A geometric weapon silhouette (dark body + red neon edges), CanCollide=false,
-- mounted flat against a wall. `flip` mirrors it so racks can mix shapes.
local function buildWeapon(model, accent, cf, flip)
	local dark = InteriorConfig.DARK
	local s = flip and -1 or 1
	-- Long barrel/body.
	newPart({
		Name = "Weapon_Body",
		Size = Vector3.new(5.5, 0.9, 0.4),
		CFrame = cf,
		Color = dark,
		Material = Enum.Material.Metal,
		CanCollide = false,
		Parent = model,
	})
	-- Neon edge accent along the body.
	newPart({
		Name = "Weapon_Edge",
		Size = Vector3.new(5.5, 0.2, 0.45),
		CFrame = cf * CFrame.new(0, 0.55, 0.02),
		Color = accent,
		Material = Enum.Material.Neon,
		CanCollide = false,
		Parent = model,
	})
	-- Stock / grip block.
	newPart({
		Name = "Weapon_Stock",
		Size = Vector3.new(1.6, 1.4, 0.45),
		CFrame = cf * CFrame.new(-2.2 * s, -0.7, 0),
		Color = dark,
		Material = Enum.Material.Metal,
		CanCollide = false,
		Parent = model,
	})
	-- Magazine / trigger fin.
	newPart({
		Name = "Weapon_Mag",
		Size = Vector3.new(0.5, 1.8, 0.45),
		CFrame = cf * CFrame.new(0.5 * s, -1.0, 0) * CFrame.Angles(0, 0, math.rad(12 * s)),
		Color = accent,
		Material = Enum.Material.Neon,
		CanCollide = false,
		Transparency = 0.15,
		Parent = model,
	})
end

-- A bladed weapon silhouette (dagger/sword) mounted flat on a wall.
local function buildBlade(model, accent, cf)
	local dark = InteriorConfig.DARK
	newPart({
		Name = "Blade_Edge",
		Size = Vector3.new(0.6, 5.5, 0.35),
		CFrame = cf,
		Color = accent,
		Material = Enum.Material.Neon,
		CanCollide = false,
		Transparency = 0.1,
		Parent = model,
	})
	newPart({
		Name = "Blade_Spine",
		Size = Vector3.new(0.3, 5.5, 0.45),
		CFrame = cf * CFrame.new(0.3, 0, 0),
		Color = dark,
		Material = Enum.Material.Metal,
		CanCollide = false,
		Parent = model,
	})
	newPart({
		Name = "Blade_Guard",
		Size = Vector3.new(2.4, 0.5, 0.45),
		CFrame = cf * CFrame.new(0, -2.6, 0),
		Color = dark,
		Material = Enum.Material.Metal,
		CanCollide = false,
		Parent = model,
	})
	newPart({
		Name = "Blade_Hilt",
		Size = Vector3.new(0.6, 1.6, 0.45),
		CFrame = cf * CFrame.new(0, -3.6, 0),
		Color = accent,
		Material = Enum.Material.Neon,
		CanCollide = false,
		Parent = model,
	})
end

function BuildBreach.Build(parent)
	local entry = InteriorConfig.GetBuilding(KEY)
	local base = InteriorConfig.BuildingBaseCFrame(KEY)
	if not entry or not base then
		return nil
	end
	local size = entry.size
	local accent = entry.color
	local dark = InteriorConfig.DARK

	local function L(x, y, z)
		return base * CFrame.new(x, y, z)
	end

	local model = Instance.new("Model")
	model.Name = KEY .. "_Building"
	model.Parent = parent

	local halfX = size.X / 2
	local halfZ = size.Z / 2
	local height = size.Y

	---------------------------------------------------------------
	-- SHELL: floor, roof, walls (with a doorway opening on local -Z).
	---------------------------------------------------------------
	local floor = newPart({
		Name = "Floor",
		Size = Vector3.new(size.X, 1, size.Z),
		CFrame = L(0, -0.5, 0), -- top at local y=0 (world y=1)
		Color = dark,
		Material = Enum.Material.SmoothPlastic,
		Parent = model,
	})
	model.PrimaryPart = floor

	-- Neon floor seams (cross) for the menacing red glow underfoot.
	newPart({
		Name = "FloorSeamX",
		Size = Vector3.new(size.X, 0.15, 0.6),
		CFrame = L(0, 0.08, 0),
		Color = accent,
		Material = Enum.Material.Neon,
		Transparency = 0.3,
		Parent = model,
	})
	newPart({
		Name = "FloorSeamZ",
		Size = Vector3.new(0.6, 0.15, size.Z),
		CFrame = L(0, 0.08, 0),
		Color = accent,
		Material = Enum.Material.Neon,
		Transparency = 0.3,
		Parent = model,
	})

	newPart({
		Name = "Roof",
		Size = Vector3.new(size.X, 1, size.Z),
		CFrame = L(0, height + 0.5, 0),
		Color = dark,
		Material = Enum.Material.SmoothPlastic,
		Parent = model,
	})

	-- Back wall (local +Z, deep), and the two side walls (local +/-X).
	newPart({
		Name = "WallBack",
		Size = Vector3.new(size.X, height, WALL_THICK),
		CFrame = L(0, height / 2, halfZ - WALL_THICK / 2),
		Color = dark,
		Material = Enum.Material.SmoothPlastic,
		Parent = model,
	})
	newPart({
		Name = "WallLeft",
		Size = Vector3.new(WALL_THICK, height, size.Z),
		CFrame = L(-halfX + WALL_THICK / 2, height / 2, 0),
		Color = dark,
		Material = Enum.Material.SmoothPlastic,
		Parent = model,
	})
	-- Right wall is split into two segments leaving a real ~7-wide concealed gap
	-- (the secret-room passage) centred at local z = SECRET_Z. The sliding weapon
	-- rack built later sits flush over this gap to hide it.
	local SECRET_Z = 6
	local SECRET_GAP = 7
	-- Front segment: from the front wall to the near edge of the gap.
	local rwFrontZ0 = -halfZ
	local rwFrontZ1 = SECRET_Z - SECRET_GAP / 2
	local rwFrontLen = rwFrontZ1 - rwFrontZ0
	newPart({
		Name = "WallRightFront",
		Size = Vector3.new(WALL_THICK, height, rwFrontLen),
		CFrame = L(halfX - WALL_THICK / 2, height / 2, (rwFrontZ0 + rwFrontZ1) / 2),
		Color = dark,
		Material = Enum.Material.SmoothPlastic,
		Parent = model,
	})
	-- Back segment: from the far edge of the gap to the back wall.
	local rwBackZ0 = SECRET_Z + SECRET_GAP / 2
	local rwBackZ1 = halfZ
	local rwBackLen = rwBackZ1 - rwBackZ0
	newPart({
		Name = "WallRightBack",
		Size = Vector3.new(WALL_THICK, height, rwBackLen),
		CFrame = L(halfX - WALL_THICK / 2, height / 2, (rwBackZ0 + rwBackZ1) / 2),
		Color = dark,
		Material = Enum.Material.SmoothPlastic,
		Parent = model,
	})
	-- A lintel above the concealed gap so it reads as part of the wall from afar.
	newPart({
		Name = "WallRightGapLintel",
		Size = Vector3.new(WALL_THICK, height - DOOR_HEIGHT, SECRET_GAP),
		CFrame = L(halfX - WALL_THICK / 2, DOOR_HEIGHT + (height - DOOR_HEIGHT) / 2, SECRET_Z),
		Color = dark,
		Material = Enum.Material.SmoothPlastic,
		Parent = model,
	})

	-- Front wall (local -Z, faces the Core) = two pillars + a lintel = DOORWAY.
	local frontZ = -halfZ + WALL_THICK / 2
	local sidePanelW = (size.X - DOOR_WIDTH) / 2
	newPart({
		Name = "WallFrontLeft",
		Size = Vector3.new(sidePanelW, height, WALL_THICK),
		CFrame = L(-(DOOR_WIDTH / 2 + sidePanelW / 2), height / 2, frontZ),
		Color = dark,
		Material = Enum.Material.SmoothPlastic,
		Parent = model,
	})
	newPart({
		Name = "WallFrontRight",
		Size = Vector3.new(sidePanelW, height, WALL_THICK),
		CFrame = L(DOOR_WIDTH / 2 + sidePanelW / 2, height / 2, frontZ),
		Color = dark,
		Material = Enum.Material.SmoothPlastic,
		Parent = model,
	})
	newPart({
		Name = "WallFrontLintel",
		Size = Vector3.new(DOOR_WIDTH, height - DOOR_HEIGHT, WALL_THICK),
		CFrame = L(0, DOOR_HEIGHT + (height - DOOR_HEIGHT) / 2, frontZ),
		Color = dark,
		Material = Enum.Material.SmoothPlastic,
		Parent = model,
	})

	---------------------------------------------------------------
	-- Neon edge trim (vertical corner posts + door frame) in accent red.
	---------------------------------------------------------------
	local corners = {
		Vector3.new(-halfX + 0.4, 0, -halfZ + 0.4),
		Vector3.new(halfX - 0.4, 0, -halfZ + 0.4),
		Vector3.new(-halfX + 0.4, 0, halfZ - 0.4),
		Vector3.new(halfX - 0.4, 0, halfZ - 0.4),
	}
	for i, c in ipairs(corners) do
		newPart({
			Name = "EdgePost" .. i,
			Size = Vector3.new(0.7, height, 0.7),
			CFrame = L(c.X, height / 2, c.Z),
			Color = accent,
			Material = Enum.Material.Neon,
			Parent = model,
		})
	end
	-- Door frame glow (two jambs + a header bar).
	newPart({
		Name = "DoorJambL",
		Size = Vector3.new(0.6, DOOR_HEIGHT, 0.8),
		CFrame = L(-DOOR_WIDTH / 2, DOOR_HEIGHT / 2, frontZ),
		Color = accent,
		Material = Enum.Material.Neon,
		Parent = model,
	})
	newPart({
		Name = "DoorJambR",
		Size = Vector3.new(0.6, DOOR_HEIGHT, 0.8),
		CFrame = L(DOOR_WIDTH / 2, DOOR_HEIGHT / 2, frontZ),
		Color = accent,
		Material = Enum.Material.Neon,
		Parent = model,
	})
	newPart({
		Name = "DoorHeader",
		Size = Vector3.new(DOOR_WIDTH + 1, 0.6, 0.8),
		CFrame = L(0, DOOR_HEIGHT, frontZ),
		Color = accent,
		Material = Enum.Material.Neon,
		Parent = model,
	})

	---------------------------------------------------------------
	-- EXTERIOR SIGN above the doorway (skip if sign is empty).
	---------------------------------------------------------------
	if entry.sign ~= "" then
		local signPost = newPart({
			Name = "SignAnchor",
			Size = Vector3.new(1, 1, 1),
			CFrame = L(0, DOOR_HEIGHT + 4, frontZ - 0.6),
			Transparency = 1,
			CanCollide = false,
			Parent = model,
		})
		local bg = Instance.new("BillboardGui")
		bg.Name = "ExteriorSign"
		bg.Size = UDim2.fromScale(20, 5)
		bg.StudsOffsetWorldSpace = Vector3.new(0, 0, 0)
		bg.MaxDistance = 320
		bg.AlwaysOnTop = false
		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.fromScale(1, 1)
		lbl.BackgroundColor3 = Color3.fromRGB(6, 8, 12)
		lbl.BackgroundTransparency = 0.3
		lbl.Font = Enum.Font.Code
		lbl.TextColor3 = accent
		lbl.TextStrokeTransparency = 0.35
		lbl.TextScaled = true
		lbl.Text = entry.sign
		lbl.Parent = bg
		bg.Parent = signPost
	end

	---------------------------------------------------------------
	-- Harsh red rim lighting around the room.
	---------------------------------------------------------------
	local rimSpots = {
		Vector3.new(-halfX + 4, height - 3, -halfZ + 8),
		Vector3.new(halfX - 4, height - 3, -halfZ + 8),
		Vector3.new(-halfX + 4, height - 3, halfZ - 8),
		Vector3.new(halfX - 4, height - 3, halfZ - 8),
		Vector3.new(0, height - 3, 0),
	}
	for i, rp in ipairs(rimSpots) do
		local glow = newPart({
			Name = "RimLight" .. i,
			Size = Vector3.new(3, 0.5, 3),
			CFrame = L(rp.X, rp.Y, rp.Z),
			Color = accent,
			Material = Enum.Material.Neon,
			Transparency = 0.2,
			CanCollide = false,
			Parent = model,
		})
		addLight(glow, accent, 40, 2.4)
	end

	---------------------------------------------------------------
	-- CENTRAL PLANNING TABLE + floating red holographic map above it.
	---------------------------------------------------------------
	local tableTopY = 4
	-- Table legs.
	local legOffsets = {
		Vector3.new(-7, tableTopY / 2, -5),
		Vector3.new(7, tableTopY / 2, -5),
		Vector3.new(-7, tableTopY / 2, 5),
		Vector3.new(7, tableTopY / 2, 5),
	}
	for i, lo in ipairs(legOffsets) do
		newPart({
			Name = "TableLeg" .. i,
			Size = Vector3.new(1, tableTopY, 1),
			CFrame = L(lo.X, lo.Y, lo.Z),
			Color = dark,
			Material = Enum.Material.Metal,
			Parent = model,
		})
	end
	newPart({
		Name = "PlanningTable",
		Size = Vector3.new(18, 0.8, 13),
		CFrame = L(0, tableTopY, 0),
		Color = Color3.fromRGB(20, 22, 30),
		Material = Enum.Material.Metal,
		Parent = model,
	})
	-- Glowing red trim around the table edge.
	newPart({
		Name = "TableTrim",
		Size = Vector3.new(18.6, 0.25, 13.6),
		CFrame = L(0, tableTopY + 0.45, 0),
		Color = accent,
		Material = Enum.Material.Neon,
		Transparency = 0.25,
		Parent = model,
	})

	-- Floating holographic map: a translucent neon slab + a grid of thin lines,
	-- hovering above the table.
	local holoY = tableTopY + 5
	newPart({
		Name = "HoloBase",
		Size = Vector3.new(16, 0.2, 11),
		CFrame = L(0, holoY, 0),
		Color = accent,
		Material = Enum.Material.Neon,
		Transparency = 0.6,
		CanCollide = false,
		Parent = model,
	})
	-- Grid lines along X.
	for gx = -2, 2 do
		newPart({
			Name = "HoloGridX",
			Size = Vector3.new(0.18, 0.18, 11),
			CFrame = L(gx * 3.5, holoY + 0.15, 0),
			Color = accent,
			Material = Enum.Material.Neon,
			Transparency = 0.35,
			CanCollide = false,
			Parent = model,
		})
	end
	-- Grid lines along Z.
	for gz = -2, 2 do
		newPart({
			Name = "HoloGridZ",
			Size = Vector3.new(16, 0.18, 0.18),
			CFrame = L(0, holoY + 0.15, gz * 2.4),
			Color = accent,
			Material = Enum.Material.Neon,
			Transparency = 0.35,
			CanCollide = false,
			Parent = model,
		})
	end
	-- A few raised "objective" markers floating in the holo-map.
	local holoMarkers = {
		Vector3.new(-4.5, 1.4, 2),
		Vector3.new(3, 2.2, -1.5),
		Vector3.new(0.5, 1.0, 3.5),
		Vector3.new(5.5, 1.6, 1),
	}
	for i, hm in ipairs(holoMarkers) do
		local pip = newPart({
			Name = "HoloMarker" .. i,
			Size = Vector3.new(0.6, hm.Y, 0.6),
			CFrame = L(hm.X, holoY + hm.Y / 2 + 0.2, hm.Z),
			Color = accent,
			Material = Enum.Material.Neon,
			Transparency = 0.15,
			CanCollide = false,
			Parent = model,
		})
		addLight(pip, accent, 10, 1.5)
	end
	-- Holo glow light.
	local holoLight = newPart({
		Name = "HoloGlow",
		Size = Vector3.new(1, 1, 1),
		CFrame = L(0, holoY + 1, 0),
		Transparency = 1,
		CanCollide = false,
		Parent = model,
	})
	addLight(holoLight, accent, 45, 3)

	---------------------------------------------------------------
	-- WALL-MOUNTED WEAPON RACKS (fake weapons on the side walls + back wall).
	---------------------------------------------------------------
	local function rackBacker(name, lx, ly, lz, rot, w, h)
		newPart({
			Name = name,
			Size = Vector3.new(w, h, 0.4),
			CFrame = L(lx, ly, lz) * CFrame.Angles(0, rot, 0),
			Color = Color3.fromRGB(18, 18, 26),
			Material = Enum.Material.Metal,
			CanCollide = false,
			Parent = model,
		})
	end

	-- LEFT wall rack: weapons face local +X (panel rotated to lie on the wall).
	rackBacker("RackLeft", -halfX + WALL_THICK + 0.3, 13, -6, math.rad(90), 22, 12)
	buildWeapon(model, accent, L(-halfX + WALL_THICK + 0.6, 16, -10) * CFrame.Angles(0, math.rad(90), 0), false)
	buildWeapon(model, accent, L(-halfX + WALL_THICK + 0.6, 16, -2) * CFrame.Angles(0, math.rad(90), 0), true)
	buildWeapon(model, accent, L(-halfX + WALL_THICK + 0.6, 11, -10) * CFrame.Angles(0, math.rad(90), 0), true)
	buildBlade(model, accent, L(-halfX + WALL_THICK + 0.6, 12.5, -2) * CFrame.Angles(0, math.rad(90), 0))

	-- BACK wall rack: weapons face local -Z.
	rackBacker("RackBack", -10, 13, halfZ - WALL_THICK - 0.3, 0, 20, 12)
	buildWeapon(model, accent, L(-16, 16, halfZ - WALL_THICK - 0.6), false)
	buildWeapon(model, accent, L(-16, 11, halfZ - WALL_THICK - 0.6), true)
	buildBlade(model, accent, L(-5, 13, halfZ - WALL_THICK - 0.6))

	---------------------------------------------------------------
	-- SECRET ROOM: concealed behind a sliding wall-mounted weapon rack on the
	-- RIGHT wall. There is a gap behind the rack leading into a small hidden room
	-- built OUTSIDE the right wall (local +X). The rack hides the opening.
	---------------------------------------------------------------
	-- The right wall already has a real concealed gap (WallRightFront/Back leave a
	-- SECRET_GAP-wide passage at SECRET_Z). The hidden room is built just OUTSIDE
	-- the right wall (local +X); the sliding weapon rack flush over the gap hides
	-- the opening until a player discovers the seam and slips past it.
	local secretZ = SECRET_Z -- align the room + rack with the wall gap
	-- Hidden room shell, just outside the right wall.
	local roomW = 18
	local roomD = 18
	local roomH = 14
	local roomCx = halfX + roomW / 2 - 0.5
	-- Floor.
	newPart({
		Name = "SecretFloor",
		Size = Vector3.new(roomW, 1, roomD),
		CFrame = L(roomCx, -0.5, secretZ),
		Color = dark,
		Material = Enum.Material.SmoothPlastic,
		Parent = model,
	})
	-- Roof.
	newPart({
		Name = "SecretRoof",
		Size = Vector3.new(roomW, 1, roomD),
		CFrame = L(roomCx, roomH + 0.5, secretZ),
		Color = dark,
		Material = Enum.Material.SmoothPlastic,
		Parent = model,
	})
	-- Outer + side walls of the hidden room (the inner side has the concealed gap).
	newPart({
		Name = "SecretWallOuter",
		Size = Vector3.new(WALL_THICK, roomH, roomD),
		CFrame = L(roomCx + roomW / 2, roomH / 2, secretZ),
		Color = dark,
		Material = Enum.Material.SmoothPlastic,
		Parent = model,
	})
	newPart({
		Name = "SecretWallFront",
		Size = Vector3.new(roomW, roomH, WALL_THICK),
		CFrame = L(roomCx, roomH / 2, secretZ - roomD / 2),
		Color = dark,
		Material = Enum.Material.SmoothPlastic,
		Parent = model,
	})
	newPart({
		Name = "SecretWallBack",
		Size = Vector3.new(roomW, roomH, WALL_THICK),
		CFrame = L(roomCx, roomH / 2, secretZ + roomD / 2),
		Color = dark,
		Material = Enum.Material.SmoothPlastic,
		Parent = model,
	})

	-- The concealed passage is the gap in WallRightFront/Back (width SECRET_GAP at
	-- SECRET_Z). The sliding RACK below sits flush over it to hide it.
	local gapW = SECRET_GAP
	-- The sliding RACK that conceals the gap (a weapon rack flush on the right wall,
	-- centered on the hidden doorway). It is non-colliding so a player who discovers
	-- the seam can slip past it on its open edge into the secret room.
	newPart({
		Name = "SlidingRack",
		Size = Vector3.new(0.5, roomH - 2, gapW + 3),
		CFrame = L(halfX - WALL_THICK - 0.1, roomH / 2, secretZ),
		Color = Color3.fromRGB(18, 18, 26),
		Material = Enum.Material.Metal,
		CanCollide = false,
		Parent = model,
	})
	-- Faint seam glow on the rack edges hints it can move.
	newPart({
		Name = "RackSeam",
		Size = Vector3.new(0.55, roomH - 2, 0.2),
		CFrame = L(halfX - WALL_THICK - 0.1, roomH / 2, secretZ + (gapW + 3) / 2),
		Color = accent,
		Material = Enum.Material.Neon,
		Transparency = 0.6,
		CanCollide = false,
		Parent = model,
	})
	-- Weapons mounted ON the sliding rack (face local +... into the main room).
	buildWeapon(model, accent, L(halfX - WALL_THICK - 0.5, roomH / 2 + 2, secretZ - 2) * CFrame.Angles(0, math.rad(-90), 0), false)
	buildWeapon(model, accent, L(halfX - WALL_THICK - 0.5, roomH / 2 - 2, secretZ - 2) * CFrame.Angles(0, math.rad(-90), 0), true)
	buildBlade(model, accent, L(halfX - WALL_THICK - 0.5, roomH / 2, secretZ + 2) * CFrame.Angles(0, math.rad(-90), 0))

	-- Inside the secret room: an ominous neon sign + a small glow.
	local secretSignAnchor = newPart({
		Name = "SecretSignAnchor",
		Size = Vector3.new(1, 1, 1),
		CFrame = L(roomCx, roomH - 4, secretZ + roomD / 2 - 1),
		Transparency = 1,
		CanCollide = false,
		Parent = model,
	})
	local sg = Instance.new("BillboardGui")
	sg.Name = "SecretSign"
	sg.Size = UDim2.fromScale(14, 4)
	sg.MaxDistance = 80
	local slbl = Instance.new("TextLabel")
	slbl.Size = UDim2.fromScale(1, 1)
	slbl.BackgroundTransparency = 1
	slbl.Font = Enum.Font.Code
	slbl.TextColor3 = accent
	slbl.TextStrokeTransparency = 0.3
	slbl.TextScaled = true
	slbl.Text = "you weren't supposed to find this."
	slbl.Parent = sg
	sg.Parent = secretSignAnchor

	local secretGlow = newPart({
		Name = "SecretGlow",
		Size = Vector3.new(2, 0.4, 2),
		CFrame = L(roomCx, 0.3, secretZ),
		Color = accent,
		Material = Enum.Material.Neon,
		Transparency = 0.2,
		CanCollide = false,
		Parent = model,
	})
	addLight(secretGlow, accent, 30, 2.5)

	-- A lone crate in the secret room (solid prop, doesn't seal the entrance).
	newPart({
		Name = "SecretCrate",
		Size = Vector3.new(4, 4, 4),
		CFrame = L(roomCx + 4, 2, secretZ - 4),
		Color = Color3.fromRGB(22, 24, 32),
		Material = Enum.Material.Metal,
		CanCollide = true,
		Parent = model,
	})

	---------------------------------------------------------------
	-- Decorative posed zombies (guards flanking the table, menacing).
	---------------------------------------------------------------
	-- Stand off to the sides so the door->table walk path stays clear.
	buildZombie(model, base, L(-13, 0, 10) * CFrame.Angles(0, math.rad(200), 0))
	buildZombie(model, base, L(13, 0, 10) * CFrame.Angles(0, math.rad(160), 0))

	return model
end

return BuildBreach
