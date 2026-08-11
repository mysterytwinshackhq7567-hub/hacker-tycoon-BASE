-- ProgressionService - lifetime-Bits tracking, rank nameplates, ROOT gold trim.
--
-- SERVER ONLY. Session 5A. Non-invasive progression layer: it never modifies
-- PlayerEconomy or IncomeService. Instead it polls each player's authoritative
-- balance and accumulates only the INCREASES into a per-player "lifetime" total
-- (so spending Cores and the Mainframe reset-to-0 never reduce lifetime, while
-- the orb's +1,000,000 is captured). Lifetime drives:
--   * the rank label (InteriorConfig.RankFor) shown on a BillboardGui over the head,
--   * ROOT ACCESS gold plot trim (recoloring the plot's "Trim"/"Post" parts).
-- Lifetime persists in its OWN DataStore (InteriorConfig.LIFETIME_STORE), keyed by
-- userId; every DataStore call is pcall-wrapped and degrades gracefully when the
-- place is unpublished (mirrors DataService). The speedrunner tag is read live from
-- MainframeService.GetCurrentSpeedrunner() via a LAZY require (no require cycle).

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local modules = ServerScriptService:WaitForChild("HackerTycoon")
local InteriorConfig = require(ReplicatedStorage:WaitForChild("HackerTycoon"):WaitForChild("InteriorConfig"))
local PlayerEconomy = require(modules:WaitForChild("PlayerEconomy"))

local ProgressionService = {}

local POLL_INTERVAL = 2
local AUTOSAVE = 60

local started = false

-- userId -> { lifetime = number, lastBits = number, plate = BillboardGui?,
--             lastLabel = string?, lastSpeedrunner = boolean? }
local data = {}

----------------------------------------------------------------------
-- DataStore (lazy + graceful degrade; OWN store, never DataService's)
----------------------------------------------------------------------
local store = nil
local storeResolved = false
local storeWarned = false

local function getStore()
	if storeResolved then
		return store
	end
	storeResolved = true
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(InteriorConfig.LIFETIME_STORE)
	end)
	if ok then
		store = result
	else
		store = nil
		if not storeWarned then
			storeWarned = true
			warn("[Mainframe] Lifetime DataStore unavailable - publish the place + enable Studio API access to persist. (" .. tostring(result) .. ")")
		end
	end
	return store
end

local function loadLifetime(userId)
	local s = getStore()
	if not s then
		return 0
	end
	local ok, value = pcall(function()
		return s:GetAsync(tostring(userId))
	end)
	if not ok then
		warn("[Mainframe] lifetime load failed for " .. tostring(userId) .. ": " .. tostring(value))
		return 0
	end
	if type(value) == "number" then
		return value
	end
	return 0
end

local function saveLifetime(userId)
	local d = data[userId]
	if not d then
		return
	end
	local s = getStore()
	if not s then
		return
	end
	local lifetime = d.lifetime
	local ok, err = pcall(function()
		s:SetAsync(tostring(userId), lifetime)
	end)
	if not ok then
		warn("[Mainframe] lifetime save failed for " .. tostring(userId) .. ": " .. tostring(err))
	end
end

----------------------------------------------------------------------
-- Cross-module (LAZY) - read the current speedrunner from MainframeService.
----------------------------------------------------------------------
local function currentSpeedrunner()
	local mod = modules:FindFirstChild("MainframeService")
	if not mod then
		return nil
	end
	local ok, svc = pcall(require, mod)
	if not ok or type(svc) ~= "table" then
		return nil
	end
	local getter = svc.GetCurrentSpeedrunner
	if type(getter) ~= "function" then
		return nil
	end
	local ok2, who = pcall(getter)
	if not ok2 then
		return nil
	end
	return who
end

----------------------------------------------------------------------
-- Rank nameplate
----------------------------------------------------------------------
local function buildPlate(head, rank, isSpeedrunner)
	local plate = Instance.new("BillboardGui")
	plate.Name = "RankPlate"
	plate.Size = UDim2.fromScale(8, 2)
	plate.StudsOffsetWorldSpace = Vector3.new(0, 3.2, 0)
	plate.AlwaysOnTop = true
	plate.MaxDistance = 250

	local label = Instance.new("TextLabel")
	label.Name = "Rank"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.Code
	label.TextScaled = true
	label.TextStrokeTransparency = 0.3
	label.RichText = true
	label.Parent = plate

	plate.Adornee = head
	plate.Parent = head
	return plate
end

local function plateText(rank, isSpeedrunner)
	local line = rank.label
	if isSpeedrunner then
		line = line .. "\n" .. InteriorConfig.SPEEDRUNNER_TAG
	end
	return line
end

-- (Re)create the plate on the current Head. Safe if head is missing.
local function ensurePlate(player)
	local d = data[player.UserId]
	if not d then
		return
	end
	local char = player.Character
	if not char then
		return
	end
	local head = char:FindFirstChild("Head")
	if not head then
		return
	end

	local rank = InteriorConfig.RankFor(d.lifetime)
	local isSpeedrunner = (currentSpeedrunner() == player)

	-- If a plate already exists on this head, keep it; otherwise (re)build.
	local plate = d.plate
	if not plate or plate.Parent ~= head or not plate:IsDescendantOf(game) then
		if plate then
			plate:Destroy()
		end
		plate = buildPlate(head, rank, isSpeedrunner)
		d.plate = plate
		d.lastLabel = nil
		d.lastSpeedrunner = nil
	end

	-- Update text/color only when something changed.
	if d.lastLabel ~= rank.label or d.lastSpeedrunner ~= isSpeedrunner then
		local label = plate:FindFirstChild("Rank")
		if label and label:IsA("TextLabel") then
			label.Text = plateText(rank, isSpeedrunner)
			label.TextColor3 = rank.color
			if rank.gold then
				label.TextColor3 = InteriorConfig.GOLD
				label.Font = Enum.Font.GothamBold
				label.TextStrokeTransparency = 0
			else
				label.Font = Enum.Font.Code
				label.TextStrokeTransparency = 0.3
			end
		end
		d.lastLabel = rank.label
		d.lastSpeedrunner = isSpeedrunner
	end
end

----------------------------------------------------------------------
-- ROOT ACCESS gold plot trim
----------------------------------------------------------------------
local function applyGoldTrim(player)
	local plotsFolder = workspace:FindFirstChild("Plots")
	if not plotsFolder then
		return
	end
	local model = plotsFolder:FindFirstChild("Plot_" .. player.UserId)
	if not model then
		return
	end
	for _, desc in ipairs(model:GetDescendants()) do
		if desc:IsA("BasePart") and (desc.Name == "Trim" or desc.Name == "Post") then
			if desc.Color ~= InteriorConfig.GOLD then
				desc.Color = InteriorConfig.GOLD
			end
		end
	end
end

----------------------------------------------------------------------
-- Neon glow accessories (collar + wristbands + anklebands), rank-colored.
-- Welded to the character on spawn so every player is visible in the dark world;
-- the color tracks the rank tier (pale SCRIPT KIDDIE -> gold ROOT ACCESS) and is
-- refreshed in the poll loop when a player ranks up.
----------------------------------------------------------------------
local GLOW_THICK = 0.45

local function firstPart(character, names)
	for _, n in ipairs(names) do
		local p = character:FindFirstChild(n)
		if p and p:IsA("BasePart") then
			return p
		end
	end
	return nil
end

-- A thin neon ring (Cylinder) wrapped around a limb/neck, welded so it follows the
-- body. yOff slides it along the limb's long axis; pad sets how far it juts out
-- past the limb so it reads as a band and throws light. Massless + non-colliding
-- so it never affects the character's physics.
local function makeBand(character, host, name, color, yOff, pad)
	local diam = math.max(host.Size.X, host.Size.Z) + (pad or 0.35)
	local band = Instance.new("Part")
	band.Name = name
	band.Shape = Enum.PartType.Cylinder
	band.Material = Enum.Material.Neon
	band.Color = color
	band.Size = Vector3.new(GLOW_THICK, diam, diam)
	band.CanCollide = false
	band.CastShadow = false
	band.Massless = true
	band.CFrame = host.CFrame * CFrame.new(0, yOff, 0) * CFrame.Angles(0, 0, math.rad(90))
	local pl = Instance.new("PointLight")
	pl.Name = "Glow"
	pl.Color = color
	pl.Brightness = 3
	pl.Range = 9
	pl.Shadows = false
	pl.Parent = band
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = host
	weld.Part1 = band
	weld.Parent = band
	band.Parent = character
	return band
end

local function recolorGlow(d, color)
	if not d.glowParts then
		return
	end
	for _, band in ipairs(d.glowParts) do
		if band and band.Parent then
			band.Color = color
			local pl = band:FindFirstChildOfClass("PointLight")
			if pl then
				pl.Color = color
			end
		end
	end
	d.lastGlowColor = color
end

-- (Re)build the welded glow set on the player's current character. Idempotent:
-- drops any prior set first (respawn / re-entry), then welds a fresh one.
local function applyGlow(player)
	local d = data[player.UserId]
	if not d then
		return
	end
	local char = player.Character
	if not char then
		return
	end
	if d.glowParts then
		for _, band in ipairs(d.glowParts) do
			if band and band.Parent then
				band:Destroy()
			end
		end
	end
	d.glowParts = {}

	local color = InteriorConfig.RankFor(d.lifetime).color
	local parts = {}

	local head = char:FindFirstChild("Head")
	if head and head:IsA("BasePart") then
		parts[#parts + 1] = makeBand(char, head, "GlowCollar", color, -head.Size.Y / 2 - 0.15, 0.2)
	end
	local wristL = firstPart(char, { "LeftLowerArm", "Left Arm" })
	if wristL then
		parts[#parts + 1] = makeBand(char, wristL, "GlowWristL", color, -wristL.Size.Y / 2 + 0.35, 0.35)
	end
	local wristR = firstPart(char, { "RightLowerArm", "Right Arm" })
	if wristR then
		parts[#parts + 1] = makeBand(char, wristR, "GlowWristR", color, -wristR.Size.Y / 2 + 0.35, 0.35)
	end
	local ankleL = firstPart(char, { "LeftLowerLeg", "Left Leg" })
	if ankleL then
		parts[#parts + 1] = makeBand(char, ankleL, "GlowAnkleL", color, -ankleL.Size.Y / 2 + 0.4, 0.35)
	end
	local ankleR = firstPart(char, { "RightLowerLeg", "Right Leg" })
	if ankleR then
		parts[#parts + 1] = makeBand(char, ankleR, "GlowAnkleR", color, -ankleR.Size.Y / 2 + 0.4, 0.35)
	end

	d.glowParts = parts
	d.lastGlowColor = color
end

----------------------------------------------------------------------
-- Player lifecycle
----------------------------------------------------------------------
local function onCharacterAdded(player)
	-- The Head is a fresh instance on respawn; rebuild the plate + glow against it.
	task.spawn(function()
		local char = player.Character
		if char then
			char:WaitForChild("Head", 10)
			char:WaitForChild("HumanoidRootPart", 5)
		end
		ensurePlate(player)
		applyGlow(player)
	end)
end

local function setupPlayer(player)
	if data[player.UserId] then
		return
	end
	local lifetime = loadLifetime(player.UserId)
	data[player.UserId] = {
		lifetime = lifetime,
		lastBits = PlayerEconomy.GetBits(player),
		plate = nil,
		lastLabel = nil,
		lastSpeedrunner = nil,
	}

	player.CharacterAdded:Connect(function()
		onCharacterAdded(player)
	end)
	if player.Character then
		onCharacterAdded(player)
	end
end

local function teardownPlayer(player)
	saveLifetime(player.UserId)
	local d = data[player.UserId]
	if d and d.plate then
		d.plate:Destroy()
	end
	data[player.UserId] = nil
end

----------------------------------------------------------------------
-- Poll loop: accrue lifetime, keep plates fresh, re-apply gold trim.
----------------------------------------------------------------------
local function pollOnce()
	for _, player in ipairs(Players:GetPlayers()) do
		local d = data[player.UserId]
		if d then
			local cur = PlayerEconomy.GetBits(player)
			if cur > d.lastBits then
				d.lifetime = d.lifetime + (cur - d.lastBits)
			end
			d.lastBits = cur

			ensurePlate(player)

			local rank = InteriorConfig.RankFor(d.lifetime)
			if rank.gold then
				applyGoldTrim(player)
			end
			if d.glowParts and d.lastGlowColor ~= rank.color then
				recolorGlow(d, rank.color)
			end
		end
	end
end

----------------------------------------------------------------------
-- Public read accessor (lifetime), for any other 5A module that wants it.
----------------------------------------------------------------------
function ProgressionService.GetLifetime(player)
	local d = data[player.UserId]
	return d and d.lifetime or 0
end

function ProgressionService.Start()
	if started then
		return
	end
	started = true

	Players.PlayerAdded:Connect(setupPlayer)
	Players.PlayerRemoving:Connect(teardownPlayer)
	for _, player in ipairs(Players:GetPlayers()) do
		setupPlayer(player)
	end

	-- Poll loop (lifetime accrual + plates + gold trim).
	task.spawn(function()
		while true do
			task.wait(POLL_INTERVAL)
			local ok, err = pcall(pollOnce)
			if not ok then
				warn("[Mainframe] ProgressionService poll error: " .. tostring(err))
			end
		end
	end)

	-- Autosave loop.
	task.spawn(function()
		while true do
			task.wait(AUTOSAVE)
			for _, player in ipairs(Players:GetPlayers()) do
				saveLifetime(player.UserId)
			end
		end
	end)

	game:BindToClose(function()
		for _, player in ipairs(Players:GetPlayers()) do
			saveLifetime(player.UserId)
		end
		task.wait(1)
	end)

	print("[Mainframe] ProgressionService online")
end

return ProgressionService
