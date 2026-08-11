-- UFOService - neon flying saucers that orbit the Core and abduct players.
--
-- SERVER ONLY. Builds AmbientConfig.UFO.COUNT anchored saucer Models that orbit
-- the Core monolith on RunService.Heartbeat, and runs a random-player "tractor
-- beam abduction" every few minutes. Every tunable (count, radii, speeds,
-- colors, sound ids, durations, intervals) is read from AmbientConfig.UFO so no
-- magic numbers live here. Abductions are fully server-authoritative and always
-- restore the player even if their character vanishes mid-sequence. All entities
-- live under workspace.AmbientLife/UFOs and are moved with model:PivotTo.

local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")

local sharedRoot = ReplicatedStorage:WaitForChild("HackerTycoon")
local AmbientConfig = require(sharedRoot:WaitForChild("AmbientConfig"))
local WorldLayout = require(sharedRoot:WaitForChild("WorldLayout"))

local UFOService = {}

local UFO = AmbientConfig.UFO

local started = false
local abducting = false
local ufos = {}
local heartbeatConn = nil

-- ---------------------------------------------------------------------------
-- Self-contained helpers (match codebase style; do not share a util module).
-- ---------------------------------------------------------------------------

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

local function getAmbient()
	local a = workspace:FindFirstChild("AmbientLife")
	if not a then
		a = Instance.new("Folder")
		a.Name = "AmbientLife"
		a.Parent = workspace
	end
	return a
end

local function getUfosFolder()
	local root = getAmbient()
	local f = root:FindFirstChild("UFOs")
	if not f then
		f = Instance.new("Folder")
		f.Name = "UFOs"
		f.Parent = root
	end
	return f
end

-- ---------------------------------------------------------------------------
-- Build
-- ---------------------------------------------------------------------------

local function buildUFO(index)
	local model = Instance.new("Model")
	model.Name = "UFO_" .. index

	-- Invisible Root = the model's pivot. Keeping the pivot OFF the disc body means
	-- model:PivotTo never overwrites the body's disc-flatten, so the saucer stays
	-- level (not on-edge) in BOTH orbit and the abduction swoop. The visible parts
	-- are rigid children of the Root; only the dome/ring spin is animated per-frame.
	local root = newPart({
		Name = "Root",
		Size = Vector3.new(1, 1, 1),
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
		CFrame = CFrame.new(0, 0, 0),
	})
	root.Parent = model

	-- Saucer body: a Cylinder. A Cylinder's circular faces sit on its local X
	-- axis, so rotate 90deg about Z to lay the disc flat (faces pointing up/down).
	local discCF = CFrame.Angles(0, 0, math.rad(90))
	local body = newPart({
		Name = "Body",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(2, 10, 10),
		Color = UFO.BODY_COLOR,
		Material = Enum.Material.Metal,
		CFrame = discCF,
	})
	body.Parent = model

	-- Neon underglow ring: a thin translucent neon cylinder just beneath the body.
	local glow = newPart({
		Name = "Glow",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1, 11, 11),
		Color = UFO.GLOW_COLOR,
		Material = Enum.Material.Neon,
		Transparency = 0.35,
		CanCollide = false,
		CFrame = discCF * CFrame.new(-0.9, 0, 0),
	})
	glow.Parent = model

	-- Glass-ish dome on top.
	local dome = newPart({
		Name = "Dome",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(4.5, 4.5, 4.5),
		Color = UFO.GLOW_COLOR,
		Material = Enum.Material.Neon,
		Transparency = 0.5,
		CanCollide = false,
		CFrame = CFrame.new(0, 1.6, 0),
	})
	dome.Parent = model

	-- Downward PointLight under the saucer.
	local light = Instance.new("PointLight")
	light.Color = UFO.GLOW_COLOR
	light.Range = 28
	light.Brightness = 4
	light.Shadows = false
	light.Parent = body

	model.PrimaryPart = root
	model.Parent = getUfosFolder()

	local phase = (index / UFO.COUNT) * math.pi * 2
	local heightJitter = (math.random() - 0.5) * (UFO.HEIGHT_JITTER or 8)
	local speedJitter = 1 + (math.random() - 0.5) * (UFO.SPEED_JITTER or 0.4)

	local entry = {
		model = model,
		body = body,
		glow = glow,
		dome = dome,
		light = light,
		angle = phase,
		height = UFO.ORBIT_HEIGHT + heightJitter,
		speed = UFO.ORBIT_SPEED * speedJitter,
		bobPhase = math.random() * math.pi * 2,
		spin = 0,
		abducting = false,
	}

	-- Place it once at its starting orbit position so it isn't stuck at origin.
	local pos = WorldLayout.CORE_ORIGIN
		+ Vector3.new(math.sin(phase) * UFO.ORBIT_RADIUS, entry.height, math.cos(phase) * UFO.ORBIT_RADIUS)
	model:PivotTo(CFrame.new(pos))

	return entry
end

local function build()
	for i = 1, UFO.COUNT do
		ufos[i] = buildUFO(i)
	end
end

-- ---------------------------------------------------------------------------
-- Orbit loop
-- ---------------------------------------------------------------------------

local function orbitStep(dt)
	for _, u in ipairs(ufos) do
		local model = u.model
		if not model or not model.Parent or not model.PrimaryPart or not model.PrimaryPart.Parent then
			-- entity vanished; leave it for cleanup, never error.
			u.model = nil
		elseif not u.abducting then
			u.angle = (u.angle + u.speed * dt) % (math.pi * 2)
			u.bobPhase = u.bobPhase + dt
			u.spin = (u.spin + dt * (UFO.SPIN_SPEED or 1.5)) % (math.pi * 2)

			local a = u.angle
			local bob = math.sin(u.bobPhase * 1.3) * (UFO.BOB_AMPLITUDE or 1.5)
			local pos = WorldLayout.CORE_ORIGIN
				+ Vector3.new(math.sin(a) * UFO.ORBIT_RADIUS, u.height + bob, math.cos(a) * UFO.ORBIT_RADIUS)

			-- Tangent direction of travel (derivative of orbit position w.r.t. angle).
			local tangent = Vector3.new(math.cos(a), 0, -math.sin(a))
			if tangent.Magnitude < 1e-4 then
				tangent = Vector3.new(0, 0, -1)
			end
			-- Face along travel while keeping the disc level (up = +Y).
			local cf = CFrame.lookAt(pos, pos + tangent, Vector3.new(0, 1, 0))
			model:PivotTo(cf)

			-- Gently spin the dome + ring locally about Y for visual life.
			local dome = u.dome
			if dome and dome.Parent then
				dome.CFrame = model:GetPivot() * CFrame.new(0, 1.6, 0) * CFrame.Angles(0, u.spin, 0)
			end
			local glow = u.glow
			if glow and glow.Parent then
				glow.CFrame = model:GetPivot() * CFrame.Angles(0, 0, math.rad(90)) * CFrame.new(-0.9, 0, 0)
			end
		end
	end
end

-- ---------------------------------------------------------------------------
-- Abduction
-- ---------------------------------------------------------------------------

local function isValidTarget(player)
	local char = player.Character
	if not char or not char.Parent then
		return nil
	end
	local hrp = char:FindFirstChild("HumanoidRootPart")
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hrp and hum and hum.Health > 0 then
		return char, hrp, hum
	end
	return nil
end

local function pickTarget()
	local valid = {}
	for _, player in ipairs(Players:GetPlayers()) do
		local char, hrp, hum = isValidTarget(player)
		if char then
			valid[#valid + 1] = { player = player, char = char, hrp = hrp, hum = hum }
		end
	end
	if #valid == 0 then
		return nil
	end
	return valid[math.random(1, #valid)]
end

local function nearestUFO(pos)
	local best, bestDist = nil, math.huge
	for _, u in ipairs(ufos) do
		local model = u.model
		if model and model.Parent and model.PrimaryPart and not u.abducting then
			local d = (model:GetPivot().Position - pos).Magnitude
			if d < bestDist then
				best, bestDist = u, d
			end
		end
	end
	return best
end

local function moveUFOTo(u, targetCF, duration)
	-- Lerp the UFO's pivot to the hover spot over `duration` seconds.
	local model = u.model
	if not model or not model.PrimaryPart then
		return
	end
	local startCF = model:GetPivot()
	local t = 0
	while t < duration do
		if not model.Parent or not model.PrimaryPart then
			return
		end
		local dt = RunService.Heartbeat:Wait()
		t = math.min(duration, t + dt)
		local alpha = t / duration
		model:PivotTo(startCF:Lerp(targetCF, alpha))
	end
	if model.Parent and model.PrimaryPart then
		model:PivotTo(targetCF)
	end
end

local function makeBeam(parentModel, topPos, bottomPos)
	local height = math.max((topPos - bottomPos).Magnitude, 1)
	local mid = (topPos + bottomPos) * 0.5
	-- Orient the cone so its long axis (local Y for a Cone) runs top->bottom.
	local up = (topPos - bottomPos)
	if up.Magnitude < 1e-4 then
		up = Vector3.new(0, 1, 0)
	end
	local cf = CFrame.lookAt(mid, mid + up, Vector3.new(0, 0, 1)) * CFrame.Angles(math.rad(90), 0, 0)

	local beam = newPart({
		Name = "TractorBeam",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(height, 7, 7),
		Color = UFO.BEAM_COLOR,
		Material = Enum.Material.Neon,
		Transparency = 0.55,
		CanCollide = false,
		CFrame = cf * CFrame.Angles(0, 0, math.rad(90)),
	})

	local emitter = Instance.new("ParticleEmitter")
	emitter.Color = ColorSequence.new(UFO.BEAM_COLOR)
	emitter.Lifetime = NumberRange.new(0.6, 1.1)
	emitter.Rate = 40
	emitter.Speed = NumberRange.new(14, 20)
	emitter.SpreadAngle = Vector2.new(6, 6)
	emitter.Acceleration = Vector3.new(0, 30, 0) -- pull upward
	emitter.Size = NumberSequence.new(1.2)
	emitter.Transparency = NumberSequence.new(0.3)
	emitter.LightEmission = 1
	emitter.Parent = beam

	beam.Parent = parentModel
	return beam
end

local function makeHum(parentPart)
	if not UFO.HUM_ID then
		return nil
	end
	local s = Instance.new("Sound")
	s.Name = "UFOHum"
	s.SoundId = UFO.HUM_ID
	s.Looped = true
	s.Volume = UFO.HUM_VOLUME or 0.5
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.RollOffMaxDistance = 250
	s.Parent = parentPart
	s:Play()
	return s
end

local function fireRemote(kind, data)
	local remote = ReplicatedStorage:FindFirstChild("AmbientRemote")
	if remote and remote:IsA("RemoteEvent") then
		remote:FireAllClients(kind, data)
	end
end

local function fireRemoteClient(player, kind, data)
	local remote = ReplicatedStorage:FindFirstChild("AmbientRemote")
	if remote and remote:IsA("RemoteEvent") then
		remote:FireClient(player, kind, data)
	end
end

function UFOService.ForceAbduct()
	if abducting then
		return false
	end
	local target = pickTarget()
	if not target then
		return false
	end

	local hrp = target.hrp
	local u = nearestUFO(hrp.Position)
	if not u then
		return false
	end

	abducting = true
	u.abducting = true

	task.spawn(function()
		local beam = nil
		local hum = nil
		local player = target.player
		local hum_obj = target.hum

		-- Local guarded restore: never leave a real player's HRP anchored.
		local function cleanup()
			if beam then
				beam:Destroy()
				beam = nil
			end
			if hum then
				hum:Stop()
				hum:Destroy()
				hum = nil
			end
			-- Restore whatever character the player currently has.
			local char = player and player.Character
			if char then
				local liveHrp = char:FindFirstChild("HumanoidRootPart")
				if liveHrp then
					liveHrp.Anchored = false
				end
				local liveHum = char:FindFirstChildOfClass("Humanoid")
				if liveHum then
					liveHum.PlatformStand = false
				end
			end
			u.abducting = false
			abducting = false
			if player then
				fireRemoteClient(player, "abduct_end", {})
			end
		end

		local ok, err = pcall(function()
			-- Re-validate target still exists before each major step.
			local char = player.Character
			if not char or not char.Parent or not hrp or not hrp.Parent then
				return
			end

			local model = u.model
			if not model or not model.PrimaryPart then
				return
			end

			-- 1) Move the UFO to hover above the target.
			local hoverHeight = UFO.HOVER_HEIGHT or 40
			local hoverPos = hrp.Position + Vector3.new(0, hoverHeight, 0)
			moveUFOTo(u, CFrame.new(hoverPos), UFO.MOVE_DURATION or 1)

			-- Re-check after the move (player may have left).
			char = player.Character
			if not char or not char.Parent then
				return
			end
			hrp = char:FindFirstChild("HumanoidRootPart")
			hum_obj = char:FindFirstChildOfClass("Humanoid")
			if not hrp or not hum_obj or hum_obj.Health <= 0 then
				return
			end

			-- 2) Beam + hum.
			local ufoPos = model:GetPivot().Position
			beam = makeBeam(model, ufoPos, hrp.Position)
			hum = makeHum(model.PrimaryPart)

			-- Abduction DRAMA (client): warning sound + red "ABDUCTION DETECTED"
			-- overlay + spinning screen for the full ~8s the player is held.
			fireRemoteClient(player, "abduct_warn", {
				duration = 8,
				sound = AmbientConfig.SFX and AmbientConfig.SFX.ALARM or nil,
			})

			-- 3) Lock + lift the player.
			hum_obj.PlatformStand = true
			hrp.Anchored = true

			local liftDur = UFO.LIFT_DURATION or 2
			local liftTarget = ufoPos - Vector3.new(0, 3, 0)
			local tweenInfo = TweenInfo.new(liftDur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			local liftTween = TweenService:Create(hrp, tweenInfo, { CFrame = CFrame.new(liftTarget) })
			liftTween:Play()
			liftTween.Completed:Wait()

			-- 4) Hold in the beam so the total captured time is ~8 seconds.
			task.wait(math.max(0, 8 - liftDur))

			-- 5) DROP at a random spot on the map (never the spawn). Placed while
			-- still anchored; cleanup() then unanchors so the player falls in.
			char = player.Character
			if char and char.Parent then
				local ang = math.random() * math.pi * 2
				local r = 90 + math.random() * 200
				local dropPos = Vector3.new(math.cos(ang) * r, 30, math.sin(ang) * r)
				char:PivotTo(CFrame.new(dropPos))
			end
		end)

		if not ok then
			warn("[Ambient] UFOService abduction error: " .. tostring(err))
		end

		-- 6) RESTORE (always).
		cleanup()

		-- 7) Announce.
		fireRemote("abduct", {
			text = ("\240\159\145\190 " .. (player and player.Name or "Someone") .. " was abducted!"),
			color = UFO.GLOW_COLOR,
			duration = 4,
		})
	end)

	return true
end

-- ---------------------------------------------------------------------------
-- Scheduler + triggers
-- ---------------------------------------------------------------------------

local function startScheduler()
	local rng = Random.new()
	task.spawn(function()
		while true do
			local wait = rng:NextNumber(UFO.ABDUCT_INTERVAL_MIN, UFO.ABDUCT_INTERVAL_MAX)
			task.wait(wait)
			if not abducting and pickTarget() then
				UFOService.ForceAbduct()
			end
		end
	end)
end

local function startTriggerWatch()
	workspace:GetAttributeChangedSignal("AmbientTrigger"):Connect(function()
		if workspace:GetAttribute("AmbientTrigger") == "abduct" then
			UFOService.ForceAbduct()
			workspace:SetAttribute("AmbientTrigger", "")
		end
	end)
end

-- ---------------------------------------------------------------------------
-- Start
-- ---------------------------------------------------------------------------

function UFOService.Start()
	if started then
		return
	end
	started = true

	build()

	heartbeatConn = RunService.Heartbeat:Connect(function(dt)
		orbitStep(dt)
	end)

	startScheduler()
	startTriggerWatch()

	print("[Ambient] UFOService online")
end

return UFOService
