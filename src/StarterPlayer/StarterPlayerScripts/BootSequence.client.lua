-- BootSequence (client) - one-time neon "boot" intro overlay.
-- Cosmetic only; lives in StarterPlayerScripts so it runs once per player
-- (not on every respawn).

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")

local NL = string.char(10)

local gui = Instance.new("ScreenGui")
gui.Name = "BootSequence"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 100
gui.Parent = pg

local bg = Instance.new("Frame")
bg.Size = UDim2.fromScale(1, 1)
bg.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
bg.BorderSizePixel = 0
bg.Parent = gui

local label = Instance.new("TextLabel")
label.Size = UDim2.fromScale(0.9, 0.8)
label.Position = UDim2.fromScale(0.06, 0.1)
label.BackgroundTransparency = 1
label.Font = Enum.Font.Code
label.TextColor3 = Color3.fromRGB(0, 255, 120)
label.TextXAlignment = Enum.TextXAlignment.Left
label.TextYAlignment = Enum.TextYAlignment.Top
label.TextSize = 20
label.Text = ""
label.Parent = bg

local lines = {
	"> HACKER TYCOON v0.1",
	"> POST ............ OK",
	"> MEM CHECK ....... OK",
	"> NEON BUS ........ OK",
	"> MOUNTING /plot .. OK",
	"> LOADING OPERATOR.exe",
	"> ACCESS GRANTED",
	"",
	"  booting your rig...",
}

local shown = ""
for _, line in ipairs(lines) do
	for i = 1, #line do
		shown = shown .. string.sub(line, i, i)
		label.Text = shown
		task.wait(0.012)
	end
	shown = shown .. NL
	label.Text = shown
	task.wait(0.16)
end

task.wait(0.5)
TweenService:Create(bg, TweenInfo.new(0.8), { BackgroundTransparency = 1 }):Play()
TweenService:Create(label, TweenInfo.new(0.5), { TextTransparency = 1 }):Play()
task.wait(0.9)
gui:Destroy()
