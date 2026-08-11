-- BuildTrading - Session 5A InteriorWorld builder for the TRADING POST ("TRADING").
--
-- SERVER ONLY. Self-contained ModuleScript: M.Build(parent) -> Model. Builds a dark
-- neon shell (floor / four walls with a Core-facing doorway / roof) and a CHAOTIC
-- cyan-lit black-market bazaar inside: 6 little market stalls (counter + 2 posts +
-- slanted awning) scattered at varied angles, piled with colorful neon goods and
-- hung with little sign labels ("DATA 4 SALE", "HOT BITS", "NO REFUNDS"), plus 4
-- posed sickly-green "haggling" zombie figures mid-gesture at the stalls. A winding
-- but walkable path is kept clear from the doorway through the stalls.
--
-- Reads ALL coordinates/colors/sizes from ReplicatedStorage.HackerTycoon.InteriorConfig.
-- Touches no existing system; only CREATES instances under the Model it returns.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local InteriorConfig = require(ReplicatedStorage:WaitForChild("HackerTycoon"):WaitForChild("InteriorConfig"))

local BuildTrading = {}

local KEY = "TRADING"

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

local function addLight(part, color, range, brightness)
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = range or 24
	light.Brightness = brightness or 2
	light.Shadows = false
	light.Parent = part
	return light
end

-- A flat sign TextLabel hung on a small neon backing plate at world CFrame `cf`.
local function makeSign(model, cf, text, color, faceSize)
	local plate = newPart({
		Name = "StallSign",
		Size = Vector3.new(faceSize or 9, 2.6, 0.3),
		CFrame = cf,
		Color = InteriorConfig.DARK,
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
	})
	plate.Parent = model
	local surf = Instance.new("SurfaceGui")
	surf.Face = Enum.NormalId.Back
	surf.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	surf.PixelsPerStud = 50
	surf.AlwaysOnTop = false
	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.Code
	lbl.TextColor3 = color
	lbl.TextStrokeTransparency = 0.3
	lbl.TextScaled = true
	lbl.Text = text
	lbl.Parent = surf
	surf.Parent = plate
	return plate
end

-- A single market stall built in stall-local space then transformed by `stallCF`.
-- Returns nothing; everything is parented to `model`. `accent` is the neon color.
local function buildStall(model, stallCF, accent, signText, signColor)
	local function S(x, y, z)
		return stallCF * CFrame.new(x, y, z)
	end

	-- Counter (solid - you lean on it, walk around it).
	local counter = newPart({
		Name = "StallCounter",
		Size = Vector3.new(9, 4, 3),
		CFrame = S(0, 2, 0),
		Color = InteriorConfig.DARK,
		Material = Enum.Material.SmoothPlastic,
		CanCollide = true,
	})
	counter.Parent = model
	local counterTrim = newPart({
		Name = "StallCounterTrim",
		Size = Vector3.new(9.2, 0.4, 3.2),
		CFrame = S(0, 4.1, 0),
		Color = accent,
		Material = Enum.Material.Neon,
		CanCollide = false,
	})
	counterTrim.Parent = model
	addLight(counterTrim, accent, 18, 1.6)

	-- Two support posts.
	for _, px in ipairs({ -4, 4 }) do
		local post = newPart({
			Name = "StallPost",
			Size = Vector3.new(0.6, 9, 0.6),
			CFrame = S(px, 4.5, -0.2),
			Color = accent,
			Material = Enum.Material.Neon,
			CanCollide = false,
		})
		post.Parent = model
	end

	-- Slanted awning over the counter.
	local awning = newPart({
		Name = "StallAwning",
		Size = Vector3.new(10, 0.4, 5),
		CFrame = S(0, 9.2, -1) * CFrame.Angles(math.rad(22), 0, 0),
		Color = InteriorConfig.DARK,
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
	})
	awning.Parent = model
	local awningEdge = newPart({
		Name = "StallAwningEdge",
		Size = Vector3.new(10.2, 0.5, 0.5),
		CFrame = S(0, 8.1, -3.2) * CFrame.Angles(math.rad(22), 0, 0),
		Color = accent,
		Material = Enum.Material.Neon,
		CanCollide = false,
	})
	awningEdge.Parent = model

	-- Goods piled on the counter: small colorful neon cubes + spheres.
	local goodColors = {
		Color3.fromRGB(0, 255, 150),
		Color3.fromRGB(255, 80, 200),
		Color3.fromRGB(255, 200, 0),
		Color3.fromRGB(120, 120, 255),
		Color3.fromRGB(0, 220, 255),
		Color3.fromRGB(255, 90, 60),
	}
	local goodSpots = {
		{ -3, 4.6, 0, "cube" },
		{ -1.2, 4.7, 0.4, "sphere" },
		{ 0.6, 4.5, -0.3, "cube" },
		{ 2.4, 4.8, 0.2, "sphere" },
		{ 3.4, 5.2, -0.2, "cube" },
		{ -2, 5.3, -0.4, "sphere" },
	}
	for i, g in ipairs(goodSpots) do
		local isSphere = g[4] == "sphere"
		local good = newPart({
			Name = "StallGood",
			Shape = isSphere and Enum.PartType.Ball or Enum.PartType.Block,
			Size = Vector3.new(1, 1, 1) * (isSphere and 1.3 or (0.9 + (i % 3) * 0.25)),
			CFrame = S(g[1], g[2], g[3]),
			Color = goodColors[((i - 1) % #goodColors) + 1],
			Material = Enum.Material.Neon,
			CanCollide = false,
		})
		good.Parent = model
	end

	-- Hanging sign under the awning.
	if signText and signText ~= "" then
		makeSign(model, S(0, 6.6, -2.2), signText, signColor or accent, 8)
	end
end

-- A posed sickly-green geometric "haggling" zombie figure. `lean` rotates the torso
-- forward (leaning in to bargain); `pointArm` extends the right arm out, pointing.
local function buildHaggler(model, footCF, lean)
	local skin = Color3.fromRGB(90, 170, 70)
	local dark = Color3.fromRGB(50, 110, 45)

	local function part(name, size, localCF, color)
		local pt = newPart({
			Name = name,
			Size = size,
			CFrame = footCF * localCF,
			Color = color,
			Material = Enum.Material.SmoothPlastic,
			CanCollide = false,
		})
		pt.Parent = model
		return pt
	end

	-- Legs.
	part("Z_LegL", Vector3.new(0.9, 4, 0.9), CFrame.new(-0.7, 2, 0), dark)
	part("Z_LegR", Vector3.new(0.9, 4, 0.9), CFrame.new(0.7, 2, 0), dark)

	-- Torso leans forward by `lean` radians (haggling posture).
	local torsoCF = CFrame.new(0, 6, 0) * CFrame.Angles(math.rad(lean or 18), 0, 0)
	part("Z_Torso", Vector3.new(2.4, 4, 1.4), torsoCF, skin)

	-- Head.
	part("Z_Head", Vector3.new(1.6, 1.6, 1.6), torsoCF * CFrame.new(0, 3, 0.2), skin)

	-- Left arm tucked at the side.
	part("Z_ArmL", Vector3.new(0.7, 3.6, 0.7), torsoCF * CFrame.new(-1.7, 0.2, 0.2), skin)

	-- Right arm extended OUT and forward, pointing at the goods (mid-gesture).
	local armR = newPart({
		Name = "Z_ArmR",
		Size = Vector3.new(0.7, 3.8, 0.7),
		CFrame = footCF * (CFrame.new(0, 6.6, 0) * CFrame.Angles(math.rad(75), 0, math.rad(-25)) * CFrame.new(1.4, -0.6, 1.2)),
		Color = skin,
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
	})
	armR.Parent = model

	-- Faint sickly glow eyes.
	local eyes = newPart({
		Name = "Z_Eyes",
		Size = Vector3.new(1, 0.35, 0.2),
		CFrame = torsoCF * CFrame.new(0, 3, 1),
		Color = Color3.fromRGB(180, 255, 120),
		Material = Enum.Material.Neon,
		CanCollide = false,
	})
	eyes.Parent = model
end

function BuildTrading.Build(parent)
	local entry = InteriorConfig.GetBuilding(KEY)
	local base = InteriorConfig.BuildingBaseCFrame(KEY)
	if not entry or not base then
		return nil
	end
	local size = entry.size
	local accent = entry.color

	local function L(x, y, z)
		return base * CFrame.new(x, y, z)
	end

	local model = Instance.new("Model")
	model.Name = KEY .. "_Building"

	local halfX = size.X / 2
	local halfZ = size.Z / 2
	local wallH = size.Y
	local wallT = 2
	local doorW = 12
	local doorH = 14

	-- FLOOR slab: top at world y=1 (local y=0). Slab is 1 thick, centered just below.
	local floor = newPart({
		Name = "Floor",
		Size = Vector3.new(size.X, 1, size.Z),
		CFrame = L(0, -0.5, 0),
		Color = InteriorConfig.DARK,
		Material = Enum.Material.SmoothPlastic,
		CanCollide = true,
	})
	floor.Parent = model
	model.PrimaryPart = floor

	-- Floor neon border trim (frames the bazaar).
	local trimSpecs = {
		{ Vector3.new(size.X, 0.3, 1), Vector3.new(0, 0.05, -halfZ + 0.5) },
		{ Vector3.new(size.X, 0.3, 1), Vector3.new(0, 0.05, halfZ - 0.5) },
		{ Vector3.new(1, 0.3, size.Z), Vector3.new(-halfX + 0.5, 0.05, 0) },
		{ Vector3.new(1, 0.3, size.Z), Vector3.new(halfX - 0.5, 0.05, 0) },
	}
	for _, t in ipairs(trimSpecs) do
		local tr = newPart({
			Name = "FloorTrim",
			Size = t[1],
			CFrame = L(t[2].X, t[2].Y, t[2].Z),
			Color = accent,
			Material = Enum.Material.Neon,
			CanCollide = false,
		})
		tr.Parent = model
	end

	-- ROOF.
	local roof = newPart({
		Name = "Roof",
		Size = Vector3.new(size.X, 1, size.Z),
		CFrame = L(0, wallH + 0.5, 0),
		Color = InteriorConfig.DARK,
		Material = Enum.Material.SmoothPlastic,
		CanCollide = true,
	})
	roof.Parent = model

	-- BACK wall (local +Z, deep into building) - solid.
	local backWall = newPart({
		Name = "WallBack",
		Size = Vector3.new(size.X, wallH, wallT),
		CFrame = L(0, wallH / 2, halfZ),
		Color = InteriorConfig.DARK,
		Material = Enum.Material.SmoothPlastic,
		CanCollide = true,
	})
	backWall.Parent = model

	-- SIDE walls (local +/-X) - solid.
	for _, sx in ipairs({ -halfX, halfX }) do
		local sw = newPart({
			Name = "WallSide",
			Size = Vector3.new(wallT, wallH, size.Z),
			CFrame = L(sx, wallH / 2, 0),
			Color = InteriorConfig.DARK,
			Material = Enum.Material.SmoothPlastic,
			CanCollide = true,
		})
		sw.Parent = model
	end

	-- FRONT wall (local -Z, Core-facing) = DOOR wall: two side pillars + a lintel,
	-- leaving a ~12 wide x 14 tall opening centered so a player can walk in.
	local sideRun = (size.X - doorW) / 2
	for _, dir in ipairs({ -1, 1 }) do
		local cx = dir * (doorW / 2 + sideRun / 2)
		local pillar = newPart({
			Name = "WallFrontPillar",
			Size = Vector3.new(sideRun, wallH, wallT),
			CFrame = L(cx, wallH / 2, -halfZ),
			Color = InteriorConfig.DARK,
			Material = Enum.Material.SmoothPlastic,
			CanCollide = true,
		})
		pillar.Parent = model
	end
	local lintelH = wallH - doorH
	if lintelH > 0 then
		local lintel = newPart({
			Name = "WallFrontLintel",
			Size = Vector3.new(doorW, lintelH, wallT),
			CFrame = L(0, doorH + lintelH / 2, -halfZ),
			Color = InteriorConfig.DARK,
			Material = Enum.Material.SmoothPlastic,
			CanCollide = true,
		})
		lintel.Parent = model
	end

	-- Neon doorway frame so the entrance reads clearly.
	local frameSpecs = {
		{ Vector3.new(0.6, doorH, 0.6), Vector3.new(-doorW / 2, doorH / 2, -halfZ) },
		{ Vector3.new(0.6, doorH, 0.6), Vector3.new(doorW / 2, doorH / 2, -halfZ) },
		{ Vector3.new(doorW + 1, 0.6, 0.6), Vector3.new(0, doorH, -halfZ) },
	}
	for _, f in ipairs(frameSpecs) do
		local fr = newPart({
			Name = "DoorFrame",
			Size = f[1],
			CFrame = L(f[2].X, f[2].Y, f[2].Z),
			Color = accent,
			Material = Enum.Material.Neon,
			CanCollide = false,
		})
		fr.Parent = model
	end

	-- Interior glow lights (cyan bazaar wash).
	local lightSpots = {
		Vector3.new(-halfX + 14, wallH - 4, -halfZ + 18),
		Vector3.new(halfX - 14, wallH - 4, -halfZ + 18),
		Vector3.new(-halfX + 14, wallH - 4, halfZ - 16),
		Vector3.new(halfX - 14, wallH - 4, halfZ - 16),
		Vector3.new(0, wallH - 4, 0),
	}
	for _, p in ipairs(lightSpots) do
		local fixture = newPart({
			Name = "Lamp",
			Size = Vector3.new(2, 0.6, 2),
			CFrame = L(p.X, p.Y, p.Z),
			Color = accent,
			Material = Enum.Material.Neon,
			CanCollide = false,
		})
		addLight(fixture, accent, 40, 2.2)
		fixture.Parent = model
	end

	-- EXTERIOR SIGN above the doorway (TRADING has a non-empty sign).
	if entry.sign and entry.sign ~= "" then
		local signBack = newPart({
			Name = "ExteriorSign",
			Size = Vector3.new(22, 5, 0.6),
			CFrame = L(0, doorH + 4, -halfZ - 0.6),
			Color = InteriorConfig.DARK,
			Material = Enum.Material.SmoothPlastic,
			CanCollide = false,
		})
		signBack.Parent = model
		local bg = Instance.new("BillboardGui")
		bg.Name = "SignGui"
		bg.Size = UDim2.fromScale(22, 5)
		bg.StudsOffsetWorldSpace = Vector3.new(0, 0, -0.6)
		bg.MaxDistance = 320
		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.fromScale(1, 1)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.Code
		lbl.TextColor3 = accent
		lbl.TextStrokeTransparency = 0.3
		lbl.TextScaled = true
		lbl.Text = entry.sign
		lbl.Parent = bg
		bg.Parent = signBack
		addLight(signBack, accent, 26, 2)
	end

	---------------------------------------------------------------------------
	-- THE BAZAAR: 6 scattered stalls at varied angles. Positions are chosen to
	-- the LEFT/RIGHT of a central winding aisle so the door->depth path stays
	-- walkable (nothing on the local -Z center line near the doorway).
	---------------------------------------------------------------------------
	local signTexts = { "DATA 4 SALE", "HOT BITS", "NO REFUNDS", "0DAYZ CHEAP", "BITS 2 BITS", "NO REFUNDS" }
	local signColors = {
		Color3.fromRGB(0, 255, 150),
		Color3.fromRGB(255, 200, 0),
		Color3.fromRGB(255, 70, 70),
		Color3.fromRGB(255, 80, 200),
		Color3.fromRGB(0, 220, 255),
		Color3.fromRGB(255, 70, 70),
	}
	-- {localX, localZ, yawDeg} - alternating sides, varied facing, winding aisle.
	local stalls = {
		{ -26, -18, 35 },
		{ 28, -8, -40 },
		{ -30, 8, 70 },
		{ 26, 16, -65 },
		{ -22, 28, 20 },
		{ 24, 30, -25 },
	}
	for i, s in ipairs(stalls) do
		local stallCF = L(s[1], 0, s[2]) * CFrame.Angles(0, math.rad(s[3]), 0)
		buildStall(model, stallCF, accent, signTexts[i], signColors[i])
	end

	---------------------------------------------------------------------------
	-- HAGGLING ZOMBIES: 4 posed figures standing at stalls, leaning in / pointing.
	-- Placed just in front of (toward the aisle from) selected stalls, off the
	-- clear center path so they don't block the doorway.
	---------------------------------------------------------------------------
	local hagglers = {
		{ -19, -16, 110, 24 },
		{ 20, -6, -120, 18 },
		{ -22, 10, 150, 28 },
		{ 18, 18, -150, 20 },
	}
	for _, h in ipairs(hagglers) do
		local footCF = L(h[1], 0, h[2]) * CFrame.Angles(0, math.rad(h[3]), 0)
		buildHaggler(model, footCF, h[4])
	end

	model.Parent = parent
	return model
end

return BuildTrading
