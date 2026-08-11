-- TunnelService - the hidden under-map tunnel network (Session 5A "InteriorWorld").
--
-- SERVER ONLY. Builds a closed hex ring corridor deep below the baseplate connecting
-- the 6 district angles, flickering neon lights, lore graffiti, and 6 invisible NPC
-- death-scene markers (one per scene). Entry is by TELEPORT, not by physical ramp:
-- a solid Baseplate Part spans y=-16..0 across the whole map, so no shaft/ramp from
-- the surface (y~1) to the tunnel level (y=-45) can physically work. Instead each
-- district has a small easy-to-miss surface hatch pad with a "DESCEND" ProximityPrompt
-- that PivotTo-teleports the player down (server-authoritative, exactly like HubService),
-- and each corridor node has an "ASCEND" exit pad that teleports the player back up.
-- All geometry/colors/sizes come from InteriorConfig (the single source of truth).
--
-- DO NOT TOUCH any existing system. Creates only under a find-or-create workspace.Tunnels.
-- Idempotent: Start() guarded by `started`. Flicker loop guards destroyed lights.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ProximityPromptService = game:GetService("ProximityPromptService")

local InteriorConfig = require(ReplicatedStorage:WaitForChild("HackerTycoon"):WaitForChild("InteriorConfig"))

local TunnelService = {}

local started = false
local flickerLights = {}            -- list of PointLights to flicker
local hatchPosByNode = {}           -- node index -> surface hatch world Position (for ASCEND)

local TUN = InteriorConfig.TUNNEL

local function newPart(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	local any = p
	for k, v in pairs(props) do
		any[k] = v
	end
	return p
end

local function getTunnels()
	local t = workspace:FindFirstChild("Tunnels")
	if not t then
		t = Instance.new("Folder")
		t.Name = "Tunnels"
		t.Parent = workspace
	end
	return t
end

-- The XZ of node i (from TunnelNodeCFrame) with y at the corridor floor + 3, where a
-- teleported player stands on the floor. Corridor floor TOP == TUN.LEVEL_Y exactly.
local function standPos(i)
	local node = InteriorConfig.TunnelNodeCFrame(i)
	local p = node.Position
	return Vector3.new(p.X, TUN.LEVEL_Y + 3, p.Z)
end

-- A flickering neon point light tracked by the flicker loop.
local function addFlickerLight(parent, color, range, brightness)
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = range or 26
	light.Brightness = brightness or 2
	light.Shadows = false
	light.Parent = parent
	table.insert(flickerLights, light)
	return light
end

-- A graffiti TextLabel facing into the corridor, on the given wall part.
local function addGraffiti(wallPart, text, color, faceNormalId)
	local sg = Instance.new("SurfaceGui")
	sg.Name = "Graffiti"
	sg.Face = faceNormalId
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 20
	sg.LightInfluence = 0
	sg.AlwaysOnTop = false
	sg.MaxDistance = 0
	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.Code
	lbl.TextColor3 = color
	lbl.TextStrokeTransparency = 0.3
	lbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
	lbl.TextScaled = true
	lbl.Text = text
	lbl.Parent = sg
	sg.Parent = wallPart
end

-- A small "ASCEND"/"DESCEND" ProximityPrompt on a pad, tagged with its node index.
local function addPrompt(pad, actionText, objectText, nodeIndex)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = actionText
	prompt.ObjectText = objectText
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = 0.6
	prompt.MaxActivationDistance = 8
	prompt.RequiresLineOfSight = false
	prompt.Parent = pad
	pad:SetAttribute("TunnelNode", nodeIndex)
	return prompt
end

-- Build one straight corridor segment (floor + 2 side walls + ceiling) spanning from
-- world position a to world position b, inner WIDTH x HEIGHT. The FLOOR TOP sits at
-- exactly TUN.LEVEL_Y, so interior runs y=LEVEL_Y up to y=LEVEL_Y+HEIGHT.
local function buildCorridorSegment(parent, a, b, index)
	local mid = (a + b) / 2
	local dir = b - a
	local length = dir.Magnitude
	if length < 0.01 then
		return
	end
	-- Orient the segment so its local +X runs along the corridor (a -> b) and +Z is across it.
	local look = CFrame.lookAt(mid, mid + dir.Unit)
	-- look's -Z faces along travel; rotate so local X spans the length.
	local seg = look * CFrame.Angles(0, math.rad(90), 0)

	local W = TUN.WIDTH
	local H = TUN.HEIGHT
	local wallT = 1.5
	local floorT = 1.5
	-- Extend each segment a little past its ends so corners overlap into a closed loop.
	local spanX = length + W

	-- Interior vertical centre: floor top at LEVEL_Y, ceiling underside at LEVEL_Y + HEIGHT.
	local interiorMidY = TUN.LEVEL_Y + H / 2

	-- Floor: top face at LEVEL_Y exactly (centre = LEVEL_Y - floorT/2), oriented along the run.
	local floor = newPart({
		Name = "TunnelFloor_" .. index,
		Size = Vector3.new(spanX, floorT, W + wallT * 2),
		Color = InteriorConfig.DARK,
		Material = Enum.Material.Metal,
	})
	floor.CFrame = CFrame.new(Vector3.new(mid.X, TUN.LEVEL_Y - floorT / 2, mid.Z)) * (seg - seg.Position)
	floor.Parent = parent

	-- faint neon centre strip just above the floor top.
	local strip = newPart({
		Name = "TunnelFloorStrip_" .. index,
		Size = Vector3.new(spanX, 0.2, 1.2),
		Color = TUN.COLOR,
		Material = Enum.Material.Neon,
		Transparency = 0.35,
		CanCollide = false,
	})
	strip.CFrame = CFrame.new(Vector3.new(mid.X, TUN.LEVEL_Y + 0.1, mid.Z)) * (seg - seg.Position)
	strip.Parent = parent

	-- Ceiling: underside at LEVEL_Y + HEIGHT.
	local ceil = newPart({
		Name = "TunnelCeiling_" .. index,
		Size = Vector3.new(spanX, floorT, W + wallT * 2),
		Color = InteriorConfig.DARK,
		Material = Enum.Material.Metal,
	})
	ceil.CFrame = CFrame.new(Vector3.new(mid.X, TUN.LEVEL_Y + H + floorT / 2, mid.Z)) * (seg - seg.Position)
	ceil.Parent = parent

	-- Two side walls, spanning the full interior height.
	for _, sgn in ipairs({ -1, 1 }) do
		local wall = newPart({
			Name = "TunnelWall_" .. index .. (sgn < 0 and "_L" or "_R"),
			Size = Vector3.new(spanX, H + floorT * 2, wallT),
			Color = InteriorConfig.DARK,
			Material = Enum.Material.SmoothPlastic,
		})
		wall.CFrame = CFrame.new(Vector3.new(mid.X, interiorMidY, mid.Z))
			* (seg - seg.Position)
			* CFrame.new(0, 0, sgn * (W / 2 + wallT / 2))
		wall.Parent = parent
		-- faint neon edge strip running along the top of the wall.
		local edge = newPart({
			Name = "TunnelEdge_" .. index .. (sgn < 0 and "_L" or "_R"),
			Size = Vector3.new(spanX, 0.4, 0.4),
			Color = TUN.COLOR,
			Material = Enum.Material.Neon,
			Transparency = 0.25,
			CanCollide = false,
		})
		edge.CFrame = CFrame.new(Vector3.new(mid.X, TUN.LEVEL_Y + H - 0.5, mid.Z))
			* (seg - seg.Position)
			* CFrame.new(0, 0, sgn * (W / 2 - 0.2))
		edge.Parent = parent
	end

	-- A couple of flickering lights along the run, just under the ceiling.
	for f = -1, 1, 2 do
		local lightPart = newPart({
			Name = "TunnelLamp_" .. index .. "_" .. (f < 0 and "a" or "b"),
			Size = Vector3.new(1.6, 0.5, 1.6),
			Color = TUN.COLOR,
			Material = Enum.Material.Neon,
			CanCollide = false,
		})
		lightPart.CFrame = CFrame.new(Vector3.new(mid.X, TUN.LEVEL_Y + H - 1, mid.Z))
			* (seg - seg.Position)
			* CFrame.new(f * length * 0.28, 0, 0)
		addFlickerLight(lightPart, TUN.COLOR, 30, 2.2)
		lightPart.Parent = parent
	end
end

-- Build one easy-to-miss SURFACE hatch pad (no ramp). It is a small dark neon-rimmed
-- pad on the surface (top ~y=1) with a "DESCEND" prompt. The teleport handler reads
-- its TunnelNode attribute and PivotTos the player down to standPos(node).
local function buildSurfaceHatch(parent, index, angleDeg)
	local a = math.rad(angleDeg)
	-- ~6x1x6 pad, top at ~y=1 so a standing player can step onto it (CanCollide=true).
	local padPos = Vector3.new(math.sin(a) * TUN.ENTRANCE_RADIUS, 0.5, math.cos(a) * TUN.ENTRANCE_RADIUS)
	local hatch = newPart({
		Name = "TunnelHatch_" .. index,
		Size = Vector3.new(6, 1, 6),
		Position = padPos,
		Color = InteriorConfig.DARK,
		Material = Enum.Material.Metal,
		Transparency = 0.15,
		CanCollide = true,
	})
	hatch.Parent = parent
	hatchPosByNode[index] = hatch.Position

	-- thin dim neon rim so it is just barely noticeable.
	local rim = newPart({
		Name = "TunnelHatchRim_" .. index,
		Size = Vector3.new(6.6, 0.3, 6.6),
		Position = padPos + Vector3.new(0, 0.5, 0),
		Color = TUN.COLOR,
		Material = Enum.Material.Neon,
		Transparency = 0.6,
		CanCollide = false,
	})
	rim.Parent = parent

	addFlickerLight(hatch, TUN.COLOR, 14, 0.7)
	addPrompt(hatch, "DESCEND", "? ? ?", index)
end

-- Build the matching ASCEND exit pad on the corridor floor at node i. The handler reads
-- its TunnelNode attribute and teleports the player back up to the surface hatch.
local function buildExitPad(parent, index)
	local node = InteriorConfig.TunnelNodeCFrame(index)
	local p = node.Position
	local pad = newPart({
		Name = "TunnelExit_" .. index,
		Size = Vector3.new(6, 0.6, 6),
		Position = Vector3.new(p.X, TUN.LEVEL_Y + 0.3, p.Z),
		Color = TUN.COLOR,
		Material = Enum.Material.Neon,
		Transparency = 0.25,
		CanCollide = true,
	})
	pad.Parent = parent
	addFlickerLight(pad, TUN.COLOR, 16, 1.0)
	addPrompt(pad, "ASCEND", "SURFACE", index)
end

-- The 6 NPC death-scene markers, one per InteriorConfig.NPC_SCENES entry.
local function buildNPCScenes(parent)
	for i = 1, 6 do
		local node = InteriorConfig.TunnelNodeCFrame(i)
		local scene = InteriorConfig.NPC_SCENES[i]
		-- GLITCHREALITY63 NPC SCENE GOES HERE
		-- (the scenario for THIS i is InteriorConfig.NPC_SCENES[i], printed below:)
		--   Scene 1: "slumped against the corridor wall, knees up, head down"
		--   Scene 2: "face down on the floor, one arm outstretched toward the Core"
		--   Scene 3: "frozen mid-abduction, lifted a few studs off the ground inside a beam of light"
		--   Scene 4: "sitting against a dead terminal, head tilted back, screen-glow still on the face"
		--   Scene 5: "curled on their side in a half-lit alcove, half in shadow"
		--   Scene 6: "standing dead still, facing a graffiti wall that reads THE CORE LIES"
		local marker = newPart({
			Name = "NPCScene_" .. i,
			Size = Vector3.new(1, 1, 1),
			CFrame = node,
			Transparency = 1,
			CanCollide = false,
			Color = TUN.COLOR,
			Material = Enum.Material.Neon,
		})
		-- scenario text for this marker: scene == InteriorConfig.NPC_SCENES[i]
		marker:SetAttribute("Scene", scene)
		marker.Parent = parent

		-- A small dim neon floor tag flat on the corridor floor next to the marker.
		local tag = newPart({
			Name = "NPCSceneTag_" .. i,
			Size = Vector3.new(3, 0.2, 3),
			Position = Vector3.new(node.Position.X, TUN.LEVEL_Y + 0.2, node.Position.Z),
			Color = TUN.COLOR,
			Material = Enum.Material.Neon,
			Transparency = 0.6,
			CanCollide = false,
		})
		addFlickerLight(tag, TUN.COLOR, 12, 0.8)
		tag.Parent = parent
	end
end

-- Lore graffiti on corridor walls, distributed around the ring nodes.
local function buildGraffiti(parent)
	local texts = {
		"THE CORE LIES",
		"COLLECT BEFORE THEY COME",
		"NO EXIT",
		"THEY CAME FROM HERE",
		"DO NOT TRUST THE ORB",
		"WE WERE HERE FIRST",
	}
	for i = 1, 6 do
		local node = InteriorConfig.TunnelNodeCFrame(i)
		-- A flat graffiti panel set against the wall just off the node. node's -Z faces
		-- the ring centre, so the side walls are along node's local +/-X.
		local panel = newPart({
			Name = "GraffitiPanel_" .. i,
			Size = Vector3.new(0.4, 6, 10),
			CFrame = node * CFrame.new(-(TUN.WIDTH / 2 - 0.4), 0, 0),
			Color = InteriorConfig.DARK,
			Material = Enum.Material.SmoothPlastic,
			CanCollide = false,
		})
		-- raise the panel to sit at corridor mid-height.
		panel.Position = Vector3.new(panel.Position.X, TUN.LEVEL_Y + TUN.HEIGHT / 2, panel.Position.Z)
		-- The painted face points back toward the corridor centre (+X side).
		addGraffiti(panel, texts[i], TUN.COLOR, Enum.NormalId.Right)
		panel.Parent = parent
	end
end

-- Server-authoritative teleport: PivotTo the player's character (HubService style).
local function teleport(player, pos)
	local char = player and player.Character
	if char then
		char:PivotTo(CFrame.new(pos))
	end
end

-- Handle DESCEND (surface hatch -> tunnel) and ASCEND (tunnel exit -> surface).
local function onPromptTriggered(prompt, player)
	local pad = prompt.Parent
	if not pad then
		return
	end
	local node = pad:GetAttribute("TunnelNode")
	if type(node) ~= "number" then
		return
	end
	local name = pad.Name
	if string.sub(name, 1, #"TunnelHatch_") == "TunnelHatch_" then
		-- DESCEND: drop the player onto the corridor floor at this node.
		teleport(player, standPos(node) + Vector3.new(0, 3, 0))
	elseif string.sub(name, 1, #"TunnelExit_") == "TunnelExit_" then
		-- ASCEND: lift the player back to the matching surface hatch.
		local hatchPos = hatchPosByNode[node]
		if hatchPos then
			teleport(player, hatchPos + Vector3.new(0, 4, 0))
		end
	end
end

-- Randomly toggle / dip the flicker lights forever; never error on destroyed lights.
local function startFlickerLoop()
	task.spawn(function()
		while true do
			for idx = #flickerLights, 1, -1 do
				local light = flickerLights[idx]
				if not light or not light.Parent then
					table.remove(flickerLights, idx)
				else
					if math.random() < 0.18 then
						light.Enabled = not light.Enabled
					else
						light.Enabled = true
						light.Brightness = 1.2 + math.random() * 1.6
					end
				end
			end
			task.wait(0.1 + math.random() * 0.3)
		end
	end)
end

function TunnelService.Start()
	if started then
		return
	end
	started = true

	local tunnels = getTunnels()

	-- Hex ring corridor: connect consecutive tunnel nodes into a closed loop. Each
	-- segment's floor TOP is exactly at TUN.LEVEL_Y; ends overlap by WIDTH so the
	-- 6 corners seal into a closed loop.
	for i = 1, 6 do
		local a = InteriorConfig.TunnelNodeCFrame(i).Position
		local nextI = (i % 6) + 1
		local b = InteriorConfig.TunnelNodeCFrame(nextI).Position
		buildCorridorSegment(tunnels, a, b, i)
	end

	-- 6 easy-to-miss surface hatch pads (TELEPORT entry; no physical ramps).
	for i = 1, 6 do
		buildSurfaceHatch(tunnels, i, 30 + (i - 1) * 60)
	end

	-- 6 corridor-floor exit pads (TELEPORT back to the surface).
	for i = 1, 6 do
		buildExitPad(tunnels, i)
	end

	buildGraffiti(tunnels)
	buildNPCScenes(tunnels)

	-- Server-authoritative descent/ascend teleport handler (connected once).
	ProximityPromptService.PromptTriggered:Connect(onPromptTriggered)

	startFlickerLoop()

	print("[Interior] TunnelService online")
end

return TunnelService
