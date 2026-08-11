-- DinoService - geometric neon raptors patrolling the plot ring.
--
-- SERVER ONLY. Spawns AmbientConfig.DINOS.COUNT cosmetic neon dinosaurs that
-- prowl the gap between the Core and the plot ring (around the RING_RADIUS
-- circle), some clockwise and some counter-clockwise. Each dino is a purely
-- decorative Anchored Model (CanCollide=false, no Humanoid, no physics): the
-- server owns it and moves it with model:PivotTo on a throttled Heartbeat loop,
-- bobbing as it steps and wagging its tail. All tuning is read from
-- AmbientConfig.DINOS; all instances live under workspace.AmbientLife/Dinos.

local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local modules = ServerScriptService:WaitForChild("HackerTycoon")
-- WorldLayout gives ring context (CORE_ORIGIN); RING_RADIUS itself comes from AmbientConfig.DINOS.
local WorldLayout = require(ReplicatedStorage:WaitForChild("HackerTycoon"):WaitForChild("WorldLayout"))
local AmbientConfig = require(ReplicatedStorage:WaitForChild("HackerTycoon"):WaitForChild("AmbientConfig"))

local DinoService = {}

local started = false
local heartbeatConn = nil
local accumulator = 0
local dinos = {} -- array of per-dino state tables

-- Self-contained part factory (mirrors the codebase convention).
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

-- Find/create the shared AmbientLife folder (mirrors getWorld()).
local function getAmbient()
	local a = workspace:FindFirstChild("AmbientLife")
	if not a then
		a = Instance.new("Folder")
		a.Name = "AmbientLife"
		a.Parent = workspace
	end
	return a
end

-- Find/create the Dinos subfolder under AmbientLife.
local function getDinoFolder()
	local ambient = getAmbient()
	local f = ambient:FindFirstChild("Dinos")
	if not f then
		f = Instance.new("Folder")
		f.Name = "Dinos"
		f.Parent = ambient
	end
	return f
end

-- Slightly jitter a base color per dino so the herd is not uniform.
local function jitterColor(base)
	local function clamp(v)
		if v < 0 then
			return 0
		elseif v > 255 then
			return 255
		end
		return v
	end
	local j = 28
	return Color3.fromRGB(
		clamp(math.floor(base.R * 255 + math.random(-j, j))),
		clamp(math.floor(base.G * 255 + math.random(-j, j))),
		clamp(math.floor(base.B * 255 + math.random(-j, j)))
	)
end

-- Build one raptor-ish dino as an Anchored Model. All geometry is authored in
-- LOCAL space around an invisible Root PrimaryPart facing +Z. Returns the model
-- plus the ordered list of tail-segment parts (for swaying) and their local
-- offsets relative to Root.
local function buildDino(index, color)
	local model = Instance.new("Model")
	model.Name = "Dino_" .. index

	-- Invisible root: the pivot/anchor everything is positioned relative to.
	local root = newPart({
		Name = "Root",
		Size = Vector3.new(1, 1, 1),
		Transparency = 1,
		CanCollide = false,
		CFrame = CFrame.new(0, 0, 0),
	})
	root.Parent = model
	model.PrimaryPart = root

	-- Body block (sits a bit above the legs, slightly tilted forward look via size).
	local body = newPart({
		Name = "Body",
		Material = Enum.Material.Neon,
		Color = color,
		CanCollide = false,
		Size = Vector3.new(1.6, 1.4, 3.4),
		CFrame = CFrame.new(0, 1.9, 0),
	})
	body.Parent = model

	-- Raised neck leaning forward over the front of the body.
	local neck = newPart({
		Name = "Neck",
		Material = Enum.Material.Neon,
		Color = color,
		CanCollide = false,
		Size = Vector3.new(0.8, 1.8, 0.8),
		CFrame = CFrame.new(0, 2.9, 1.7) * CFrame.Angles(math.rad(-30), 0, 0),
	})
	neck.Parent = model

	-- Head at the top/front of the neck.
	local head = newPart({
		Name = "Head",
		Material = Enum.Material.Neon,
		Color = color,
		CanCollide = false,
		Size = Vector3.new(0.9, 0.9, 1.4),
		CFrame = CFrame.new(0, 3.7, 2.4),
	})
	head.Parent = model

	-- Two legs (front-ish and back-ish, splayed slightly).
	local legL = newPart({
		Name = "LegL",
		Material = Enum.Material.Neon,
		Color = color,
		CanCollide = false,
		Size = Vector3.new(0.55, 2.0, 0.55),
		CFrame = CFrame.new(-0.55, 0.7, -0.4),
	})
	legL.Parent = model

	local legR = newPart({
		Name = "LegR",
		Material = Enum.Material.Neon,
		Color = color,
		CanCollide = false,
		Size = Vector3.new(0.55, 2.0, 0.55),
		CFrame = CFrame.new(0.55, 0.7, -0.4),
	})
	legR.Parent = model

	-- Long tapering tail: progressively smaller segments trailing behind (-Z).
	-- Track each segment's part AND its local offset so the move loop can place
	-- a swaying CFrame = baseCFrame * localOffset * Angles(...).
	local tailSegments = {}
	local tailOffsets = {}
	local segCount = 4
	local z = -1.9 -- start just behind the body
	local h = 1.7  -- tail height roughly mid-body, tapering down
	for s = 1, segCount do
		local t = (s - 1) / segCount
		local segSize = Vector3.new(0.9 - t * 0.5, 0.9 - t * 0.5, 1.1)
		z = z - (1.0 - t * 0.25)
		h = h - 0.18
		local localCF = CFrame.new(0, h, z)
		local seg = newPart({
			Name = "Tail" .. s,
			Material = Enum.Material.Neon,
			Color = color,
			CanCollide = false,
			Size = segSize,
			CFrame = localCF, -- world == local while Root is at identity
		})
		seg.Parent = model
		tailSegments[s] = seg
		tailOffsets[s] = localCF
	end

	model.Parent = getDinoFolder()
	return model, tailSegments, tailOffsets
end

-- Compute the ground Y so the legs (which extend down to ~ -0.3 in local space)
-- rest near y = 1 on the hub floor.
local function computeGroundY()
	return 1
end

local function spawnDinos()
	local cfg = AmbientConfig.DINOS
	local count = cfg.COUNT or 0
	local groundY = computeGroundY()

	for i = 1, count do
		local color = jitterColor(cfg.COLOR)
		local model, tailSegments, tailOffsets = buildDino(i, color)

		-- Spread evenly around the circle; alternate travel direction.
		local theta = (i / count) * math.pi * 2
		local dir = (i % 2 == 0) and 1 or -1

		dinos[#dinos + 1] = {
			model = model,
			tailSegments = tailSegments,
			tailOffsets = tailOffsets,
			theta = theta,
			dir = dir,
			phase = math.random() * math.pi * 2,
			groundY = groundY,
		}
	end
end

-- ---------------------------------------------------------------------------
-- Threat response (chase nearby players, then return to ring patrol)
-- ---------------------------------------------------------------------------
local DETECT_RADIUS = 20
local CHASE_TIME = 5
local CHASE_SPEED = 24      -- studs/sec while chasing (much faster than the ring crawl)
local CATCH_DIST = 6
local CATCH_COOLDOWN = 1.5
local CHASE_COOLDOWN = 3

local function nearestPlayer(pos, maxDist)
	local best, bestD = nil, maxDist
	for _, pl in ipairs(Players:GetPlayers()) do
		local char = pl.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hrp and hum and hum.Health > 0 then
			local d = (Vector3.new(hrp.Position.X, 0, hrp.Position.Z) - Vector3.new(pos.X, 0, pos.Z)).Magnitude
			if d < bestD then
				best, bestD = pl, d
			end
		end
	end
	return best
end

local function fireClientHit(player, fromPos)
	-- Caught = drop 25% of the player's UNCOLLECTED Cache (collected Bits stay safe).
	local lost = 0
	local cacheMod = modules:FindFirstChild("CacheService")
	if cacheMod then
		local ok, svc = pcall(require, cacheMod)
		if ok and svc and svc.DropFraction then
			lost = svc.DropFraction(player, 0.25) or 0
		end
	end
	local remote = ReplicatedStorage:FindFirstChild("AmbientRemote")
	if remote and remote:IsA("RemoteEvent") then
		remote:FireClient(player, "critter_hit", { from = fromPos, lost = lost })
	end
end

local function swayTail(d, base)
	local segments = d.tailSegments
	local offsets = d.tailOffsets
	if segments then
		for s = 1, #segments do
			local seg = segments[s]
			if seg and seg.Parent then
				local sway = math.sin(d.phase + s) * 0.35
				seg.CFrame = base * offsets[s] * CFrame.Angles(0, sway, 0)
			end
		end
	end
end

-- Throttled step: chase a nearby player, else patrol the ring; bob + wag the tail.
local function step(stepDt)
	local cfg = AmbientConfig.DINOS
	local radius = cfg.RING_RADIUS or WorldLayout.RING_RADIUS
	local speed = cfg.SPEED or 0.2
	local origin = WorldLayout.CORE_ORIGIN

	for _, d in ipairs(dinos) do
		local model = d.model
		if model and model.Parent and model.PrimaryPart then
			d.catchCd = math.max(0, (d.catchCd or 0) - stepDt)
			d.chaseCd = math.max(0, (d.chaseCd or 0) - stepDt)
			d.phase = d.phase + stepDt * 6
			local bob = math.sin(d.phase) * (cfg.BOB or 0.25)

			-- Track the dino's world position (so a chase can leave the ring).
			if not d.pos then
				d.pos = origin + Vector3.new(math.sin(d.theta) * radius, d.groundY, math.cos(d.theta) * radius)
			end

			-- Start a chase if a player wandered within range.
			if (d.chaseTimer or 0) <= 0 and d.chaseCd <= 0 then
				local nearP = nearestPlayer(d.pos, DETECT_RADIUS)
				if nearP then
					d.chasePlayer = nearP
					d.chaseTimer = CHASE_TIME
				end
			end

			if (d.chaseTimer or 0) > 0 then
				d.chaseTimer = d.chaseTimer - stepDt
				local char = d.chasePlayer and d.chasePlayer.Character
				local hrp = char and char:FindFirstChild("HumanoidRootPart")
				if hrp then
					local cur = Vector3.new(d.pos.X, 0, d.pos.Z)
					local toT = Vector3.new(hrp.Position.X, 0, hrp.Position.Z) - cur
					local dist = toT.Magnitude
					local dir = (dist > 0.001) and (toT / dist) or Vector3.new(0, 0, 1)
					cur = cur + dir * math.min(CHASE_SPEED * stepDt, dist)
					d.pos = Vector3.new(cur.X, d.groundY, cur.Z)
					local base = CFrame.lookAt(d.pos + Vector3.new(0, bob, 0), d.pos + dir + Vector3.new(0, bob, 0))
					local ok = pcall(function() model:PivotTo(base) end)
					if ok then
						swayTail(d, base)
					end
					if dist <= CATCH_DIST and d.catchCd <= 0 then
						d.catchCd = CATCH_COOLDOWN
						fireClientHit(d.chasePlayer, d.pos)
					end
				end
				if d.chaseTimer <= 0 then
					d.chasePlayer = nil
					d.chaseCd = CHASE_COOLDOWN
					d.theta = math.atan2(d.pos.X - origin.X, d.pos.Z - origin.Z)
				end
			else
				-- Normal ring patrol.
				d.theta = d.theta + speed * d.dir * stepDt
				local sinT = math.sin(d.theta)
				local cosT = math.cos(d.theta)
				local pos = origin + Vector3.new(sinT * radius, d.groundY, cosT * radius)
				d.pos = pos
				local tangent = Vector3.new(cosT, 0, -sinT) * d.dir
				if tangent.Magnitude < 1e-4 then
					tangent = Vector3.new(0, 0, 1)
				end
				local base = CFrame.lookAt(pos + Vector3.new(0, bob, 0), pos + tangent + Vector3.new(0, bob, 0))
				local ok = pcall(function() model:PivotTo(base) end)
				if ok then
					swayTail(d, base)
				end
			end
		end
	end
end

function DinoService.Start()
	if started then
		return
	end
	started = true

	spawnDinos()

	local hz = AmbientConfig.CRITTER_HZ or 12
	local interval = (hz > 0) and (1 / hz) or (1 / 12)

	heartbeatConn = RunService.Heartbeat:Connect(function(dt)
		accumulator = accumulator + dt
		-- Drain the accumulator in fixed steps so movement is frame-rate independent.
		if accumulator < interval then
			return
		end
		while accumulator >= interval do
			accumulator = accumulator - interval
			step(interval)
		end
	end)

	print("[Ambient] DinoService online")
end

return DinoService
