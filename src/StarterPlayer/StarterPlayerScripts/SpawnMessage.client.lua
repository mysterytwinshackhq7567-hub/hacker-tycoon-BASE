-- SpawnMessage (client) - one-time orientation message shown on first spawn.
-- Dark panel, neon-green terminal text, fades in and out over ~4s. Shown ONCE per
-- session: it lives in StarterPlayerScripts (not reset on respawn) and only renders
-- on the first character, so it never reappears on later respawns. Pure presentation
-- (no server authority, no remotes).

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")

local GREEN = Color3.fromRGB(0, 255, 120)

-- Land the message as the player spawns into the world (after the first character).
if not player.Character then
	player.CharacterAdded:Wait()
end

local gui = Instance.new("ScreenGui")
gui.Name = "SpawnMessage"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 95
gui.Parent = pg

local panel = Instance.new("TextLabel")
panel.Name = "Message"
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Size = UDim2.fromScale(0.6, 0.22)
panel.Position = UDim2.fromScale(0.5, 0.42)
panel.BackgroundColor3 = Color3.fromRGB(4, 6, 10)
panel.BackgroundTransparency = 1
panel.BorderSizePixel = 0
panel.Font = Enum.Font.Code
panel.TextScaled = true
panel.TextColor3 = GREEN
panel.TextTransparency = 1
panel.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
panel.TextStrokeTransparency = 1
panel.Text = "MINE BITS.\nEXPLORE THE MAINFRAME.\n1,000,000 BITS ARE HIDDEN SOMEWHERE.\nNO HINTS."
panel.ZIndex = 5
panel.Parent = gui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 12)
corner.Parent = panel

local stroke = Instance.new("UIStroke")
stroke.Color = GREEN
stroke.Thickness = 2
stroke.Transparency = 1
stroke.Parent = panel

local pad = Instance.new("UIPadding")
pad.PaddingLeft = UDim.new(0, 20)
pad.PaddingRight = UDim.new(0, 20)
pad.PaddingTop = UDim.new(0, 14)
pad.PaddingBottom = UDim.new(0, 14)
pad.Parent = panel

local sizeCap = Instance.new("UITextSizeConstraint")
sizeCap.MaxTextSize = 30
sizeCap.MinTextSize = 10
sizeCap.Parent = panel

-- Fade in (~0.7s) -> hold (~2.6s) -> fade out (~0.7s) ~= 4s total.
local IN = TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local OUT = TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.In)

TweenService:Create(panel, IN, { TextTransparency = 0, BackgroundTransparency = 0.25, TextStrokeTransparency = 0.4 }):Play()
TweenService:Create(stroke, IN, { Transparency = 0.1 }):Play()

task.delay(3.3, function()
	TweenService:Create(panel, OUT, { TextTransparency = 1, BackgroundTransparency = 1, TextStrokeTransparency = 1 }):Play()
	local s = TweenService:Create(stroke, OUT, { Transparency = 1 })
	s:Play()
	s.Completed:Wait()
	gui:Destroy()
end)
