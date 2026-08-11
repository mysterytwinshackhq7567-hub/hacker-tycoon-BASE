-- CoreService - THE CORE: a central pulsing neon monolith on the hub dais.
--
-- SERVER ONLY. Built once on Start. Its 12 stacked segments light up (in the
-- tier colors) with aggregate server progress = the highest Core tier any
-- player owns (BuyService.GetServerTopTier), and the apex sphere pulses like a
-- heartbeat. A shared "watch the machine wake up" centerpiece.

local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local modules = ServerScriptService:WaitForChild("HackerTycoon")
local BuyService = require(modules:WaitForChild("BuyService"))
local GeneratorConfig = require(ReplicatedStorage:WaitForChild("HackerTycoon"):WaitForChild("GeneratorConfig"))

local CoreService = {}

local CYAN = Color3.fromRGB(0, 200, 255)
local DIM = Color3.fromRGB(22, 26, 38)
local SEGMENTS = 12

local started = false
local segments = {}
local apex = nil
local apexLight = nil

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

local function getWorld()
	local w = workspace:FindFirstChild("World")
	if not w then
		w = Instance.new("Folder")
		w.Name = "World"
		w.Parent = workspace
	end
	return w
end

local function build()
	local world = getWorld()

	newPart({
		Name = "CoreShaft",
		Size = Vector3.new(6, 90, 6),
		Position = Vector3.new(0, 47, 0),
		Color = Color3.fromRGB(16, 18, 26),
		Material = Enum.Material.Metal,
	}).Parent = world

	for i = 1, SEGMENTS do
		local seg = newPart({
			Name = "CoreSeg" .. i,
			Size = Vector3.new(8, 1.4, 8),
			Position = Vector3.new(0, 8 + (i - 1) * 7, 0),
			Color = DIM,
			Material = Enum.Material.Neon,
			Transparency = 0.75,
		})
		seg.Parent = world
		segments[i] = seg
	end

	apex = newPart({
		Name = "CoreApex",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(11, 11, 11),
		Position = Vector3.new(0, 98, 0),
		Color = CYAN,
		Material = Enum.Material.Neon,
	})
	apexLight = Instance.new("PointLight")
	apexLight.Color = CYAN
	apexLight.Range = 60
	apexLight.Brightness = 6
	apexLight.Shadows = false
	apexLight.Parent = apex
	local pe = Instance.new("ParticleEmitter")
	pe.Color = ColorSequence.new(CYAN)
	pe.Lifetime = NumberRange.new(1, 2)
	pe.Rate = 16
	pe.Speed = NumberRange.new(2, 5)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Size = NumberSequence.new(1.5)
	pe.Transparency = NumberSequence.new(0.4)
	pe.Parent = apex
	apex.Parent = world
end

local function heartbeat()
	local info = TweenInfo.new(1.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
	TweenService:Create(apex, info, { Size = Vector3.new(13, 13, 13) }):Play()
	TweenService:Create(apexLight, info, { Brightness = 11 }):Play()
end

local function updateLoop()
	task.spawn(function()
		while true do
			local top = BuyService.GetServerTopTier()
			for i, seg in ipairs(segments) do
				if i <= top then
					local cfg = GeneratorConfig.Get(i)
					seg.Color = cfg and cfg.color or CYAN
					seg.Transparency = 0.1
				else
					seg.Color = DIM
					seg.Transparency = 0.75
				end
			end
			if apex then
				local cfg = top > 0 and GeneratorConfig.Get(top) or nil
				local col = cfg and cfg.color or CYAN
				apex.Color = col
				if apexLight then
					apexLight.Color = col
				end
			end
			task.wait(1)
		end
	end)
end

function CoreService.Start()
	if started then
		return
	end
	started = true
	build()
	heartbeat()
	updateLoop()
end

return CoreService
