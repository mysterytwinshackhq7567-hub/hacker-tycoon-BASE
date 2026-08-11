-- BuildArena - Session 5A "InteriorWorld" enterable building: THE ARENA LOBBY.
--
-- SERVER ONLY. Self-contained builder. Reads ALL geometry/colors from InteriorConfig
-- (the single source of truth) and assembles the ARENA interior as anchored neon parts.
-- Does NOT touch any existing gameplay system or instance - only creates a Model under
-- the parent it is handed and returns it.
--
-- THEME (KEY "ARENA", size 96 x 34 x 96, white/silver neon + gold, dead end):
--   A massive TROPHY ROOM / HALL OF CHAMPIONS. A fake "champions wall" of neon-framed
--   plaques along the back wall, a row of big trophies on pedestals down the center, and
--   a grand overhead banner. Bright white neon with gold accents; clear walk path in.
--
-- LOCAL SPACE: base CFrame floor is world y=1; local -Z is the Core-facing DOOR wall;
-- local +Z runs deeper into the room; +Y up, +X to the side.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local InteriorConfig = require(ReplicatedStorage:WaitForChild("HackerTycoon"):WaitForChild("InteriorConfig"))

local BuildArena = {}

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

local function glow(part, color, range, brightness)
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = range or 20
	light.Brightness = brightness or 2
	light.Shadows = false
	light.Parent = part
end

function BuildArena.Build(parent)
	local entry = InteriorConfig.GetBuilding("ARENA")
	local base = InteriorConfig.BuildingBaseCFrame("ARENA")
	if not entry or not base then
		return nil
	end

	local size = entry.size
	local accent = entry.color
	local gold = InteriorConfig.GOLD
	local dark = InteriorConfig.DARK
	local silver = Color3.fromRGB(200, 205, 220)

	local halfX = size.X / 2
	local halfZ = size.Z / 2
	local wallH = size.Y

	local function L(x, y, z)
		return base * CFrame.new(x, y, z)
	end

	local model = Instance.new("Model")
	model.Name = "ARENA_Building"
	model.Parent = parent

	----------------------------------------------------------------
	-- SHELL: floor, roof, four walls (front wall has a 12x14 doorway).
	----------------------------------------------------------------
	local floor = newPart({
		Name = "Floor",
		Size = Vector3.new(size.X, 1, size.Z),
		CFrame = L(0, 0, 0),
		Color = dark,
		Material = Enum.Material.SmoothPlastic,
	})
	floor.Parent = model
	model.PrimaryPart = floor

	-- Bright neon floor trim (perimeter) - grand white-silver glow.
	local trimY = 0.6
	local trims = {
		{ Vector3.new(size.X, 0.4, 1.5), L(0, trimY, -halfZ + 0.75) },
		{ Vector3.new(size.X, 0.4, 1.5), L(0, trimY, halfZ - 0.75) },
		{ Vector3.new(1.5, 0.4, size.Z), L(-halfX + 0.75, trimY, 0) },
		{ Vector3.new(1.5, 0.4, size.Z), L(halfX - 0.75, trimY, 0) },
	}
	for _, t in ipairs(trims) do
		newPart({
			Name = "FloorTrim",
			Size = t[1],
			CFrame = t[2],
			Color = accent,
			Material = Enum.Material.Neon,
		}).Parent = model
	end

	local roof = newPart({
		Name = "Roof",
		Size = Vector3.new(size.X, 1, size.Z),
		CFrame = L(0, wallH, 0),
		Color = dark,
		Material = Enum.Material.SmoothPlastic,
	})
	roof.Parent = model

	-- Back wall (+Z, deep), holds the champions wall.
	newPart({
		Name = "BackWall",
		Size = Vector3.new(size.X, wallH, 1),
		CFrame = L(0, wallH / 2, halfZ - 0.5),
		Color = dark,
		Material = Enum.Material.SmoothPlastic,
	}).Parent = model

	-- Side walls (+/-X).
	for _, sx in ipairs({ -1, 1 }) do
		newPart({
			Name = "SideWall",
			Size = Vector3.new(1, wallH, size.Z),
			CFrame = L(sx * (halfX - 0.5), wallH / 2, 0),
			Color = dark,
			Material = Enum.Material.SmoothPlastic,
		}).Parent = model
	end

	-- FRONT WALL (-Z, Core-facing): two pillars + lintel leaving a 12 x 14 doorway.
	local doorW = 12
	local doorTall = 14
	local frontZ = -halfZ + 0.5
	local sidePanelW = (size.X - doorW) / 2
	for _, sx in ipairs({ -1, 1 }) do
		newPart({
			Name = "FrontPillar",
			Size = Vector3.new(sidePanelW, wallH, 1),
			CFrame = L(sx * (doorW / 2 + sidePanelW / 2), wallH / 2, frontZ),
			Color = dark,
			Material = Enum.Material.SmoothPlastic,
		}).Parent = model
	end
	-- Lintel above the doorway.
	newPart({
		Name = "FrontLintel",
		Size = Vector3.new(doorW, wallH - doorTall, 1),
		CFrame = L(0, doorTall + (wallH - doorTall) / 2, frontZ),
		Color = dark,
		Material = Enum.Material.SmoothPlastic,
	}).Parent = model
	-- Doorway neon frame (jambs + header).
	for _, sx in ipairs({ -1, 1 }) do
		newPart({
			Name = "DoorJamb",
			Size = Vector3.new(0.8, doorTall, 1.4),
			CFrame = L(sx * (doorW / 2), doorTall / 2, frontZ),
			Color = accent,
			Material = Enum.Material.Neon,
		}).Parent = model
	end
	newPart({
		Name = "DoorHeader",
		Size = Vector3.new(doorW + 1.6, 0.8, 1.4),
		CFrame = L(0, doorTall, frontZ),
		Color = gold,
		Material = Enum.Material.Neon,
	}).Parent = model

	----------------------------------------------------------------
	-- EXTERIOR SIGN above the doorway (ARENA has a non-empty sign).
	----------------------------------------------------------------
	if entry.sign ~= "" then
		local signPost = newPart({
			Name = "SignPost",
			Size = Vector3.new(doorW + 2, 3, 0.6),
			CFrame = L(0, doorTall + 4, frontZ - 0.6),
			Color = dark,
			Material = Enum.Material.SmoothPlastic,
		})
		signPost.Parent = model
		local signGui = Instance.new("BillboardGui")
		signGui.Name = "ExteriorSign"
		signGui.Size = UDim2.fromScale(20, 4)
		signGui.StudsOffsetWorldSpace = Vector3.new(0, 1, 0)
		signGui.MaxDistance = 320
		signGui.AlwaysOnTop = false
		local signLabel = Instance.new("TextLabel")
		signLabel.Size = UDim2.fromScale(1, 1)
		signLabel.BackgroundTransparency = 1
		signLabel.Font = Enum.Font.Code
		signLabel.TextColor3 = accent
		signLabel.TextStrokeTransparency = 0.35
		signLabel.TextScaled = true
		signLabel.Text = entry.sign
		signLabel.Parent = signGui
		signGui.Parent = signPost
	end

	----------------------------------------------------------------
	-- Interior glow lights (bright, grand hall).
	----------------------------------------------------------------
	local lightSpots = {
		L(0, wallH - 3, 0),
		L(-halfX + 14, wallH - 3, -halfZ + 20),
		L(halfX - 14, wallH - 3, -halfZ + 20),
		L(-halfX + 14, wallH - 3, halfZ - 20),
		L(halfX - 14, wallH - 3, halfZ - 20),
	}
	for _, cf in ipairs(lightSpots) do
		local fixture = newPart({
			Name = "CeilingLight",
			Size = Vector3.new(6, 0.6, 6),
			CFrame = cf,
			Color = silver,
			Material = Enum.Material.Neon,
		})
		glow(fixture, Color3.fromRGB(255, 255, 255), 40, 2.4)
		fixture.Parent = model
	end

	----------------------------------------------------------------
	-- OVERHEAD BANNER: "HALL OF CHAMPIONS" across the hall.
	----------------------------------------------------------------
	local banner = newPart({
		Name = "Banner",
		Size = Vector3.new(size.X - 16, 6, 0.6),
		CFrame = L(0, wallH - 8, -halfZ + 16),
		Color = dark,
		Material = Enum.Material.SmoothPlastic,
	})
	glow(banner, gold, 30, 2)
	banner.Parent = model
	-- Gold neon frame around the banner.
	for _, oy in ipairs({ 3.3, -3.3 }) do
		newPart({
			Name = "BannerTrim",
			Size = Vector3.new(size.X - 14, 0.5, 0.8),
			CFrame = L(0, wallH - 8 + oy, -halfZ + 16),
			Color = gold,
			Material = Enum.Material.Neon,
		}).Parent = model
	end
	local bannerGui = Instance.new("SurfaceGui")
	bannerGui.Name = "BannerGui"
	bannerGui.Face = Enum.NormalId.Front
	bannerGui.CanvasSize = Vector2.new(1200, 200)
	bannerGui.LightInfluence = 0
	local bannerLabel = Instance.new("TextLabel")
	bannerLabel.Size = UDim2.fromScale(1, 1)
	bannerLabel.BackgroundTransparency = 1
	bannerLabel.Font = Enum.Font.GothamBold
	bannerLabel.TextColor3 = gold
	bannerLabel.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
	bannerLabel.TextStrokeTransparency = 0.4
	bannerLabel.TextScaled = true
	bannerLabel.Text = "HALL OF CHAMPIONS"
	bannerLabel.Parent = bannerGui
	bannerGui.Parent = banner

	----------------------------------------------------------------
	-- FAKE CHAMPIONS WALL: rows of neon-framed plaques on the back wall.
	----------------------------------------------------------------
	local champions = {
		"CHAMPION: GHOST_404",
		"S1 WINNER: ZER0",
		"CHAMPION: nullptr",
		"S2 WINNER: 0xDEAD",
		"CHAMPION: SEGF4ULT",
		"S3 WINNER: r00tk1t",
		"CHAMPION: PHANTOM",
		"S4 WINNER: byteME",
		"CHAMPION: kernel_panic",
		"S5 WINNER: GLITCH",
		"CHAMPION: daemon",
		"S6 WINNER: overflow",
	}
	local cols = 4
	local rows = 3
	local plaqueW = 16
	local plaqueH = 7
	local gapX = (size.X - cols * plaqueW) / (cols + 1)
	local startY = 9
	local rowGap = 8
	local wallZ = halfZ - 1.1
	local idx = 0
	for row = 0, rows - 1 do
		for col = 0, cols - 1 do
			idx = idx + 1
			local name = champions[idx] or "CHAMPION: ???"
			local px = -halfX + gapX + plaqueW / 2 + col * (plaqueW + gapX)
			local py = startY + row * (plaqueH + rowGap)
			-- Neon frame.
			local frame = newPart({
				Name = "PlaqueFrame",
				Size = Vector3.new(plaqueW + 1, plaqueH + 1, 0.5),
				CFrame = L(px, py, wallZ),
				Color = (row % 2 == 0) and gold or accent,
				Material = Enum.Material.Neon,
			})
			frame.CanCollide = false
			frame.Parent = model
			-- Dark portrait panel with the champion text.
			local panel = newPart({
				Name = "Plaque",
				Size = Vector3.new(plaqueW, plaqueH, 0.4),
				CFrame = L(px, py, wallZ - 0.4),
				Color = Color3.fromRGB(8, 9, 14),
				Material = Enum.Material.SmoothPlastic,
			})
			panel.CanCollide = false
			panel.Parent = model
			local pg = Instance.new("SurfaceGui")
			pg.Face = Enum.NormalId.Front
			pg.CanvasSize = Vector2.new(400, 180)
			pg.LightInfluence = 0
			local pl = Instance.new("TextLabel")
			pl.Size = UDim2.fromScale(1, 1)
			pl.BackgroundTransparency = 1
			pl.Font = Enum.Font.Code
			pl.TextColor3 = silver
			pl.TextStrokeTransparency = 0.5
			pl.TextScaled = true
			pl.Text = name
			pl.Parent = pg
			pg.Parent = panel
		end
	end

	----------------------------------------------------------------
	-- TROPHIES on pedestals down the center (gold/silver neon cups).
	-- Cylinder cup + sphere finial + a base bowl, on a dark pedestal.
	----------------------------------------------------------------
	local trophyZs = { -halfZ + 30, -halfZ + 50, -halfZ + 70 }
	local trophyTints = { gold, silver, gold }
	for i, tz in ipairs(trophyZs) do
		local tint = trophyTints[i]
		-- Pedestal.
		local ped = newPart({
			Name = "Pedestal",
			Size = Vector3.new(9, 8, 9),
			CFrame = L(0, 4, tz),
			Color = Color3.fromRGB(24, 26, 36),
			Material = Enum.Material.Metal,
		})
		ped.Parent = model
		newPart({
			Name = "PedestalTrim",
			Size = Vector3.new(9.6, 0.5, 9.6),
			CFrame = L(0, 8.1, tz),
			Color = tint,
			Material = Enum.Material.Neon,
		}).Parent = model
		-- Trophy stem.
		newPart({
			Name = "TrophyStem",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(3, 1.6, 1.6),
			CFrame = L(0, 9.6, tz) * CFrame.Angles(0, 0, math.rad(90)),
			Color = tint,
			Material = Enum.Material.Neon,
		}).Parent = model
		-- Trophy cup (cylinder body).
		local cup = newPart({
			Name = "TrophyCup",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(7, 6, 6),
			CFrame = L(0, 14, tz) * CFrame.Angles(0, 0, math.rad(90)),
			Color = tint,
			Material = Enum.Material.Neon,
		})
		glow(cup, tint, 22, 2.2)
		cup.Parent = model
		-- Cup finial sphere.
		newPart({
			Name = "TrophyFinial",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(3, 3, 3),
			CFrame = L(0, 18.5, tz),
			Color = tint,
			Material = Enum.Material.Neon,
		}).Parent = model
		-- Handles (two thin spheres flanking the cup) - decorative.
		for _, hx in ipairs({ -1, 1 }) do
			local handle = newPart({
				Name = "TrophyHandle",
				Shape = Enum.PartType.Ball,
				Size = Vector3.new(2.2, 2.2, 2.2),
				CFrame = L(hx * 4, 14, tz),
				Color = tint,
				Material = Enum.Material.Neon,
			})
			handle.CanCollide = false
			handle.Parent = model
		end
	end

	----------------------------------------------------------------
	-- A pair of posed neon "spectator" figures flanking the entrance path
	-- (sickly-green geometric decor; CanCollide=false; NOT AmbientLife).
	----------------------------------------------------------------
	local zGreen = Color3.fromRGB(120, 220, 90)
	local function buildFigure(figX, faceSign)
		local fz = -halfZ + 18
		local function fpart(name, sz, lx, ly, lz)
			local fp = newPart({
				Name = name,
				Size = sz,
				CFrame = L(figX + lx, ly, fz + lz),
				Color = zGreen,
				Material = Enum.Material.Neon,
			})
			fp.CanCollide = false
			fp.Parent = model
			return fp
		end
		-- Legs.
		fpart("Leg", Vector3.new(1.4, 5, 1.4), -1, 2.5, 0)
		fpart("Leg", Vector3.new(1.4, 5, 1.4), 1, 2.5, 0)
		-- Torso.
		fpart("Torso", Vector3.new(3.2, 5, 1.8), 0, 7.5, 0)
		-- Head.
		fpart("Head", Vector3.new(2, 2, 2), 0, 11, 0)
		-- Arms raised (cheering) - rotate slightly outward via faceSign.
		fpart("Arm", Vector3.new(1.1, 4.5, 1.1), -2.4, 9.5, 0)
		fpart("Arm", Vector3.new(1.1, 4.5, 1.1), 2.4, 9.5, 0)
	end
	buildFigure(-halfX + 12, 1)
	buildFigure(halfX - 12, -1)

	return model
end

return BuildArena
