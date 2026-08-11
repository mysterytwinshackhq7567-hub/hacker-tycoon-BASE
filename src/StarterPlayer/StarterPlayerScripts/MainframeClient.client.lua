-- MainframeClient (client) - endgame HUD renderer for the Hacker Tycoon "Mainframe".
-- CLIENT ONLY. Lives in StarterPlayerScripts. Listens to the server's MainframeRemote
-- (created at runtime by MainframeService in ReplicatedStorage) and renders the crack
-- announcement + local reset countdown, the "MAINFRAME RESET" flash, and the periodic
-- glitchy hint banner. It NEVER sends anything to the server - it is purely a renderer.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")

-- The remote is created at runtime by the server, so WaitForChild is correct here.
local remote = ReplicatedStorage:WaitForChild("MainframeRemote")

----------------------------------------------------------------------
-- Palette
----------------------------------------------------------------------
local RED = Color3.fromRGB(255, 45, 70)
local GOLD = Color3.fromRGB(255, 215, 0)
local GREEN = Color3.fromRGB(0, 255, 150)
local DIM = Color3.fromRGB(140, 255, 200)

----------------------------------------------------------------------
-- GUI build
----------------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "MainframeHUD"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 90
gui.Parent = pg

-- Center announcement container (hidden by default).
local centerHolder = Instance.new("Frame")
centerHolder.Name = "CenterHolder"
centerHolder.Size = UDim2.fromScale(0.9, 0.4)
centerHolder.Position = UDim2.fromScale(0.05, 0.22)
centerHolder.BackgroundTransparency = 1
centerHolder.Visible = false
centerHolder.Parent = gui

local crackLabel = Instance.new("TextLabel")
crackLabel.Name = "CrackLabel"
crackLabel.Size = UDim2.fromScale(1, 0.45)
crackLabel.Position = UDim2.fromScale(0, 0)
crackLabel.BackgroundTransparency = 1
crackLabel.Font = Enum.Font.GothamBlack
crackLabel.TextScaled = true
crackLabel.TextColor3 = RED
crackLabel.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
crackLabel.TextStrokeTransparency = 0.2
crackLabel.Text = ""
crackLabel.Parent = centerHolder

-- Keep the crack line from getting comically huge on tall screens.
local crackConstraint = Instance.new("UITextSizeConstraint")
crackConstraint.MaxTextSize = 64
crackConstraint.Parent = crackLabel

local countLabel = Instance.new("TextLabel")
countLabel.Name = "CountdownLabel"
countLabel.Size = UDim2.fromScale(1, 0.5)
countLabel.Position = UDim2.fromScale(0, 0.5)
countLabel.BackgroundTransparency = 1
countLabel.Font = Enum.Font.GothamBlack
countLabel.TextScaled = true
countLabel.TextColor3 = GOLD
countLabel.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
countLabel.TextStrokeTransparency = 0.2
countLabel.Text = ""
countLabel.Parent = centerHolder

local countConstraint = Instance.new("UITextSizeConstraint")
countConstraint.MaxTextSize = 96
countConstraint.Parent = countLabel

-- Periodic hint banner (hidden by default). Bottom strip.
local hintLabel = Instance.new("TextLabel")
hintLabel.Name = "HintBanner"
hintLabel.Size = UDim2.fromScale(0.8, 0.06)
hintLabel.Position = UDim2.fromScale(0.1, 0.86)
hintLabel.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
hintLabel.BackgroundTransparency = 0.35
hintLabel.BorderSizePixel = 0
hintLabel.Font = Enum.Font.Code
hintLabel.TextScaled = true
hintLabel.TextColor3 = DIM
hintLabel.TextTransparency = 1
hintLabel.BackgroundTransparency = 1
hintLabel.Text = ""
hintLabel.Visible = false
hintLabel.Parent = gui

local hintConstraint = Instance.new("UITextSizeConstraint")
hintConstraint.MaxTextSize = 22
hintConstraint.Parent = hintLabel

local hintPad = Instance.new("UIPadding")
hintPad.PaddingLeft = UDim.new(0, 12)
hintPad.PaddingRight = UDim.new(0, 12)
hintPad.Parent = hintLabel

----------------------------------------------------------------------
-- Countdown state (generation token: a new crack cancels an old countdown).
----------------------------------------------------------------------
local countdownGen = 0
local hintGen = 0

local function hideCenter()
	centerHolder.Visible = false
	crackLabel.Text = ""
	countLabel.Text = ""
end

local function startCrack(data)
	data = data or {}
	local name = tostring(data.name or "SOMEONE")
	local seconds = tonumber(data.seconds) or 60
	seconds = math.floor(seconds)
	if seconds < 0 then
		seconds = 0
	end

	countdownGen += 1
	local myGen = countdownGen

	crackLabel.TextColor3 = RED
	crackLabel.Text = "[" .. string.upper(name) .. "] CRACKED THE MAINFRAME."
	countLabel.TextColor3 = GOLD
	countLabel.Text = "RESETTING IN " .. seconds .. "..."
	centerHolder.Visible = true

	task.spawn(function()
		local n = seconds
		while n > 0 do
			task.wait(1)
			if myGen ~= countdownGen then
				return -- superseded by a newer crack or a reset
			end
			n -= 1
			countLabel.Text = "RESETTING IN " .. n .. "..."
		end
		if myGen == countdownGen then
			countLabel.Text = "RESETTING IN 0..."
		end
	end)
end

local function resetDone()
	-- Cancel any running countdown.
	countdownGen += 1

	crackLabel.TextColor3 = GREEN
	crackLabel.Text = "MAINFRAME RESET"
	countLabel.Text = ""
	centerHolder.Visible = true

	local myGen = countdownGen
	task.spawn(function()
		task.wait(3)
		if myGen == countdownGen then
			hideCenter()
		end
	end)
end

local function showHint(data)
	data = data or {}
	local text = tostring(data.text or "somewhere in The Mainframe...")

	hintGen += 1
	local myGen = hintGen

	hintLabel.Text = text
	hintLabel.TextColor3 = DIM
	hintLabel.Visible = true
	-- Snap to visible, then fade out.
	hintLabel.TextTransparency = 0
	hintLabel.BackgroundTransparency = 0.35

	task.spawn(function()
		task.wait(6)
		if myGen ~= hintGen then
			return -- a newer hint replaced this one
		end
		local fade = TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		TweenService:Create(hintLabel, fade, { TextTransparency = 1, BackgroundTransparency = 1 }):Play()
		task.wait(1.3)
		if myGen == hintGen then
			hintLabel.Visible = false
		end
	end)
end

----------------------------------------------------------------------
-- Remote wiring
----------------------------------------------------------------------
remote.OnClientEvent:Connect(function(kind, data)
	if kind == "crack" then
		startCrack(data)
	elseif kind == "reset_done" then
		resetDone()
	elseif kind == "hint" then
		showHint(data)
	end
end)

print("[Mainframe] MainframeClient online")
