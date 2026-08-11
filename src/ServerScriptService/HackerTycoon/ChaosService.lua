-- ChaosService - the random chaos-event director + runtime AmbientRemote owner.
--
-- SERVER ONLY. Periodically (and on demand) fires one cosmetic world event at a
-- time: a METEOR SHOWER (neon meteors rain onto the hub), a POWER SURGE (all
-- world lights flicker then restore), or a DATA BREACH ALARM (red ColorCorrection
-- pulse + strobing alarm lights + looped siren). It owns the single client channel
-- ReplicatedStorage.AmbientRemote and broadcasts banner reactions to all clients.
-- All numbers/IDs/colors come from ReplicatedStorage.HackerTycoon.AmbientConfig.
-- Server creates/owns/moves every instance; the client only renders reactions.

local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")

local AmbientConfig = require(ReplicatedStorage:WaitForChild("HackerTycoon"):WaitForChild("AmbientConfig"))

local ChaosService = {}

local CHAOS = AmbientConfig.CHAOS
local SFX = AmbientConfig.SFX

local CORE_APEX = Vector3.new(0, 98, 0)
local CORE_BASE = Vector3.new(0, 6, 0)

local started = false
local busy = false
local remote = nil

----------------------------------------------------------------------
-- Self-contained helpers
----------------------------------------------------------------------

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

local function getFX()
	local ambient = getAmbient()
	local fx = ambient:FindFirstChild("FX")
	if not fx then
		fx = Instance.new("Folder")
		fx.Name = "FX"
		fx.Parent = ambient
	end
	return fx
end

local function fireClients(kind, data)
	if remote then
		remote:FireAllClients(kind, data)
	end
end

-- One-shot sound on a temporary anchored part at a world position. Cleans up
-- after the sound finishes (or after a generous fallback delay).
local function playOneShot(soundId, position, volume)
	if not soundId or soundId == "" then
		return
	end
	local host = newPart({
		Name = "SFXHost",
		Size = Vector3.new(1, 1, 1),
		Position = position,
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
	})
	host.Parent = getFX()
	local snd = Instance.new("Sound")
	snd.SoundId = soundId
	snd.Volume = volume or 1
	snd.Parent = host
	snd.Ended:Connect(function()
		if host then
			host:Destroy()
		end
	end)
	snd:Play()
	task.delay(8, function()
		if host and host.Parent then
			host:Destroy()
		end
	end)
end

----------------------------------------------------------------------
-- Weighted random pick
----------------------------------------------------------------------

local function weightedPick(weights)
	local total = 0
	for _, w in pairs(weights) do
		total += w
	end
	if total <= 0 then
		return nil
	end
	local roll = math.random() * total
	for name, w in pairs(weights) do
		roll -= w
		if roll <= 0 then
			return name
		end
	end
	-- numerical fallback: return any key
	for name in pairs(weights) do
		return name
	end
	return nil
end

----------------------------------------------------------------------
-- Event: METEOR SHOWER (cosmetic)
----------------------------------------------------------------------

local function runMeteor()
	local cfg = CHAOS.METEOR
	fireClients("meteor", {
		text = "\u{2604} METEOR SHOWER",
		color = Color3.fromRGB(255, 180, 80),
		duration = cfg.DURATION,
	})

	local count = cfg.COUNT
	local gap = (count > 0) and (cfg.DURATION / count) or cfg.DURATION

	for i = 1, count do
		task.spawn(function()
			local startX = (math.random() * 2 - 1) * cfg.SPREAD
			local startZ = (math.random() * 2 - 1) * cfg.SPREAD
			local startPos = Vector3.new(startX, cfg.START_HEIGHT, startZ)

			local meteor = newPart({
				Name = "Meteor",
				Shape = Enum.PartType.Ball,
				Size = Vector3.new(2.5, 2.5, 2.5),
				Position = startPos,
				Color = Color3.fromRGB(255, 160, 0),
				Material = Enum.Material.Neon,
				CanCollide = false,
				CanQuery = false,
				CanTouch = false,
			})

			-- Trail between two attachments
			local a0 = Instance.new("Attachment")
			a0.Name = "TrailA0"
			a0.Position = Vector3.new(0, 1.2, 0)
			a0.Parent = meteor
			local a1 = Instance.new("Attachment")
			a1.Name = "TrailA1"
			a1.Position = Vector3.new(0, -1.2, 0)
			a1.Parent = meteor
			local trail = Instance.new("Trail")
			trail.Attachment0 = a0
			trail.Attachment1 = a1
			trail.Lifetime = 0.6
			trail.LightEmission = 1
			trail.WidthScale = NumberSequence.new(1, 0)
			trail.Color = ColorSequence.new(Color3.fromRGB(255, 220, 120), Color3.fromRGB(255, 60, 0))
			trail.Transparency = NumberSequence.new(0.1, 1)
			trail.Parent = meteor

			-- Fiery particle emitter (downward-biased)
			local pe = Instance.new("ParticleEmitter")
			pe.Color = ColorSequence.new(Color3.fromRGB(255, 200, 90), Color3.fromRGB(255, 40, 0))
			pe.Lifetime = NumberRange.new(0.3, 0.7)
			pe.Rate = 40
			pe.Speed = NumberRange.new(3, 7)
			pe.SpreadAngle = Vector2.new(25, 25)
			pe.Acceleration = Vector3.new(0, -30, 0)
			pe.Size = NumberSequence.new(1.4, 0)
			pe.Transparency = NumberSequence.new(0.2, 1)
			pe.LightEmission = 1
			pe.Parent = meteor

			meteor.Parent = getFX()

			local fallTime = cfg.FALL_TIME_MIN + math.random() * (cfg.FALL_TIME_MAX - cfg.FALL_TIME_MIN)
			local impactPos = Vector3.new(startX, 1, startZ)
			local tween = TweenService:Create(
				meteor,
				TweenInfo.new(fallTime, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
				{ Position = impactPos }
			)
			tween:Play()
			-- Fallback reaper: guarantee cleanup even if Completed never fires
			-- (interrupted tween, or shutdown between play and completion).
			task.delay(fallTime + 1.5, function()
				if meteor and meteor.Parent then
					meteor:Destroy()
				end
			end)
			tween.Completed:Connect(function()
				if not meteor or not meteor.Parent then
					return
				end
				-- impact burst
				pe.Acceleration = Vector3.new(0, 10, 0)
				pe.SpreadAngle = Vector2.new(180, 180)
				pe:Emit(60)
				trail.Enabled = false

				local flash = Instance.new("PointLight")
				flash.Color = Color3.fromRGB(255, 150, 60)
				flash.Range = 28
				flash.Brightness = 10
				flash.Shadows = false
				flash.Parent = meteor

				playOneShot(SFX.EXPLOSION, impactPos, 1)

				task.delay(0.6, function()
					if meteor and meteor.Parent then
						meteor:Destroy()
					end
				end)
			end)
		end)

		task.wait(gap)
	end
end

----------------------------------------------------------------------
-- Event: POWER SURGE (flicker ALL lights)
----------------------------------------------------------------------

local function collectLights()
	local snapshot = {}
	for _, inst in ipairs(workspace:GetDescendants()) do
		if inst:IsA("PointLight") or inst:IsA("SpotLight") or inst:IsA("SurfaceLight") then
			table.insert(snapshot, { light = inst, enabled = inst.Enabled })
		end
	end
	return snapshot
end

local function runSurge()
	local cfg = CHAOS.SURGE
	fireClients("surge", {
		text = "\u{26A1} POWER SURGE",
		color = Color3.fromRGB(120, 200, 255),
		duration = cfg.DURATION,
	})

	local snapshot = collectLights()
	local baseBrightness = Lighting.Brightness

	-- Guarded body so we ALWAYS restore.
	local ok, err = pcall(function()
		local elapsed = 0
		local nextZap = 0

		while elapsed < cfg.DURATION do
			-- randomly toggle a slice of the lights
			for _, entry in ipairs(snapshot) do
				local light = entry.light
				if light and light.Parent then
					if math.random() < 0.5 then
						light.Enabled = not light.Enabled
					end
				end
			end

			-- occasional brightness dip
			if math.random() < 0.4 then
				Lighting.Brightness = baseBrightness * (0.2 + math.random() * 0.3)
			else
				Lighting.Brightness = baseBrightness
			end

			-- a couple of zaps over the duration
			if elapsed >= nextZap then
				playOneShot(SFX.ZAP, CORE_APEX, 1)
				nextZap = elapsed + (cfg.DURATION / 3)
			end

			local flicker = cfg.FLICKER_MIN + math.random() * (cfg.FLICKER_MAX - cfg.FLICKER_MIN)
			task.wait(flicker)
			elapsed += flicker
		end
	end)

	-- Restore everything (guaranteed).
	for _, entry in ipairs(snapshot) do
		local light = entry.light
		if light and light.Parent then
			light.Enabled = entry.enabled
		end
	end
	Lighting.Brightness = baseBrightness

	if not ok then
		warn("[Ambient] ChaosService surge error: " .. tostring(err))
	end
end

----------------------------------------------------------------------
-- Event: DATA BREACH ALARM
----------------------------------------------------------------------

local function getBreachCC()
	local cc = Lighting:FindFirstChild("AmbientBreachCC")
	if not cc then
		cc = Instance.new("ColorCorrectionEffect")
		cc.Name = "AmbientBreachCC"
		cc.Enabled = true
		cc.TintColor = Color3.fromRGB(255, 255, 255)
		cc.Saturation = 0
		cc.Parent = Lighting
	end
	return cc
end

local function runBreach()
	local cfg = CHAOS.BREACH
	fireClients("breach_start", {
		text = "\u{26A0} DATA BREACH DETECTED",
		color = cfg.TINT,
	})

	local fx = getFX()
	local cc = getBreachCC()
	local created = {}

	-- looped alarm siren on a temp part at the core base
	local alarmHost = newPart({
		Name = "AlarmSFXHost",
		Size = Vector3.new(1, 1, 1),
		Position = CORE_BASE,
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
	})
	alarmHost.Parent = fx
	local alarm = Instance.new("Sound")
	alarm.SoundId = SFX.ALARM
	alarm.Looped = true
	alarm.Volume = 1
	alarm.Parent = alarmHost
	alarm:Play()

	-- strobing red alarm lights ringing the core base
	local alarmLights = {}
	local ringCount = 6
	for i = 1, ringCount do
		local ang = math.rad((i - 1) * (360 / ringCount))
		local r = 14
		local pos = CORE_BASE + Vector3.new(math.cos(ang) * r, 4, math.sin(ang) * r)
		local part = newPart({
			Name = "AlarmLight",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(2, 2, 2),
			Position = pos,
			Color = cfg.TINT,
			Material = Enum.Material.Neon,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
		})
		local pl = Instance.new("PointLight")
		pl.Color = cfg.TINT
		pl.Range = 26
		pl.Brightness = 8
		pl.Shadows = false
		pl.Parent = part
		part.Parent = fx
		table.insert(created, part)
		table.insert(alarmLights, { part = part, light = pl })
	end

	-- world banner on the core apex
	local bannerHost = newPart({
		Name = "BreachBannerHost",
		Size = Vector3.new(1, 1, 1),
		Position = CORE_APEX + Vector3.new(0, 10, 0),
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
	})
	bannerHost.Parent = fx
	table.insert(created, bannerHost)
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "BreachBanner"
	billboard.Size = UDim2.new(0, 360, 0, 90)
	billboard.AlwaysOnTop = true
	billboard.LightInfluence = 0
	billboard.Adornee = bannerHost
	billboard.Parent = bannerHost
	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, 0, 1, 0)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.Text = "\u{26A0} DATA BREACH"
	label.TextColor3 = cfg.TINT
	label.TextStrokeTransparency = 0.3
	label.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
	label.Parent = billboard

	-- pulse the color correction toward the breach tint + desaturate
	local pulseInfo = TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
	local pulse = TweenService:Create(cc, pulseInfo, {
		TintColor = cfg.TINT,
		Saturation = -0.6,
	})
	pulse:Play()

	local ok, err = pcall(function()
		local elapsed = 0
		local strobeOn = true
		while elapsed < cfg.DURATION do
			strobeOn = not strobeOn
			for _, entry in ipairs(alarmLights) do
				local part = entry.part
				local light = entry.light
				if part and part.Parent then
					part.Transparency = strobeOn and 0 or 0.7
					if light then
						light.Enabled = strobeOn
					end
				end
			end
			task.wait(0.35)
			elapsed += 0.35
		end
	end)

	-- cleanup (guaranteed)
	pulse:Cancel()
	-- tween the CC back to neutral then remove
	local resetTween = TweenService:Create(
		cc,
		TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.Out),
		{ TintColor = Color3.fromRGB(255, 255, 255), Saturation = 0 }
	)
	resetTween:Play()
	resetTween.Completed:Connect(function()
		if cc and cc.Parent then
			cc:Destroy()
		end
	end)

	if alarm then
		alarm:Stop()
	end
	if alarmHost and alarmHost.Parent then
		alarmHost:Destroy()
	end
	for _, inst in ipairs(created) do
		if inst and inst.Parent then
			inst:Destroy()
		end
	end

	fireClients("breach_end", {})

	if not ok then
		warn("[Ambient] ChaosService breach error: " .. tostring(err))
	end
end

----------------------------------------------------------------------
-- Event dispatch
----------------------------------------------------------------------

local EVENTS = {
	meteor = runMeteor,
	surge = runSurge,
	breach = runBreach,
}

function ChaosService.ForceEvent(name)
	local fn = EVENTS[name]
	if not fn then
		return false
	end
	if busy then
		return false
	end
	busy = true
	local ok, err = pcall(fn)
	busy = false
	if not ok then
		warn("[Ambient] ChaosService event '" .. tostring(name) .. "' error: " .. tostring(err))
	end
	return ok
end

----------------------------------------------------------------------
-- Scheduler
----------------------------------------------------------------------

local function scheduler()
	task.spawn(function()
		while true do
			local wait = CHAOS.INTERVAL_MIN + math.random() * (CHAOS.INTERVAL_MAX - CHAOS.INTERVAL_MIN)
			task.wait(wait)
			if not busy then
				local pick = weightedPick(CHAOS.WEIGHTS)
				if pick then
					ChaosService.ForceEvent(pick)
				end
			end
		end
	end)
end

----------------------------------------------------------------------
-- Attribute trigger seam
----------------------------------------------------------------------

local function onTrigger()
	local value = workspace:GetAttribute("AmbientTrigger")
	if value == "meteor" or value == "surge" or value == "breach" then
		ChaosService.ForceEvent(value)
		workspace:SetAttribute("AmbientTrigger", "")
	end
end

----------------------------------------------------------------------
-- Start (idempotent)
----------------------------------------------------------------------

function ChaosService.Start()
	if started then
		return
	end
	started = true

	remote = ReplicatedStorage:FindFirstChild("AmbientRemote")
	if not remote then
		remote = Instance.new("RemoteEvent")
		remote.Name = "AmbientRemote"
		remote.Parent = ReplicatedStorage
	end

	workspace:GetAttributeChangedSignal("AmbientTrigger"):Connect(onTrigger)

	scheduler()

	print("[Ambient] ChaosService online")
end

return ChaosService
