-- BuildExchange - the EXCHANGE interior (Session 5A "InteriorWorld").
--
-- SERVER ONLY. Builds a giant Wall-Street trading floor entirely at runtime:
-- a ground floor + an upper mezzanine joined by a ramp up and big neon SLIDES
-- back down, oversized desk/chairs, a walkable giant-keyboard section, fake
-- stonk monitors + a wrap-around ticker band, panicking suited zombie NPCs, a
-- bouncy BOUNCE pad section, and one secret room hidden behind a filing cabinet.
--
-- Reads ALL coordinates/colors/sizes from ReplicatedStorage.HackerTycoon.
-- InteriorConfig (the single source of truth). Touches no existing system: it
-- only CREATES anchored parts inside a fresh Model parented to `parent`.
-- Nonstrict: heavy dynamic instance construction (matches PlotBuilder style).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local InteriorConfig = require(ReplicatedStorage:WaitForChild("HackerTycoon"):WaitForChild("InteriorConfig"))

local BuildExchange = {}

local KEY = "EXCHANGE"

-- Local part helper (own copy, not a shared util, per the build contract).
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

function BuildExchange.Build(parent)
	local entry = InteriorConfig.GetBuilding(KEY)
	local base = InteriorConfig.BuildingBaseCFrame(KEY)
	if not entry or not base then
		return nil
	end
	local size = entry.size
	local accent = entry.color
	local dark = InteriorConfig.DARK

	-- Local -> world helper. Floor sits at local y=0 (world y=1).
	local function L(x, y, z)
		return base * CFrame.new(x, y, z)
	end

	local model = Instance.new("Model")
	model.Name = KEY .. "_Building"
	model.Parent = parent

	local halfX = size.X / 2 -- 55
	local halfZ = size.Z / 2 -- 55
	local height = size.Y    -- 58
	local wallThick = 2

	-- Small light helper.
	local function addLight(part, color, range, brightness)
		local pl = Instance.new("PointLight")
		pl.Color = color
		pl.Range = range or 28
		pl.Brightness = brightness or 2
		pl.Shadows = false
		pl.Parent = part
	end

	------------------------------------------------------------------
	-- SHELL: floor, four dark walls (doorway gap on -Z), roof.
	------------------------------------------------------------------
	local floor = newPart({
		Name = "Floor",
		Size = Vector3.new(size.X, 1, size.Z),
		CFrame = L(0, -0.5, 0),
		Color = dark,
		Material = Enum.Material.Metal,
		Parent = model,
	})
	model.PrimaryPart = floor

	local roof = newPart({
		Name = "Roof",
		Size = Vector3.new(size.X, 1, size.Z),
		CFrame = L(0, height + 0.5, 0),
		Color = dark,
		Material = Enum.Material.Metal,
		Parent = model,
	})

	-- Back wall (+Z, deep) and the two side walls are solid slabs.
	newPart({
		Name = "WallBack",
		Size = Vector3.new(size.X, height, wallThick),
		CFrame = L(0, height / 2, halfZ),
		Color = dark,
		Material = Enum.Material.Metal,
		Parent = model,
	})
	-- Right wall carries the concealed floor-level doorway into the secret room. It
	-- is built as front + back segments + a lintel so the opening is actually open
	-- (a single solid slab here would seal the secret room). secGap* MUST match the
	-- secret-room gap constants below (gapZ = cabZ + 6 = 36, gapW = 6, gapH = 12).
	local secGapZ, secGapW, secGapH = 36, 6, 12
	newPart({
		Name = "WallRight",
		Size = Vector3.new(wallThick, height, (secGapZ - secGapW / 2) + halfZ),
		CFrame = L(halfX, height / 2, (-halfZ + (secGapZ - secGapW / 2)) / 2),
		Color = dark,
		Material = Enum.Material.Metal,
		Parent = model,
	})
	newPart({
		Name = "WallRightBack",
		Size = Vector3.new(wallThick, height, halfZ - (secGapZ + secGapW / 2)),
		CFrame = L(halfX, height / 2, ((secGapZ + secGapW / 2) + halfZ) / 2),
		Color = dark,
		Material = Enum.Material.Metal,
		Parent = model,
	})
	newPart({
		Name = "WallRightLintel",
		Size = Vector3.new(wallThick, height - secGapH, secGapW),
		CFrame = L(halfX, secGapH + (height - secGapH) / 2, secGapZ),
		Color = dark,
		Material = Enum.Material.Metal,
		Parent = model,
	})
	newPart({
		Name = "WallLeft",
		Size = Vector3.new(wallThick, height, size.Z),
		CFrame = L(-halfX, height / 2, 0),
		Color = dark,
		Material = Enum.Material.Metal,
		Parent = model,
	})

	-- Front wall (-Z, Core-facing) = two pillars + a lintel, leaving a ~12x14 door.
	local doorW = 12
	local doorH = 14
	local sidePillarW = (size.X - doorW) / 2
	newPart({
		Name = "DoorPillarLeft",
		Size = Vector3.new(sidePillarW, height, wallThick),
		CFrame = L(-(doorW / 2 + sidePillarW / 2), height / 2, -halfZ),
		Color = dark,
		Material = Enum.Material.Metal,
		Parent = model,
	})
	newPart({
		Name = "DoorPillarRight",
		Size = Vector3.new(sidePillarW, height, wallThick),
		CFrame = L(doorW / 2 + sidePillarW / 2, height / 2, -halfZ),
		Color = dark,
		Material = Enum.Material.Metal,
		Parent = model,
	})
	newPart({
		Name = "DoorLintel",
		Size = Vector3.new(doorW, height - doorH, wallThick),
		CFrame = L(0, doorH + (height - doorH) / 2, -halfZ),
		Color = dark,
		Material = Enum.Material.Metal,
		Parent = model,
	})

	-- Neon edge trim around the doorway + floor perimeter (amber glow).
	local trimGlow = newPart({
		Name = "DoorTrim",
		Size = Vector3.new(doorW + 4, 1, wallThick + 0.5),
		CFrame = L(0, doorH + 0.5, -halfZ),
		Color = accent,
		Material = Enum.Material.Neon,
		Parent = model,
	})
	addLight(trimGlow, accent, 30, 4)

	local function floorTrim(lx, lz, sx, sz)
		newPart({
			Name = "FloorTrim",
			Size = Vector3.new(sx, 0.4, sz),
			CFrame = L(lx, 0.2, lz),
			Color = accent,
			Material = Enum.Material.Neon,
			Parent = model,
		})
	end
	floorTrim(0, halfZ - 0.5, size.X, 1)
	floorTrim(0, -halfZ + 0.5, size.X, 1)
	floorTrim(halfX - 0.5, 0, 1, size.Z)
	floorTrim(-halfX + 0.5, 0, 1, size.Z)

	-- Interior ambience lights along the ceiling.
	for _, lx in ipairs({ -30, 0, 30 }) do
		for _, lz in ipairs({ -30, 0, 30 }) do
			local lamp = newPart({
				Name = "CeilLamp",
				Size = Vector3.new(6, 0.5, 6),
				CFrame = L(lx, height - 0.5, lz),
				Color = accent,
				Material = Enum.Material.Neon,
				Transparency = 0.2,
				Parent = model,
			})
			addLight(lamp, accent, 34, 2.5)
		end
	end

	------------------------------------------------------------------
	-- EXTERIOR SIGN above the doorway (entry.sign in accent color).
	------------------------------------------------------------------
	if entry.sign ~= "" then
		local signPost = newPart({
			Name = "SignAnchor",
			Size = Vector3.new(1, 1, 1),
			CFrame = L(0, doorH + 6, -halfZ - 1),
			Transparency = 1,
			CanCollide = false,
			Parent = model,
		})
		local bb = Instance.new("BillboardGui")
		bb.Name = "ExteriorSign"
		bb.Size = UDim2.fromScale(28, 7)
		bb.StudsOffset = Vector3.new(0, 0, 0)
		bb.AlwaysOnTop = false
		bb.MaxDistance = 600
		bb.Parent = signPost
		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.fromScale(1, 1)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.GothamBlack
		lbl.Text = entry.sign
		lbl.TextScaled = true
		lbl.TextColor3 = accent
		lbl.TextStrokeColor3 = Color3.new(0, 0, 0)
		lbl.TextStrokeTransparency = 0.3
		lbl.Parent = bb
	end

	------------------------------------------------------------------
	-- MEZZANINE: partial second-floor slab at local y=26 over the back half.
	------------------------------------------------------------------
	local mezzY = 26
	local mezzDepth = 46            -- covers from +Z back wall toward centre
	local mezzCenterZ = halfZ - mezzDepth / 2 - wallThick / 2
	local mezzWidth = size.X - 4
	local mezz = newPart({
		Name = "Mezzanine",
		Size = Vector3.new(mezzWidth, 1.5, mezzDepth),
		CFrame = L(0, mezzY, mezzCenterZ),
		Color = dark,
		Material = Enum.Material.Metal,
		Parent = model,
	})
	-- Neon front lip on the mezzanine.
	newPart({
		Name = "MezzLip",
		Size = Vector3.new(mezzWidth, 1, 0.6),
		CFrame = L(0, mezzY + 0.8, mezzCenterZ - mezzDepth / 2),
		Color = accent,
		Material = Enum.Material.Neon,
		Parent = model,
	})
	-- Guard rail posts along the mezzanine front edge - but leave a CLEAR gap
	-- directly in front of each slide entry (x = 14 and x = 30) so a player can walk
	-- straight onto the slides without a post blocking the way.
	for gx = -mezzWidth / 2 + 4, mezzWidth / 2 - 4, 12 do
		if math.abs(gx - 14) > 6 and math.abs(gx - 30) > 6 then
			newPart({
				Name = "MezzRail",
				Size = Vector3.new(0.6, 5, 0.6),
				CFrame = L(gx, mezzY + 3, mezzCenterZ - mezzDepth / 2),
				Color = accent,
				Material = Enum.Material.Neon,
				Parent = model,
			})
		end
	end

	------------------------------------------------------------------
	-- STAIRS up to the mezzanine (along the left wall). REAL colliding steps -
	-- each a solid CanCollide box resting on the floor (no open risers, no
	-- decorative ramp) so players walk up naturally with no fall-through.
	------------------------------------------------------------------
	local stairX = -halfX + 9
	local stepCount = 13
	local stepRise = mezzY / stepCount    -- ~2 studs per step (easily walkable)
	local stepRun = 3.5                    -- tread depth
	local stepWidth = 10
	-- Top the staircase out exactly AT the mezzanine's FRONT edge so it never runs
	-- under the slab (which previously crushed the headroom and blocked the climb).
	-- Steps ascend backward (-Z) from the front edge down to the floor.
	local stairTopZ = mezzCenterZ - mezzDepth / 2
	for i = 1, stepCount do
		local top = i * stepRise
		local cz = stairTopZ - (stepCount - i + 0.5) * stepRun
		newPart({
			Name = "Stair" .. i,
			Size = Vector3.new(stepWidth, top, stepRun),
			CFrame = L(stairX, top / 2, cz),
			Color = dark,
			Material = Enum.Material.Metal,
			CanCollide = true,
			Parent = model,
		})
		-- Glowing neon nosing on the front lip of each tread (decorative only).
		newPart({
			Name = "StairTrim",
			Size = Vector3.new(stepWidth, 0.25, 0.4),
			CFrame = L(stairX, top + 0.1, cz - stepRun / 2),
			Color = accent,
			Material = Enum.Material.Neon,
			CanCollide = false,
			Parent = model,
		})
	end

	------------------------------------------------------------------
	-- SLIDES: two long smooth tilted neon parts from mezzanine to ground.
	------------------------------------------------------------------
	local function buildSlide(name, slideX)
		local slideLen = 50
		local topZ = mezzCenterZ - mezzDepth / 2 + 2 -- launch off the mezzanine front
		local botZ = topZ - slideLen
		local tilt = -math.atan2(mezzY, slideLen)
		-- Slide bed: a wide angled slab forming the actual ramp/slide surface.
		local slide = newPart({
			Name = name,
			Size = Vector3.new(9, 1.2, slideLen),
			CFrame = L(slideX, mezzY / 2 + 0.5, (topZ + botZ) / 2) * CFrame.Angles(tilt, 0, 0),
			Color = accent,
			Material = Enum.Material.Neon,
			Parent = model,
		})
		-- Bright neon side rails on BOTH sides (keep riders on + visible in the dark).
		for _, rx in ipairs({ -4.2, 4.2 }) do
			local rail = newPart({
				Name = "SlideRail",
				Size = Vector3.new(0.8, 4, slideLen),
				CFrame = L(slideX + rx, mezzY / 2 + 2, (topZ + botZ) / 2) * CFrame.Angles(tilt, 0, 0),
				Color = accent,
				Material = Enum.Material.Neon,
				Parent = model,
			})
			addLight(rail, accent, 16, 2)
		end
		addLight(slide, accent, 24, 2)

		-- Make the slide FUNCTIONAL: touching it smoothly carries the rider down to
		-- the bottom via TweenService. Server-authoritative - the HumanoidRootPart is
		-- briefly anchored so the tween fully owns the motion, then released onto the
		-- floor. A per-character guard stops the ride re-triggering while in progress.
		local landing = L(slideX, 3, botZ - 2)
		local riding = {}
		slide.Touched:Connect(function(hit)
			local character = hit and hit.Parent
			if not character then
				return
			end
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			local hrp = character:FindFirstChild("HumanoidRootPart")
			if not humanoid or not hrp or humanoid.Health <= 0 then
				return
			end
			if riding[character] then
				return
			end
			riding[character] = true
			hrp.Anchored = true
			local tween = TweenService:Create(
				hrp,
				TweenInfo.new(1.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ CFrame = landing }
			)
			tween:Play()
			tween.Completed:Connect(function()
				if hrp and hrp.Parent then
					hrp.Anchored = false
				end
				task.delay(0.35, function()
					riding[character] = nil
				end)
			end)
		end)
	end
	buildSlide("Slide_A", 14)
	buildSlide("Slide_B", 30)

	------------------------------------------------------------------
	-- OVERSIZED FURNITURE: a giant desk + giant chairs (bigger than a player).
	------------------------------------------------------------------
	local deskCenterZ = 18
	newPart({
		Name = "GiantDeskTop",
		Size = Vector3.new(40, 2, 12),
		CFrame = L(0, 9, deskCenterZ),
		Color = Color3.fromRGB(40, 30, 12),
		Material = Enum.Material.WoodPlanks,
		Parent = model,
	})
	for _, lx in ipairs({ -19, 19 }) do
		newPart({
			Name = "DeskLeg",
			Size = Vector3.new(2, 9, 2),
			CFrame = L(lx, 4.5, deskCenterZ),
			Color = dark,
			Material = Enum.Material.Metal,
			Parent = model,
		})
	end
	-- Neon edge strip on the desk.
	newPart({
		Name = "DeskEdge",
		Size = Vector3.new(40, 0.5, 0.6),
		CFrame = L(0, 10.1, deskCenterZ - 6),
		Color = accent,
		Material = Enum.Material.Neon,
		Parent = model,
	})
	-- Two giant chairs behind the desk.
	local function giantChair(cx)
		newPart({
			Name = "ChairSeat",
			Size = Vector3.new(8, 1.5, 8),
			CFrame = L(cx, 7, deskCenterZ + 10),
			Color = dark,
			Material = Enum.Material.SmoothPlastic,
			Parent = model,
		})
		newPart({
			Name = "ChairBack",
			Size = Vector3.new(8, 12, 1.5),
			CFrame = L(cx, 13, deskCenterZ + 13.5),
			Color = dark,
			Material = Enum.Material.SmoothPlastic,
			Parent = model,
		})
		newPart({
			Name = "ChairTrim",
			Size = Vector3.new(8, 0.4, 0.4),
			CFrame = L(cx, 19, deskCenterZ + 13.5),
			Color = accent,
			Material = Enum.Material.Neon,
			Parent = model,
		})
	end
	giantChair(-12)
	giantChair(12)

	------------------------------------------------------------------
	-- WALKABLE KEYBOARD: big flat key tiles on the ground (a few labeled).
	------------------------------------------------------------------
	local keyLabels = {
		{ "Q", "W", "E", "R", "T", "Y" },
		{ "A", "S", "D", "F", "G", "H" },
		{ "BUY", "SELL", "HODL", "FOMO", "REKT", "GG" },
	}
	local keySize = 6
	local keyGap = 0.6
	local kbOriginX = -((6 - 1) * (keySize + keyGap)) / 2
	local kbOriginZ = -20
	for row = 1, #keyLabels do
		for col = 1, #keyLabels[row] do
			local kx = kbOriginX + (col - 1) * (keySize + keyGap)
			local kz = kbOriginZ - (row - 1) * (keySize + keyGap)
			newPart({
				Name = "KeyTile",
				Size = Vector3.new(keySize, 0.6, keySize),
				CFrame = L(kx, 0.3, kz),
				Color = Color3.fromRGB(22, 24, 32),
				Material = Enum.Material.SmoothPlastic,
				CanCollide = true,
				Parent = model,
			})
			-- Neon edge top.
			newPart({
				Name = "KeyEdge",
				Size = Vector3.new(keySize - 0.6, 0.2, keySize - 0.6),
				CFrame = L(kx, 0.7, kz),
				Color = accent,
				Material = Enum.Material.Neon,
				Transparency = 0.5,
				Parent = model,
			})
			-- Label only the bottom (command) row to keep it readable.
			if row == 3 then
				local cap = newPart({
					Name = "KeyCapAnchor",
					Size = Vector3.new(0.2, 0.2, 0.2),
					CFrame = L(kx, 0.8, kz),
					Transparency = 1,
					CanCollide = false,
					Parent = model,
				})
				local sg = Instance.new("SurfaceGui")
				sg.Name = "KeyLabel"
				sg.Face = Enum.NormalId.Top
				sg.CanvasSize = Vector2.new(200, 200)
				sg.Parent = cap
				local kl = Instance.new("TextLabel")
				kl.Size = UDim2.fromScale(1, 1)
				kl.BackgroundTransparency = 1
				kl.Font = Enum.Font.GothamBold
				kl.Text = keyLabels[row][col]
				kl.TextScaled = true
				kl.TextColor3 = accent
				kl.Parent = sg
			end
		end
	end

	------------------------------------------------------------------
	-- FAKE STONK MONITORS: dark wall panels w/ neon number + candlestick bars.
	------------------------------------------------------------------
	local function stonkMonitor(name, wallSide)
		-- wallSide: -1 = left wall, 1 = right wall.
		local px = wallSide * (halfX - wallThick - 0.6)
		local panelZ = -2
		local panel = newPart({
			Name = name,
			Size = Vector3.new(1, 16, 24),
			CFrame = L(px, 22, panelZ),
			Color = Color3.fromRGB(6, 7, 12),
			Material = Enum.Material.SmoothPlastic,
			CanCollide = false,
			Parent = model,
		})
		-- Candlestick bars (thin neon parts, green up / red down).
		local greens = { 6, 9, 5, 11, 8, 12 }
		for i, h in ipairs(greens) do
			local up = (i % 2 == 0)
			newPart({
				Name = "Candle",
				Size = Vector3.new(0.3, h, 1.4),
				CFrame = L(px - wallSide * 0.6, 18 + h / 2, panelZ - 8 + (i - 1) * 3),
				Color = up and Color3.fromRGB(0, 255, 120) or Color3.fromRGB(255, 50, 70),
				Material = Enum.Material.Neon,
				CanCollide = false,
				Parent = model,
			})
		end
		-- The big number label on the panel face.
		local sg = Instance.new("SurfaceGui")
		sg.Name = "StonkText"
		sg.Face = (wallSide < 0) and Enum.NormalId.Right or Enum.NormalId.Left
		sg.CanvasSize = Vector2.new(480, 320)
		sg.Parent = panel
		local num = Instance.new("TextLabel")
		num.Size = UDim2.new(1, 0, 0.5, 0)
		num.Position = UDim2.new(0, 0, 0, 0)
		num.BackgroundTransparency = 1
		num.Font = Enum.Font.GothamBlack
		num.Text = "BITS UP 69420%"
		num.TextScaled = true
		num.TextColor3 = Color3.fromRGB(0, 255, 120)
		num.Parent = sg
		local sub = Instance.new("TextLabel")
		sub.Size = UDim2.new(1, 0, 0.5, 0)
		sub.Position = UDim2.new(0, 0, 0.5, 0)
		sub.BackgroundTransparency = 1
		sub.Font = Enum.Font.GothamBold
		sub.Text = "TO THE MOON"
		sub.TextScaled = true
		sub.TextColor3 = accent
		sub.Parent = sg
		addLight(panel, Color3.fromRGB(0, 255, 120), 20, 2)
	end
	stonkMonitor("StonkMonitor_L", -1)
	stonkMonitor("StonkMonitor_R", 1)

	------------------------------------------------------------------
	-- TICKER TAPE: neon band high on the front-facing inner walls w/ scroll text.
	------------------------------------------------------------------
	local function tickerBand(name, wallSide)
		local px = wallSide * (halfX - wallThick - 0.5)
		local band = newPart({
			Name = name,
			Size = Vector3.new(0.5, 3, size.Z - 8),
			CFrame = L(px, height - 6, 0),
			Color = Color3.fromRGB(4, 5, 9),
			Material = Enum.Material.Neon,
			CanCollide = false,
			Parent = model,
		})
		local sg = Instance.new("SurfaceGui")
		sg.Name = "Ticker"
		sg.Face = (wallSide < 0) and Enum.NormalId.Right or Enum.NormalId.Left
		sg.CanvasSize = Vector2.new(1600, 100)
		sg.Parent = band
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(1, 1)
		t.BackgroundTransparency = 1
		t.Font = Enum.Font.Code
		t.Text = "BITS +69420%   CORE STABLE   HODL HODL HODL   REKT -100%   BITS +69420%   CORE STABLE   BUY THE DIP   "
		t.TextScaled = false
		t.TextSize = 60
		t.TextXAlignment = Enum.TextXAlignment.Left
		t.TextColor3 = accent
		t.Parent = sg
		addLight(band, accent, 22, 2)
	end
	tickerBand("Ticker_L", -1)
	tickerBand("Ticker_R", 1)

	------------------------------------------------------------------
	-- SUITED ZOMBIE NPCs PANICKING (3-4 posed neon-green-headed figures).
	------------------------------------------------------------------
	local suitColor = Color3.fromRGB(24, 26, 40)
	local zombieGreen = Color3.fromRGB(120, 220, 90)
	-- pose: "up" = arms thrown up, "head" = hands on head.
	local function panicZombie(name, lx, lz, faceAngle, pose)
		local function z(nm, sz, lcf, col, mat)
			newPart({
				Name = nm,
				Size = sz,
				CFrame = lcf,
				Color = col,
				Material = mat or Enum.Material.SmoothPlastic,
				CanCollide = false,
				Parent = model,
			})
		end
		local root = base * CFrame.new(lx, 0, lz) * CFrame.Angles(0, faceAngle, 0)
		local function P(x, y, zz)
			return root * CFrame.new(x, y, zz)
		end
		-- torso
		z(name .. "_Torso", Vector3.new(2.4, 3.2, 1.4), P(0, 4.2, 0), suitColor)
		-- head (sickly green, neon)
		z(name .. "_Head", Vector3.new(1.6, 1.6, 1.6), P(0, 6.6, 0), zombieGreen, Enum.Material.Neon)
		-- legs
		z(name .. "_LegL", Vector3.new(0.9, 3, 0.9), P(-0.7, 1.5, 0), suitColor)
		z(name .. "_LegR", Vector3.new(0.9, 3, 0.9), P(0.7, 1.5, 0), suitColor)
		-- arms by pose
		if pose == "up" then
			z(name .. "_ArmL", Vector3.new(0.8, 3, 0.8), P(-1.7, 6.4, 0) * CFrame.Angles(0, 0, math.rad(20)), suitColor)
			z(name .. "_ArmR", Vector3.new(0.8, 3, 0.8), P(1.7, 6.4, 0) * CFrame.Angles(0, 0, math.rad(-20)), suitColor)
		else -- hands on head
			z(name .. "_ArmL", Vector3.new(0.8, 3, 0.8), P(-1.3, 5.6, 0.2) * CFrame.Angles(math.rad(-30), 0, math.rad(40)), suitColor)
			z(name .. "_ArmR", Vector3.new(0.8, 3, 0.8), P(1.3, 5.6, 0.2) * CFrame.Angles(math.rad(-30), 0, math.rad(-40)), suitColor)
		end
	end
	panicZombie("Panic1", -22, -2, 0, "up")
	panicZombie("Panic2", -8, 6, math.rad(40), "head")
	panicZombie("Panic3", 24, 0, math.rad(-90), "up")
	panicZombie("Panic4", 12, -12, math.rad(150), "head")

	------------------------------------------------------------------
	-- BOUNCY SECTION: marked neon BOUNCE pads with high elasticity.
	------------------------------------------------------------------
	local bounceCenterX = 30
	local bounceCenterZ = -22
	for _, off in ipairs({ Vector3.new(-5, 0, -5), Vector3.new(5, 0, -5), Vector3.new(-5, 0, 5), Vector3.new(5, 0, 5) }) do
		local pad = newPart({
			Name = "BouncePad",
			Size = Vector3.new(8, 1, 8),
			CFrame = L(bounceCenterX + off.X, 0.5, bounceCenterZ + off.Z),
			Color = accent,
			Material = Enum.Material.Neon,
			CanCollide = true,
			Parent = model,
		})
		pad.CustomPhysicalProperties = PhysicalProperties.new(0.5, 0.3, 1, 1, 1)
		addLight(pad, accent, 16, 2)
	end
	-- BOUNCE label floating over the pad area.
	local bounceLabelAnchor = newPart({
		Name = "BounceLabelAnchor",
		Size = Vector3.new(0.2, 0.2, 0.2),
		CFrame = L(bounceCenterX, 8, bounceCenterZ),
		Transparency = 1,
		CanCollide = false,
		Parent = model,
	})
	do
		local bb = Instance.new("BillboardGui")
		bb.Name = "BounceLabel"
		bb.Size = UDim2.fromScale(12, 4)
		bb.AlwaysOnTop = false
		bb.Parent = bounceLabelAnchor
		local bl = Instance.new("TextLabel")
		bl.Size = UDim2.fromScale(1, 1)
		bl.BackgroundTransparency = 1
		bl.Font = Enum.Font.GothamBlack
		bl.Text = "BOUNCE"
		bl.TextScaled = true
		bl.TextColor3 = accent
		bl.TextStrokeTransparency = 0.4
		bl.Parent = bb
	end

	------------------------------------------------------------------
	-- SECRET ROOM behind a filing cabinet (concealed gap in the right wall).
	------------------------------------------------------------------
	-- Build a filing cabinet prop against the right wall near the back; a small
	-- hidden room is tucked just outside that wall with a concealed side gap.
	local cabZ = 30
	local cabX = halfX - 3
	newPart({
		Name = "FilingCabinet",
		Size = Vector3.new(4, 12, 7),
		CFrame = L(cabX, 6, cabZ),
		Color = Color3.fromRGB(60, 62, 74),
		Material = Enum.Material.DiamondPlate,
		CanCollide = true,
		Parent = model,
	})
	-- Drawer neon trims for flavor.
	for d = 0, 2 do
		newPart({
			Name = "CabinetDrawer",
			Size = Vector3.new(0.3, 0.4, 5),
			CFrame = L(cabX - 2, 3 + d * 3.5, cabZ),
			Color = accent,
			Material = Enum.Material.Neon,
			CanCollide = false,
			Parent = model,
		})
	end

	-- Concealed gap in the right wall just BEHIND the cabinet (cabinet hides it).
	-- We carve the opening by placing wall fillers above/below a walk-through gap
	-- offset slightly from the cabinet so the player can squeeze past it.
	local gapZ = cabZ + 6
	local gapW = 6
	local gapH = 12
	-- Remove-of-shell not allowed; instead the back-right shell already solid, so
	-- we build the hidden room OUTSIDE (+X) the right wall and add a doorway frame
	-- in a thin secondary inner wall that the cabinet conceals. Players reach it by
	-- slipping through the gap beside the cabinet.
	local secRoomX = halfX + 12      -- centre of hidden room, just outside the shell
	local secRoomDepth = 22
	local secRoomWidth = 24
	local secRoomHeight = 16
	-- hidden room floor
	newPart({
		Name = "SecretFloor",
		Size = Vector3.new(secRoomWidth, 1, secRoomDepth),
		CFrame = L(secRoomX, -0.5, gapZ),
		Color = dark,
		Material = Enum.Material.Metal,
		Parent = model,
	})
	-- hidden room roof
	newPart({
		Name = "SecretRoof",
		Size = Vector3.new(secRoomWidth, 1, secRoomDepth),
		CFrame = L(secRoomX, secRoomHeight + 0.5, gapZ),
		Color = dark,
		Material = Enum.Material.Metal,
		Parent = model,
	})
	-- hidden room outer walls (3 solid + a gapped inner side facing the shell)
	newPart({
		Name = "SecretWallFar",
		Size = Vector3.new(wallThick, secRoomHeight, secRoomDepth),
		CFrame = L(secRoomX + secRoomWidth / 2, secRoomHeight / 2, gapZ),
		Color = dark,
		Material = Enum.Material.Metal,
		Parent = model,
	})
	newPart({
		Name = "SecretWallBack",
		Size = Vector3.new(secRoomWidth, secRoomHeight, wallThick),
		CFrame = L(secRoomX, secRoomHeight / 2, gapZ + secRoomDepth / 2),
		Color = dark,
		Material = Enum.Material.Metal,
		Parent = model,
	})
	newPart({
		Name = "SecretWallFront",
		Size = Vector3.new(secRoomWidth, secRoomHeight, wallThick),
		CFrame = L(secRoomX, secRoomHeight / 2, gapZ - secRoomDepth / 2),
		Color = dark,
		Material = Enum.Material.Metal,
		Parent = model,
	})
	-- The shared wall between the main floor and the hidden room IS the gapped
	-- WallRight built above (front + back + lintel leaving the secGap doorway at
	-- z=36, floor-level, hidden behind the FilingCabinet). No separate inner wall
	-- here, so the carved opening is genuinely walk-through into the secret room.

	-- Easter-egg neon sign inside the hidden room.
	local eggAnchor = newPart({
		Name = "SecretEggAnchor",
		Size = Vector3.new(0.2, 0.2, 0.2),
		CFrame = L(secRoomX, 9, gapZ + secRoomDepth / 2 - 2),
		Transparency = 1,
		CanCollide = false,
		Parent = model,
	})
	do
		local bb = Instance.new("BillboardGui")
		bb.Name = "SecretEgg"
		bb.Size = UDim2.fromScale(20, 6)
		bb.AlwaysOnTop = false
		bb.Parent = eggAnchor
		local el = Instance.new("TextLabel")
		el.Size = UDim2.fromScale(1, 1)
		el.BackgroundTransparency = 1
		el.Font = Enum.Font.GothamBlack
		el.Text = "INSIDER TRADING DESK\n(told you not to look here)"
		el.TextScaled = true
		el.TextColor3 = accent
		el.TextStrokeTransparency = 0.3
		el.Parent = bb
	end
	-- A glow inside the secret room so it reads as a discovered space.
	local eggGlow = newPart({
		Name = "SecretGlow",
		Size = Vector3.new(6, 0.5, 6),
		CFrame = L(secRoomX, secRoomHeight - 1, gapZ),
		Color = accent,
		Material = Enum.Material.Neon,
		Parent = model,
	})
	addLight(eggGlow, accent, 26, 3)

	return model
end

return BuildExchange
