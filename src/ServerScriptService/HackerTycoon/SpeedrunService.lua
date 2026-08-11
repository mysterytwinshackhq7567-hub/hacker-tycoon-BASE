-- SpeedrunService - the Nexus speedrun board (top-3 fastest crack times).
--
-- SERVER ONLY (Session 5A). Builds a neon spire + BillboardGui in the plaza at
-- InteriorConfig.SPEEDRUN_BOARD_POS and, on a slow loop, renders the top crack
-- times reported by MainframeService.GetTopTimes() as "1. NAME  M:SS" lines.
--
-- It does NOT own the speedrun data or DataStore - MainframeService is the source
-- of truth; this module only displays it. The cross-require to MainframeService is
-- LAZY (inside the loop body) to avoid a require cycle, and is guarded so the board
-- renders a placeholder until MainframeService is online.

local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local modules = ServerScriptService:WaitForChild("HackerTycoon")
local InteriorConfig = require(ReplicatedStorage:WaitForChild("HackerTycoon"):WaitForChild("InteriorConfig"))

local SpeedrunService = {}

local TICK = 3
local CYAN = Color3.fromRGB(0, 230, 255)

local started = false
local boardLabel = nil  -- TextLabel reference once the board exists

----------------------------------------------------------------------
-- Geometry helper
----------------------------------------------------------------------
local function newPart(props)
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CastShadow = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Material = Enum.Material.Neon
	for k, v in pairs(props or {}) do
		part[k] = v
	end
	return part
end

-- Format a duration in seconds as "M:SS".
local function fmtTime(seconds)
	seconds = math.max(0, math.floor(tonumber(seconds) or 0))
	local m = math.floor(seconds / 60)
	local s = seconds % 60
	return string.format("%d:%02d", m, s)
end

----------------------------------------------------------------------
-- Build the board (idempotent - reuses any existing instances)
----------------------------------------------------------------------
local function getMainframeFolder()
	local folder = workspace:FindFirstChild("Mainframe")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "Mainframe"
		folder.Parent = workspace
	end
	return folder
end

local function buildBoard()
	local folder = getMainframeFolder()
	local pos = InteriorConfig.SPEEDRUN_BOARD_POS

	local existing = folder:FindFirstChild("SpeedrunBoard")
	if existing then
		local gui = existing:FindFirstChildWhichIsA("BillboardGui")
		if gui then
			local lbl = gui:FindFirstChildWhichIsA("TextLabel")
			if lbl then
				boardLabel = lbl
				return
			end
		end
	end

	-- Tall thin neon post.
	local post = newPart({
		Name = "SpeedrunBoard",
		Size = Vector3.new(1.4, 16, 1.4),
		Position = pos,
		Color = CYAN,
		Material = Enum.Material.Neon,
	})
	post.Parent = folder

	-- A glowing cap at the top of the spire, where the panel floats.
	local cap = newPart({
		Name = "Cap",
		Size = Vector3.new(2.4, 1, 2.4),
		Position = pos + Vector3.new(0, 8.5, 0),
		Color = InteriorConfig.GOLD,
		Material = Enum.Material.Neon,
	})
	cap.Parent = post

	-- Floating dark panel.
	local gui = Instance.new("BillboardGui")
	gui.Name = "BoardGui"
	gui.Adornee = cap
	gui.Size = UDim2.new(0, 320, 0, 200)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 6, 0)
	gui.AlwaysOnTop = false
	gui.MaxDistance = 250
	gui.LightInfluence = 0
	gui.Parent = post

	local panel = Instance.new("Frame")
	panel.Name = "Panel"
	panel.Size = UDim2.new(1, 0, 1, 0)
	panel.BackgroundColor3 = InteriorConfig.DARK
	panel.BackgroundTransparency = 0.1
	panel.BorderSizePixel = 0
	panel.Parent = gui

	local stroke = Instance.new("UIStroke")
	stroke.Color = CYAN
	stroke.Thickness = 2
	stroke.Transparency = 0.2
	stroke.Parent = panel

	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.Size = UDim2.new(1, -12, 0, 44)
	title.Position = UDim2.new(0, 6, 0, 6)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.Code
	title.TextColor3 = InteriorConfig.GOLD
	title.TextScaled = false
	title.TextSize = 16
	title.TextWrapped = true
	title.TextXAlignment = Enum.TextXAlignment.Center
	title.TextYAlignment = Enum.TextYAlignment.Center
	title.Text = "FASTEST CRACKS // THE MAINFRAME"
	title.Parent = panel

	local body = Instance.new("TextLabel")
	body.Name = "Body"
	body.Size = UDim2.new(1, -12, 1, -56)
	body.Position = UDim2.new(0, 6, 0, 50)
	body.BackgroundTransparency = 1
	body.Font = Enum.Font.Code
	body.TextColor3 = CYAN
	body.TextScaled = false
	body.TextSize = 18
	body.TextWrapped = true
	body.TextXAlignment = Enum.TextXAlignment.Left
	body.TextYAlignment = Enum.TextYAlignment.Top
	body.Text = "(no cracks yet - somebody find the orb)"
	body.Parent = panel

	boardLabel = body
end

----------------------------------------------------------------------
-- Refresh from MainframeService (lazy require, guarded)
----------------------------------------------------------------------
local function getTopTimes()
	local ok, MainframeService = pcall(function()
		return require(modules:WaitForChild("MainframeService"))
	end)
	if not ok or type(MainframeService) ~= "table" then
		return nil
	end
	if type(MainframeService.GetTopTimes) ~= "function" then
		return nil
	end
	local ok2, times = pcall(function()
		return MainframeService.GetTopTimes()
	end)
	if not ok2 or type(times) ~= "table" then
		return nil
	end
	return times
end

local function refresh()
	if not boardLabel then
		return
	end

	local times = getTopTimes()
	if not times or #times == 0 then
		boardLabel.Text = "(no cracks yet - somebody find the orb)"
		return
	end

	local n = InteriorConfig.SPEEDRUN_TOP_N or 3
	local lines = {}
	for i = 1, math.min(n, #times) do
		local entry = times[i]
		if type(entry) == "table" then
			local name = tostring(entry.name or "???")
			lines[#lines + 1] = string.format("%d. %s  %s", i, name, fmtTime(entry.seconds))
		end
	end

	if #lines == 0 then
		boardLabel.Text = "(no cracks yet - somebody find the orb)"
	else
		boardLabel.Text = table.concat(lines, string.char(10))
	end
end

----------------------------------------------------------------------
-- Start
----------------------------------------------------------------------
function SpeedrunService.Start()
	if started then
		return
	end
	started = true

	local okBuild, errBuild = pcall(buildBoard)
	if not okBuild then
		warn("[Mainframe] SpeedrunService board build failed: " .. tostring(errBuild))
	end

	task.spawn(function()
		while true do
			local ok, err = pcall(refresh)
			if not ok then
				warn("[Mainframe] SpeedrunService refresh error: " .. tostring(err))
			end
			task.wait(TICK)
		end
	end)

	print("[Mainframe] SpeedrunService online")
end

return SpeedrunService
