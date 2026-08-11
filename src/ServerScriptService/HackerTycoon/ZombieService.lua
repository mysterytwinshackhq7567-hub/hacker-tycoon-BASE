-- ZombieService - shambling neon "zombies" that wander the Nexus plaza.
--
-- SERVER ONLY. Spawns AmbientConfig.ZOMBIES.COUNT blocky geometric undead built
-- entirely from anchored Neon Parts (no Humanoid, no physics, no collision). The
-- server owns and MOVES every zombie via model:PivotTo on a Heartbeat loop that is
-- throttled to AmbientConfig.CRITTER_HZ. Each zombie wanders to random plaza points
-- (kept out of the central Core dais), faces its travel direction, and bobs/wobbles
-- so it reads as undead. Pure cosmetic ambient life under workspace.AmbientLife/Zombies.

local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local modules = ServerScriptService:WaitForChild("HackerTycoon")
local AmbientConfig = require(ReplicatedStorage:WaitForChild("HackerTycoon"):WaitForChild("AmbientConfig"))

local ZombieService = {}

local started = false
local zombies = {}
local accumulator = 0
local heartbeatConn = nil

-- Self-contained part factory (matches the codebase convention).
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

-- Find/create the single AmbientLife folder (mirrors getWorld()).
local function getAmbient()
	local a = workspace:FindFirstChild("AmbientLife")
	if not a then
		a = Instance.new("Folder")
		a.Name = "AmbientLife"
		a.Parent = workspace
	end
	return a
end

-- Find/create a named subfolder under AmbientLife.
local function getSub(name)
	local a = getAmbient()
	local f = a:FindFirstChild(name)
	if not f then
		f = Instance.new("Folder")
		f.Name = name
		f.Parent = a
	end
	return f
end

-- Slight per-zombie color jitter around the base ZOMBIES.COLOR so they aren't clones.
local function jitterColor(base)
	local function clamp01(x)
		if x < 0 then return 0 elseif x > 1 then return 1 else return x end
	end
	local h, s, v = base:ToHSV()
	h = (h + (math.random() - 0.5) * 0.06) % 1
	s = clamp01(s + (math.random() - 0.5) * 0.15)
	v = clamp01(v + (math.random() - 0.5) * 0.25)
	return Color3.fromHSV(h, s, v)
end

-- A random target point on the plaza ring [INNER_KEEPOUT, WANDER_RADIUS] around origin.
local function pickTarget(cfg)
	local inner = cfg.INNER_KEEPOUT
	local outer = cfg.WANDER_RADIUS
	local ang = math.random() * math.pi * 2
	local r = inner + math.random() * math.max(0, outer - inner)
	return Vector3.new(math.cos(ang) * r, 0, math.sin(ang) * r)
end

-- Build one Anchored zombie Model named Zombie_<i> with PrimaryPart "Root".
local function buildZombie(i, cfg)
	local height = cfg.HEIGHT
	local col = jitterColor(cfg.COLOR)

	local model = Instance.new("Model")
	model.Name = "Zombie_" .. tostring(i)

	-- Root is the invisible PrimaryPart; everything is built in LOCAL space around it.
	-- Place Root at mid-body so feet rest near plaza top (y~1) once we pivot to ground.
	local rootY = 1 + height * 0.5
	local root = newPart({
		Name = "Root",
		Size = Vector3.new(0.6, 0.6, 0.6),
		Transparency = 1,
		CanCollide = false,
		CFrame = CFrame.new(0, rootY, 0),
	})
	root.Parent = model
	model.PrimaryPart = root

	-- Proportions derived from HEIGHT.
	local torsoH = height * 0.42
	local torsoW = height * 0.34
	local torsoD = height * 0.22
	local headS = height * 0.20
	local legH = height * 0.40
	local legW = height * 0.14
	local armH = height * 0.36
	local armW = height * 0.11

	-- Body parts are positioned relative to Root (which sits at body center).
	local torsoCenterY = legH + torsoH * 0.5 -- from ground up
	local function localY(groundY)
		return groundY - rootY
	end

	-- Torso
	local torso = newPart({
		Name = "Torso",
		Size = Vector3.new(torsoW, torsoH, torsoD),
		Material = Enum.Material.Neon,
		Color = col,
		CanCollide = false,
		CFrame = root.CFrame * CFrame.new(0, localY(torsoCenterY), 0),
	})
	torso.Parent = model

	-- Head
	local headCenterY = legH + torsoH + headS * 0.5
	local head = newPart({
		Name = "Head",
		Size = Vector3.new(headS, headS, headS),
		Material = Enum.Material.Neon,
		Color = col,
		CanCollide = false,
		CFrame = root.CFrame * CFrame.new(0, localY(headCenterY), 0),
	})
	head.Parent = model

	-- Arms extended FORWARD (classic shamble) - along -Z (model front).
	local armCenterY = legH + torsoH - armW * 0.5
	local armForwardZ = -(torsoD * 0.5 + armH * 0.5)
	for _, side in ipairs({ -1, 1 }) do
		local arm = newPart({
			Name = "Arm",
			Size = Vector3.new(armW, armW, armH),
			Material = Enum.Material.Neon,
			Color = col,
			CanCollide = false,
			CFrame = root.CFrame
				* CFrame.new(side * (torsoW * 0.5 - armW * 0.5), localY(armCenterY), armForwardZ),
		})
		arm.Parent = model
	end

	-- Legs
	local legCenterY = legH * 0.5
	for _, side in ipairs({ -1, 1 }) do
		local leg = newPart({
			Name = "Leg",
			Size = Vector3.new(legW, legH, legW),
			Material = Enum.Material.Neon,
			Color = col,
			CanCollide = false,
			CFrame = root.CFrame * CFrame.new(side * (torsoW * 0.25), localY(legCenterY), 0),
		})
		leg.Parent = model
	end

	model.Parent = getSub("Zombies")

	-- Spawn at a random plaza point.
	local startPos = pickTarget(cfg)
	model:PivotTo(CFrame.new(Vector3.new(startPos.X, 1, startPos.Z)))

	local z = {
		model = model,
		root = root,
		pos = Vector3.new(startPos.X, 1, startPos.Z),
		yaw = math.random() * math.pi * 2,
		target = pickTarget(cfg),
		wanderTimer = cfg.WANDER_TIME_MIN
			+ math.random() * math.max(0, cfg.WANDER_TIME_MAX - cfg.WANDER_TIME_MIN),
		phase = math.random() * math.pi * 2,
		height = height,
	}
	return z
end

-- ---------------------------------------------------------------------------
-- Threat response (chase nearby players, then return to wandering)
-- ---------------------------------------------------------------------------
local DETECT_RADIUS = 20
local CHASE_TIME = 5
local CHASE_SPEED_MULT = 2.2
local CATCH_DIST = 5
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

-- Advance one zombie by stepDt seconds.
local function stepZombie(z, cfg, stepDt)
	local model = z.model
	if not model or not model.Parent then
		return false -- signal removal
	end
	if not z.root or not z.root.Parent then
		return false
	end

	-- Threat response: chase a nearby player at increased speed for CHASE_TIME;
	-- catching them = a client screen-shake + knockback (no damage), then wander.
	z.catchCd = math.max(0, (z.catchCd or 0) - stepDt)
	z.chaseCd = math.max(0, (z.chaseCd or 0) - stepDt)
	if (z.chaseTimer or 0) <= 0 and z.chaseCd <= 0 then
		local nearP = nearestPlayer(z.pos, DETECT_RADIUS)
		if nearP then
			z.chasePlayer = nearP
			z.chaseTimer = CHASE_TIME
		end
	end
	if (z.chaseTimer or 0) > 0 then
		z.chaseTimer = z.chaseTimer - stepDt
		local char = z.chasePlayer and z.chasePlayer.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if hrp then
			local cur = Vector3.new(z.pos.X, 0, z.pos.Z)
			local toT = Vector3.new(hrp.Position.X, 0, hrp.Position.Z) - cur
			local dist = toT.Magnitude
			if dist > 0.001 then
				local dir = toT / dist
				cur = cur + dir * math.min(cfg.SPEED * CHASE_SPEED_MULT * stepDt, dist)
				z.yaw = math.atan2(-dir.X, -dir.Z)
			end
			if dist <= CATCH_DIST and z.catchCd <= 0 then
				z.catchCd = CATCH_COOLDOWN
				fireClientHit(z.chasePlayer, z.pos)
			end
			z.pos = Vector3.new(cur.X, 1, cur.Z)
			z.phase = z.phase + stepDt * cfg.BOB_SPEED * 1.6
			local bob = math.sin(z.phase) * cfg.BOB_HEIGHT
			model:PivotTo(CFrame.new(Vector3.new(z.pos.X, 1 + z.height * 0.5 + bob, z.pos.Z)) * CFrame.Angles(0, z.yaw, 0))
		end
		if z.chaseTimer <= 0 then
			z.chasePlayer = nil
			z.chaseCd = CHASE_COOLDOWN
		end
		return true
	end

	z.wanderTimer = z.wanderTimer - stepDt

	-- Current ground position (XZ), advancing toward target.
	local cur = Vector3.new(z.pos.X, 0, z.pos.Z)
	local tgt = Vector3.new(z.target.X, 0, z.target.Z)
	local toTgt = tgt - cur
	local dist = toTgt.Magnitude

	if dist < cfg.ARRIVE_DIST or z.wanderTimer <= 0 then
		z.target = pickTarget(cfg)
		z.wanderTimer = cfg.WANDER_TIME_MIN
			+ math.random() * math.max(0, cfg.WANDER_TIME_MAX - cfg.WANDER_TIME_MIN)
		toTgt = Vector3.new(z.target.X, 0, z.target.Z) - cur
		dist = toTgt.Magnitude
	end

	if dist > 0.001 then
		local dir = toTgt / dist
		local stepLen = math.min(cfg.SPEED * stepDt, dist)
		cur = cur + dir * stepLen
		-- Face travel direction (yaw); smooth slightly toward it.
		z.yaw = math.atan2(-dir.X, -dir.Z)
	end

	z.pos = Vector3.new(cur.X, 1, cur.Z)

	-- Shambling bob + side-to-side roll/wobble.
	z.phase = z.phase + stepDt * cfg.BOB_SPEED
	local bob = math.sin(z.phase) * cfg.BOB_HEIGHT
	local roll = math.sin(z.phase * 0.5) * cfg.WOBBLE

	local baseY = 1 + z.height * 0.5 + bob
	local cf = CFrame.new(Vector3.new(z.pos.X, baseY, z.pos.Z))
		* CFrame.Angles(0, z.yaw, 0)
		* CFrame.Angles(0, 0, roll)

	model:PivotTo(cf)
	return true
end

local function onHeartbeat(dt)
	local cfg = AmbientConfig.ZOMBIES
	local hz = cfg.HZ or AmbientConfig.CRITTER_HZ or 12
	if hz <= 0 then
		hz = 12
	end
	local stepInterval = 1 / hz

	accumulator = accumulator + dt
	while accumulator >= stepInterval do
		accumulator = accumulator - stepInterval
		for i = #zombies, 1, -1 do
			local z = zombies[i]
			local ok = stepZombie(z, cfg, stepInterval)
			if not ok then
				if z.model then
					z.model:Destroy()
				end
				table.remove(zombies, i)
			end
		end
	end
end

function ZombieService.Start()
	if started then
		return
	end
	started = true

	local cfg = AmbientConfig.ZOMBIES
	local count = cfg.COUNT or 0

	-- Fresh subfolder contents (idempotent rebuild safety).
	local folder = getSub("Zombies")
	for _, child in ipairs(folder:GetChildren()) do
		child:Destroy()
	end
	zombies = {}
	accumulator = 0

	for i = 1, count do
		local z = buildZombie(i, cfg)
		table.insert(zombies, z)
	end

	if heartbeatConn then
		heartbeatConn:Disconnect()
	end
	heartbeatConn = RunService.Heartbeat:Connect(onHeartbeat)

	print("[Ambient] ZombieService online")
end

return ZombieService
