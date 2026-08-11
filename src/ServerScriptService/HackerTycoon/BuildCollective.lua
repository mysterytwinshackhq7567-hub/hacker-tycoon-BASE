-- BuildCollective - Session 5A interior builder for THE COLLECTIVE HQ ("COLLECTIVE").
--
-- SERVER ONLY. Instance-heavy runtime build, mirrors PlotBuilder/MapBuilder neon style.
-- Exposes ONE function M.Build(parent) -> Model. Reads ALL coordinates/colors/sizes
-- from ReplicatedStorage.HackerTycoon.InteriorConfig (read-only). Touches nothing else.
--
-- Theme: a giant round conspiracy table dominating the center, ringed by oversized
-- chairs (taller than a player), dramatic magenta uplighting, a domed/ringed ceiling
-- accent, and a faint neon sigil etched on the table top. Dead end, magenta neon.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local InteriorConfig = require(ReplicatedStorage:WaitForChild("HackerTycoon"):WaitForChild("InteriorConfig"))

local BuildCollective = {}

local KEY = "COLLECTIVE"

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

function BuildCollective.Build(parent)
	local entry = InteriorConfig.GetBuilding(KEY)
	local base = InteriorConfig.BuildingBaseCFrame(KEY)
	if not entry or not base then
		return nil
	end
	local size = entry.size
	local accent = entry.color
	local dark = InteriorConfig.DARK

	-- base sits at floor level (world y=1); local y=0 is the floor top.
	local function L(x, y, z)
		return base * CFrame.new(x, y, z)
	end

	local model = Instance.new("Model")
	model.Name = KEY .. "_Building"

	local halfX = size.X / 2
	local halfZ = size.Z / 2
	local wallH = size.Y
	local wallT = 2

	----------------------------------------------------------------------
	-- SHELL: floor, four walls (with a doorway opening on the -Z wall), roof.
	----------------------------------------------------------------------
	-- Floor slab: top at local y=0 (world y=1), so center sits 0.5 below.
	local floor = newPart({
		Name = "Floor",
		Size = Vector3.new(size.X, 1, size.Z),
		CFrame = L(0, -0.5, 0),
		Color = dark,
		Material = Enum.Material.Slate,
	})
	floor.Parent = model
	model.PrimaryPart = floor

	-- Neon floor border trim (magenta).
	local trimW = 1.2
	local trimY = 0.15
	local floorTrims = {
		{ Vector3.new(size.X, 0.3, trimW), Vector3.new(0, trimY, halfZ - trimW / 2) },
		{ Vector3.new(size.X, 0.3, trimW), Vector3.new(0, trimY, -(halfZ - trimW / 2)) },
		{ Vector3.new(trimW, 0.3, size.Z), Vector3.new(halfX - trimW / 2, trimY, 0) },
		{ Vector3.new(trimW, 0.3, size.Z), Vector3.new(-(halfX - trimW / 2), trimY, 0) },
	}
	for i, t in ipairs(floorTrims) do
		local trim = newPart({
			Name = "FloorTrim" .. i,
			Size = t[1],
			CFrame = L(t[2].X, t[2].Y, t[2].Z),
			Color = accent,
			Material = Enum.Material.Neon,
		})
		trim.Parent = model
	end

	-- Wall helper: a solid dark slab with a thin neon top-edge cap.
	local function buildWall(name, partSize, lx, ly, lz)
		local wall = newPart({
			Name = name,
			Size = partSize,
			CFrame = L(lx, ly, lz),
			Color = dark,
			Material = Enum.Material.Metal,
		})
		wall.Parent = model
		return wall
	end

	local function buildEdgeTrim(name, partSize, lx, ly, lz)
		local trim = newPart({
			Name = name,
			Size = partSize,
			CFrame = L(lx, ly, lz),
			Color = accent,
			Material = Enum.Material.Neon,
		})
		trim.Parent = model
		return trim
	end

	-- Back wall (+Z, deep into the building) - solid.
	buildWall("WallBack", Vector3.new(size.X, wallH, wallT), 0, wallH / 2, halfZ - wallT / 2)
	buildEdgeTrim("WallBackTrim", Vector3.new(size.X, 0.5, 0.5), 0, wallH - 0.25, halfZ - wallT / 2)

	-- Side walls (+X / -X) - solid.
	buildWall("WallRight", Vector3.new(wallT, wallH, size.Z), halfX - wallT / 2, wallH / 2, 0)
	buildEdgeTrim("WallRightTrim", Vector3.new(0.5, 0.5, size.Z), halfX - wallT / 2, wallH - 0.25, 0)
	buildWall("WallLeft", Vector3.new(wallT, wallH, size.Z), -(halfX - wallT / 2), wallH / 2, 0)
	buildEdgeTrim("WallLeftTrim", Vector3.new(0.5, 0.5, size.Z), -(halfX - wallT / 2), wallH - 0.25, 0)

	-- Front wall (-Z, Core-facing) = TWO side pillars + a lintel, leaving a ~12 wide
	-- x 14 tall doorway centered so a player can walk in.
	local doorW = 12
	local doorH = 14
	local frontZ = -(halfZ - wallT / 2)
	local pillarW = (size.X - doorW) / 2
	local pillarX = (doorW + pillarW) / 2
	buildWall("FrontPillarRight", Vector3.new(pillarW, wallH, wallT), pillarX, wallH / 2, frontZ)
	buildWall("FrontPillarLeft", Vector3.new(pillarW, wallH, wallT), -pillarX, wallH / 2, frontZ)
	local lintelH = wallH - doorH
	buildWall("FrontLintel", Vector3.new(doorW, lintelH, wallT), 0, doorH + lintelH / 2, frontZ)
	-- Neon door frame trim around the opening.
	buildEdgeTrim("DoorFrameTop", Vector3.new(doorW + 2, 0.6, 0.6), 0, doorH, frontZ - wallT / 2 - 0.3)
	buildEdgeTrim("DoorFrameRight", Vector3.new(0.6, doorH, 0.6), doorW / 2 + 0.7, doorH / 2, frontZ - wallT / 2 - 0.3)
	buildEdgeTrim("DoorFrameLeft", Vector3.new(0.6, doorH, 0.6), -(doorW / 2 + 0.7), doorH / 2, frontZ - wallT / 2 - 0.3)

	-- Roof slab.
	local roof = newPart({
		Name = "Roof",
		Size = Vector3.new(size.X, wallT, size.Z),
		CFrame = L(0, wallH + wallT / 2, 0),
		Color = dark,
		Material = Enum.Material.Metal,
	})
	roof.Parent = model

	----------------------------------------------------------------------
	-- DOMED / RINGED CEILING ACCENT (magenta neon rings under the roof).
	----------------------------------------------------------------------
	local ceilY = wallH - 1
	local ringRadii = { 28, 20, 12 }
	for ri, rr in ipairs(ringRadii) do
		local ring = newPart({
			Name = "CeilingRing" .. ri,
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(1.4, rr * 2, rr * 2),
			CFrame = L(0, ceilY - (ri - 1) * 1.5, 0) * CFrame.Angles(0, 0, math.rad(90)),
			Color = accent,
			Material = Enum.Material.Neon,
		})
		ring.Parent = model
	end
	-- Central dome boss + downlight.
	local domeBoss = newPart({
		Name = "DomeBoss",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(8, 8, 8),
		CFrame = L(0, ceilY - 1, 0),
		Color = accent,
		Material = Enum.Material.Neon,
		Transparency = 0.2,
	})
	domeBoss.Parent = model
	local domeLight = Instance.new("PointLight")
	domeLight.Color = accent
	domeLight.Brightness = 4
	domeLight.Range = 60
	domeLight.Shadows = false
	domeLight.Parent = domeBoss

	----------------------------------------------------------------------
	-- GIANT ROUND TABLE (center) - cylinder slab with a magenta neon rim + sigil.
	----------------------------------------------------------------------
	local tableRadius = 22
	local tableTopY = 3.5
	local tableThick = 1.6
	local tableTop = newPart({
		Name = "RoundTable",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(tableThick, tableRadius * 2, tableRadius * 2),
		CFrame = L(0, tableTopY, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = dark,
		Material = Enum.Material.Metal,
		CanCollide = true,
	})
	tableTop.Parent = model

	-- Magenta neon rim around the table edge.
	local tableRim = newPart({
		Name = "TableRim",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(tableThick + 0.4, tableRadius * 2 + 1.2, tableRadius * 2 + 1.2),
		CFrame = L(0, tableTopY, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = accent,
		Material = Enum.Material.Neon,
		Transparency = 0.25,
		CanCollide = false,
	})
	tableRim.Parent = model

	-- Central column / pedestal under the table.
	local tablePed = newPart({
		Name = "TablePedestal",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(tableTopY - tableThick / 2, 6, 6),
		CFrame = L(0, (tableTopY - tableThick / 2) / 2, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = dark,
		Material = Enum.Material.Metal,
	})
	tablePed.Parent = model

	-- Faint neon sigil on the table top: a ring + two crossed bars (CanCollide=false).
	local sigilY = tableTopY + tableThick / 2 + 0.05
	local sigilRing = newPart({
		Name = "SigilRing",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.2, 24, 24),
		CFrame = L(0, sigilY, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = accent,
		Material = Enum.Material.Neon,
		Transparency = 0.45,
		CanCollide = false,
	})
	sigilRing.Parent = model
	local sigilInner = newPart({
		Name = "SigilInner",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.2, 11, 11),
		CFrame = L(0, sigilY, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = accent,
		Material = Enum.Material.Neon,
		Transparency = 0.55,
		CanCollide = false,
	})
	sigilInner.Parent = model
	for bi = 1, 2 do
		local bar = newPart({
			Name = "SigilBar" .. bi,
			Size = Vector3.new(0.6, 0.1, 14),
			CFrame = L(0, sigilY, 0) * CFrame.Angles(0, math.rad((bi - 1) * 90), 0),
			Color = accent,
			Material = Enum.Material.Neon,
			Transparency = 0.4,
			CanCollide = false,
		})
		bar.Parent = model
	end

	----------------------------------------------------------------------
	-- OVERSIZED CHAIRS (9, taller than a player, evenly ringed around the table).
	----------------------------------------------------------------------
	local chairCount = 9
	local chairRing = tableRadius + 7
	local seatY = 4
	local backH = 12 -- backrest top ~16 studs, much taller than a player
	for ci = 1, chairCount do
		local ang = (ci - 1) * (2 * math.pi / chairCount)
		local cx = math.sin(ang) * chairRing
		local cz = math.cos(ang) * chairRing
		local yaw = math.atan2(cx, cz) + math.pi -- face inward toward the table center
		local rot = CFrame.Angles(0, yaw, 0)

		-- Seat slab.
		local seat = newPart({
			Name = "Chair" .. ci .. "_Seat",
			Size = Vector3.new(7, 1.4, 7),
			CFrame = L(cx, seatY, cz) * rot,
			Color = dark,
			Material = Enum.Material.Metal,
			CanCollide = true,
		})
		seat.Parent = model

		-- Tall backrest, sitting on the far (outer) edge of the seat.
		local back = newPart({
			Name = "Chair" .. ci .. "_Back",
			Size = Vector3.new(7, backH, 1.4),
			CFrame = L(cx, seatY + backH / 2, cz) * rot * CFrame.new(0, 0, -3.2),
			Color = dark,
			Material = Enum.Material.Metal,
			CanCollide = true,
		})
		back.Parent = model

		-- Magenta neon strip down the backrest.
		local backTrim = newPart({
			Name = "Chair" .. ci .. "_Trim",
			Size = Vector3.new(1.2, backH - 1, 0.4),
			CFrame = L(cx, seatY + backH / 2, cz) * rot * CFrame.new(0, 0, -3.95),
			Color = accent,
			Material = Enum.Material.Neon,
			CanCollide = false,
		})
		backTrim.Parent = model

		-- Pedestal base under the seat.
		local cbase = newPart({
			Name = "Chair" .. ci .. "_Base",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(seatY - 0.7, 4, 4),
			CFrame = L(cx, (seatY - 0.7) / 2, cz) * rot * CFrame.Angles(0, 0, math.rad(90)),
			Color = dark,
			Material = Enum.Material.Metal,
			CanCollide = true,
		})
		cbase.Parent = model
	end

	----------------------------------------------------------------------
	-- DRAMATIC MAGENTA UPLIGHTING (floor cones around the room + neon strips).
	----------------------------------------------------------------------
	local upCount = 8
	local upRing = math.min(halfX, halfZ) - 8
	for ui = 1, upCount do
		local ang = (ui - 1) * (2 * math.pi / upCount)
		local ux = math.sin(ang) * upRing
		local uz = math.cos(ang) * upRing
		local cone = newPart({
			Name = "Uplight" .. ui,
			Size = Vector3.new(2.5, 1.6, 2.5),
			CFrame = L(ux, 0.8, uz),
			Color = accent,
			Material = Enum.Material.Neon,
			CanCollide = false,
		})
		cone.Parent = model
		local upl = Instance.new("PointLight")
		upl.Color = accent
		upl.Brightness = 3
		upl.Range = 34
		upl.Shadows = false
		upl.Parent = cone
		-- A beam of light shooting up the wall (visual only).
		local beam = newPart({
			Name = "Uplight" .. ui .. "_Beam",
			Size = Vector3.new(1.4, wallH - 2, 1.4),
			CFrame = L(ux, (wallH - 2) / 2 + 1, uz),
			Color = accent,
			Material = Enum.Material.Neon,
			Transparency = 0.7,
			CanCollide = false,
		})
		beam.Parent = model
	end

	-- A couple of interior glow lights over the table so the room reads well.
	local tableLight = Instance.new("PointLight")
	tableLight.Color = accent
	tableLight.Brightness = 3.5
	tableLight.Range = 50
	tableLight.Shadows = false
	tableLight.Parent = tableRim

	----------------------------------------------------------------------
	-- EXTERIOR SIGN (BillboardGui above the doorway). entry.sign is non-empty here.
	----------------------------------------------------------------------
	if entry.sign ~= "" then
		local signAnchor = newPart({
			Name = "SignAnchor",
			Size = Vector3.new(1, 1, 1),
			CFrame = L(0, doorH + 4, frontZ - wallT / 2 - 1),
			Transparency = 1,
			CanCollide = false,
		})
		signAnchor.Parent = model

		local billboard = Instance.new("BillboardGui")
		billboard.Name = "SignGui"
		billboard.Size = UDim2.fromScale(28, 6)
		billboard.StudsOffset = Vector3.new(0, 0, 0)
		billboard.AlwaysOnTop = false
		billboard.MaxDistance = 800
		billboard.Adornee = signAnchor
		billboard.Parent = signAnchor

		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.Font = Enum.Font.Code
		label.Text = entry.sign
		label.TextColor3 = accent
		label.TextScaled = true
		label.TextStrokeTransparency = 0.4
		label.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
		label.Parent = billboard
	end

	model.Parent = parent
	return model
end

return BuildCollective
