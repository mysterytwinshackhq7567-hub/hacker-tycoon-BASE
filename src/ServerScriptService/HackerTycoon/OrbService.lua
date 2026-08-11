-- OrbService - the 1,000,000-Bit win orb inside the UNMARKED building.
--
-- SERVER ONLY. Builds a glowing gold/white Neon ball with a collect prompt at
-- InteriorConfig.OrbPosition(). On collect it grants ORB_BITS via PlayerEconomy
-- and tells MainframeService to begin the reset countdown (Crack). Respawn()
-- re-arms the orb for the next round after the economy reset.
--
-- Server-authoritative: the orb, light, particles, billboard and prompt are all
-- server-created instances; clients only render them. Cross-module requires
-- (PlayerEconomy, MainframeService) are LAZY (inside functions) to avoid cycles.

local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ProximityPromptService = game:GetService("ProximityPromptService")

local modules = ServerScriptService:WaitForChild("HackerTycoon")
local InteriorConfig = require(ReplicatedStorage:WaitForChild("HackerTycoon"):WaitForChild("InteriorConfig"))

local OrbService = {}

local started = false
local claimed = false
local orb = nil           -- the MainframeOrb Part
local prompt = nil        -- its ProximityPrompt
local basePos = nil       -- spawn position (orb hovers/bobs around this)
local spinConn = nil      -- Heartbeat connection for spin+bob

local ORB_SIZE = 4

----------------------------------------------------------------------
-- Geometry helper
----------------------------------------------------------------------
local function newPart(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props or {}) do
		p[k] = v
	end
	return p
end

local function getMainframeFolder()
	local folder = workspace:FindFirstChild("Mainframe")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "Mainframe"
		folder.Parent = workspace
	end
	return folder
end

----------------------------------------------------------------------
-- Build the orb + adornments at the current basePos
----------------------------------------------------------------------
local function buildOrb()
	local folder = getMainframeFolder()
	basePos = InteriorConfig.OrbPosition()

	orb = newPart({
		Name = "MainframeOrb",
		Shape = Enum.PartType.Ball,
		Material = Enum.Material.Neon,
		Color = InteriorConfig.GOLD,
		Size = Vector3.new(ORB_SIZE, ORB_SIZE, ORB_SIZE),
		CFrame = CFrame.new(basePos),
		Transparency = 0,
	})
	orb.Parent = folder

	local light = Instance.new("PointLight")
	light.Color = InteriorConfig.GOLD
	light.Brightness = 6
	light.Range = 26
	light.Parent = orb

	local emitter = Instance.new("ParticleEmitter")
	emitter.Color = ColorSequence.new(InteriorConfig.GOLD, Color3.fromRGB(255, 255, 255))
	emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	emitter.Rate = 24
	emitter.Lifetime = NumberRange.new(1.2, 2.0)
	emitter.Speed = NumberRange.new(3, 6)
	emitter.SpreadAngle = Vector2.new(20, 20)
	emitter.Acceleration = Vector3.new(0, 6, 0)
	emitter.Size = NumberSequence.new(0.6)
	emitter.LightEmission = 1
	emitter.Parent = orb

	-- NO floating label/billboard above the orb. The UNMARKED building must carry
	-- ZERO identifying markers - it is found ONLY by exploring into the hidden room,
	-- never flagged by a through-wall beacon. The collect prompt below is the sole
	-- UI, and it requires direct line of sight so it cannot bleed through the walls.
	prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "COLLECT"
	prompt.ObjectText = "1,000,000 BITS"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = 1.0
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = true
	prompt.Enabled = true
	prompt.Parent = orb
end

----------------------------------------------------------------------
-- Gentle spin + bob (server-side, guarded against destruction)
----------------------------------------------------------------------
local function startSpin()
	if spinConn then
		spinConn:Disconnect()
		spinConn = nil
	end
	local t = 0
	spinConn = RunService.Heartbeat:Connect(function(dt)
		if not orb or not orb.Parent then
			if spinConn then
				spinConn:Disconnect()
				spinConn = nil
			end
			return
		end
		if claimed or not basePos then
			return
		end
		t += dt
		local bob = math.sin(t * 1.5) * 0.6
		orb.CFrame = CFrame.new(basePos + Vector3.new(0, bob, 0)) * CFrame.Angles(0, t * 1.2, 0)
	end)
end

----------------------------------------------------------------------
-- Hide / show
----------------------------------------------------------------------
local function hideOrb()
	if orb and orb.Parent then
		orb.Transparency = 1
		local light = orb:FindFirstChildOfClass("PointLight")
		if light then
			light.Enabled = false
		end
		local emitter = orb:FindFirstChildOfClass("ParticleEmitter")
		if emitter then
			emitter.Enabled = false
		end
	end
	if prompt then
		prompt.Enabled = false
	end
end

local function showOrb()
	if not orb or not orb.Parent then
		buildOrb()
	else
		basePos = InteriorConfig.OrbPosition()
		orb.Transparency = 0
		orb.CFrame = CFrame.new(basePos)
		local light = orb:FindFirstChildOfClass("PointLight")
		if light then
			light.Enabled = true
		end
		local emitter = orb:FindFirstChildOfClass("ParticleEmitter")
		if emitter then
			emitter.Enabled = true
		end
	end
	if prompt then
		prompt.Enabled = true
	end
end

----------------------------------------------------------------------
-- Collect handler
----------------------------------------------------------------------
local function onPromptTriggered(triggered, player)
	if triggered ~= prompt then
		return
	end
	if not orb or triggered.Parent ~= orb then
		return
	end
	if claimed then
		return
	end
	if not player then
		return
	end

	claimed = true
	hideOrb()

	-- Grant the prize (lazy require to avoid a cycle).
	local okEcon, PlayerEconomy = pcall(function()
		return require(modules:WaitForChild("PlayerEconomy"))
	end)
	if okEcon and PlayerEconomy then
		PlayerEconomy.AddBits(player, InteriorConfig.ORB_BITS)
	end

	-- Kick off the endgame countdown (lazy require to avoid a cycle).
	local okMf, MainframeService = pcall(function()
		return require(modules:WaitForChild("MainframeService"))
	end)
	if okMf and MainframeService and MainframeService.Crack then
		MainframeService.Crack(player)
	end
end

----------------------------------------------------------------------
-- Public API
----------------------------------------------------------------------
function OrbService.Respawn()
	claimed = false
	showOrb()
	if not spinConn then
		startSpin()
	end
end

function OrbService.Start()
	if started then
		return
	end
	started = true

	claimed = false
	buildOrb()
	startSpin()

	ProximityPromptService.PromptTriggered:Connect(onPromptTriggered)

	print("[Mainframe] OrbService online")
end

return OrbService
