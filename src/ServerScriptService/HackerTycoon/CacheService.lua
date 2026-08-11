-- CacheService - per-player Cache of UNCOLLECTED Bits + the Collect loop.
--
-- SERVER ONLY. Income now accrues into a per-player Cache (uncollected). The player
-- banks it into their spendable balance at the Collect pad on their plot (hold E).
-- Getting caught by a zombie/dino drops a fraction of the Cache (the only Bits at
-- risk). The spendable balance (PlayerEconomy), buying, ranks, DataStore and the
-- endgame are all UNTOUCHED - only the income destination changed (IncomeService
-- now calls AddToCache instead of PlayerEconomy.AddBits).

local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")

local modules = ServerScriptService:WaitForChild("HackerTycoon")
local PlayerEconomy = require(modules:WaitForChild("PlayerEconomy"))
local shared = ReplicatedStorage:WaitForChild("HackerTycoon")
local Format = require(shared:WaitForChild("Format"))

local CacheService = {}

local GREEN = Color3.fromRGB(0, 255, 120)

local started = false
local cache = {}      -- userId -> uncollected Bits (number)
local prompts = {}    -- ProximityPrompt -> Player (collect prompts, owner-gated)
local displays = {}   -- userId -> { label = TextLabel }

local function newPart(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props) do
		p[k] = v
	end
	return p
end

local function cacheText(amt)
	return "CACHE: " .. Format.Short(amt) .. "\nhold E to COLLECT"
end

local function updateDisplay(player)
	local d = displays[player.UserId]
	if d and d.label and d.label.Parent then
		d.label.Text = cacheText(cache[player.UserId] or 0)
	end
end

function CacheService.AddToCache(player, amount)
	if not amount or amount <= 0 then
		return
	end
	local id = player.UserId
	cache[id] = (cache[id] or 0) + amount
end

function CacheService.GetCache(player)
	return cache[player.UserId] or 0
end

function CacheService.Collect(player)
	local id = player.UserId
	local amt = cache[id] or 0
	if amt <= 0 then
		return 0
	end
	cache[id] = 0
	PlayerEconomy.AddBits(player, amt)
	updateDisplay(player)
	return amt
end

-- Remove `frac` (0..1) of the player's uncollected Bits. Returns the amount lost.
function CacheService.DropFraction(player, frac)
	local id = player.UserId
	local amt = cache[id] or 0
	local lost = math.floor(amt * frac)
	if lost <= 0 then
		return 0
	end
	cache[id] = amt - lost
	updateDisplay(player)
	return lost
end

function CacheService.Setup(player)
	local id = player.UserId
	cache[id] = cache[id] or 0

	local plotsFolder = workspace:FindFirstChild("Plots")
	local plotModel = plotsFolder and plotsFolder:FindFirstChild("Plot_" .. id)
	local floor = plotModel and plotModel:FindFirstChild("Floor")
	if not floor then
		return
	end

	-- Collect pad, parented INTO the plot model so PlotBuilder.Remove cleans it up.
	local pad = newPart({
		Name = "CollectPad",
		Size = Vector3.new(5, 1, 5),
		CFrame = floor.CFrame * CFrame.new(8, 1, 14),
		Color = GREEN,
		Material = Enum.Material.Neon,
		Transparency = 0.2,
		Parent = plotModel,
	})

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Collect"
	prompt.ObjectText = "CACHE"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = 0.3
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = pad

	local bb = Instance.new("BillboardGui")
	bb.Name = "CacheLabel"
	bb.Size = UDim2.fromScale(7, 2.4)
	bb.StudsOffsetWorldSpace = Vector3.new(0, 3, 0)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 120
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.Code
	label.TextColor3 = GREEN
	label.TextStrokeTransparency = 0.4
	label.TextScaled = true
	label.Text = cacheText(cache[id] or 0)
	label.Parent = bb
	bb.Parent = pad

	prompts[prompt] = player
	displays[id] = { label = label, pad = pad }
end

function CacheService.Cleanup(player)
	local id = player.UserId
	for prompt, owner in pairs(prompts) do
		if owner == player then
			prompts[prompt] = nil
		end
	end
	displays[id] = nil
	cache[id] = nil
end

function CacheService.Start()
	if started then
		return
	end
	started = true

	ProximityPromptService.PromptTriggered:Connect(function(prompt, player)
		if prompts[prompt] == player then
			CacheService.Collect(player)
		end
	end)

	-- Live refresh of the on-plot Cache readouts.
	task.spawn(function()
		while true do
			task.wait(1)
			for _, pl in ipairs(Players:GetPlayers()) do
				updateDisplay(pl)
			end
		end
	end)

	print("[Economy] CacheService online (uncollected Bits + Collect)")
end

return CacheService
