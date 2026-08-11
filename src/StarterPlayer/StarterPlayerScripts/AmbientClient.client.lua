-- AmbientClient (client) - renders HUD reactions to ambient world events.
-- Listens to ReplicatedStorage.AmbientRemote (created at runtime by the server)
-- and presents transient neon banners (announces, meteor showers, surges,
-- abductions) plus a sticky red "breach" vignette alarm. This is PURE
-- PRESENTATION: it NEVER fires anything back to the server and has zero
-- authority. Lives in StarterPlayerScripts so its ScreenGui survives respawns.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")

-- The server creates this RemoteEvent at runtime, so WaitForChild is correct.
local remote = ReplicatedStorage:WaitForChild("AmbientRemote")

local WHITE = Color3.fromRGB(235, 235, 255)
local RED = Color3.fromRGB(255, 40, 90)

-- ---------------------------------------------------------------------------
-- GUI construction
-- ---------------------------------------------------------------------------

local gui = Instance.new("ScreenGui")
gui.Name = "AmbientHUD"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 90
gui.Parent = pg

-- Full-screen red vignette for the breach alert. Sits BELOW the banner.
local vignette = Instance.new("Frame")
vignette.Name = "Vignette"
vignette.Size = UDim2.fromScale(1, 1)
vignette.Position = UDim2.fromScale(0, 0)
vignette.BackgroundColor3 = RED
vignette.BackgroundTransparency = 1
vignette.BorderSizePixel = 0
vignette.ZIndex = 1
vignette.Visible = false
vignette.Parent = gui

-- A bright red border to sell the "alarm" look.
local vignetteStroke = Instance.new("UIStroke")
vignetteStroke.Thickness = 10
vignetteStroke.Color = RED
vignetteStroke.Transparency = 0.2
vignetteStroke.Parent = vignette

-- Top-center transient banner.
local banner = Instance.new("TextLabel")
banner.Name = "Banner"
banner.AnchorPoint = Vector2.new(0.5, 0)
banner.Size = UDim2.fromScale(0.7, 0.09)
banner.Position = UDim2.fromScale(0.5, -0.12) -- starts off-screen (slides down)
banner.BackgroundColor3 = Color3.fromRGB(8, 10, 18)
banner.BackgroundTransparency = 0.25
banner.BorderSizePixel = 0
banner.Font = Enum.Font.Code
banner.TextScaled = true
banner.TextColor3 = WHITE
banner.TextStrokeTransparency = 0.4
banner.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
banner.Text = ""
banner.TextTransparency = 1
banner.Visible = false
banner.ZIndex = 10
banner.Parent = gui

local bannerCorner = Instance.new("UICorner")
bannerCorner.CornerRadius = UDim.new(0, 10)
bannerCorner.Parent = banner

local bannerStroke = Instance.new("UIStroke")
bannerStroke.Thickness = 2
bannerStroke.Color = WHITE
bannerStroke.Transparency = 0.2
bannerStroke.Parent = banner

-- Keep the banner readable on narrow screens.
local bannerPadding = Instance.new("UIPadding")
bannerPadding.PaddingLeft = UDim.new(0, 14)
bannerPadding.PaddingRight = UDim.new(0, 14)
bannerPadding.PaddingTop = UDim.new(0, 6)
bannerPadding.PaddingBottom = UDim.new(0, 6)
bannerPadding.Parent = banner

local bannerConstraint = Instance.new("UITextSizeConstraint")
bannerConstraint.MaxTextSize = 34
bannerConstraint.MinTextSize = 8
bannerConstraint.Parent = banner

-- ---------------------------------------------------------------------------
-- Tween constants + tween bookkeeping
-- ---------------------------------------------------------------------------

local SHOWN_POS = UDim2.fromScale(0.5, 0.06)
local HIDDEN_POS = UDim2.fromScale(0.5, -0.12)
local SLIDE_IN = TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local SLIDE_OUT = TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In)

-- Token used to invalidate a pending "fade out after duration" task when a new
-- message arrives (latest wins; the banner is reused, never stacked).
local bannerToken = 0

-- Active tweens we may need to cancel.
local activeBannerTween: Tween? = nil
local pulseTween: Tween? = nil

-- Whether a breach alert is currently sticky on the banner, and its text/color
-- so a transient message shown over it can restore it afterwards.
local breachActive = false
local breachText = "SECURITY BREACH"
local breachColor = RED

local function stopBannerTween()
	if activeBannerTween then
		activeBannerTween:Cancel()
		activeBannerTween = nil
	end
end

local function hideBanner()
	bannerToken += 1 -- cancel any pending scheduled hide
	stopBannerTween()
	local tweenA = TweenService:Create(banner, SLIDE_OUT, {
		Position = HIDDEN_POS,
		TextTransparency = 1,
		BackgroundTransparency = 1,
	})
	TweenService:Create(bannerStroke, SLIDE_OUT, { Transparency = 1 }):Play()
	activeBannerTween = tweenA
	local myTween = tweenA
	tweenA.Completed:Connect(function()
		-- Only hide if no newer tween superseded this one.
		if activeBannerTween == myTween then
			banner.Visible = false
			activeBannerTween = nil
		end
	end)
	tweenA:Play()
end

-- Show the banner with text + color. If sticky, it stays until explicitly
-- cleared (used by breach_start). Otherwise it auto-fades after `duration`.
local function showBanner(text: string, color: Color3, duration: number?, sticky: boolean?)
	bannerToken += 1
	local myToken = bannerToken

	stopBannerTween()

	banner.Text = text
	banner.TextColor3 = color
	bannerStroke.Color = color
	banner.Visible = true

	-- Snap to hidden start state, then slide/fade in.
	banner.Position = HIDDEN_POS
	banner.TextTransparency = 1
	banner.BackgroundTransparency = 1
	bannerStroke.Transparency = 1

	local tweenIn = TweenService:Create(banner, SLIDE_IN, {
		Position = SHOWN_POS,
		TextTransparency = 0,
		BackgroundTransparency = 0.25,
	})
	TweenService:Create(bannerStroke, SLIDE_IN, { Transparency = 0.2 }):Play()
	activeBannerTween = tweenIn
	tweenIn:Play()

	if not sticky then
		local wait_s = duration or 3
		task.delay(wait_s, function()
			-- Only fade if this is still the most-recent message and no breach
			-- has since taken over the banner.
			if myToken == bannerToken and not breachActive then
				hideBanner()
			end
		end)
	end
end

-- ---------------------------------------------------------------------------
-- Breach vignette (pulsing red alarm)
-- ---------------------------------------------------------------------------

local function stopPulse()
	if pulseTween then
		pulseTween:Cancel()
		pulseTween = nil
	end
end

local function startBreach(text: string?, color: Color3?)
	breachActive = true
	breachText = text or "SECURITY BREACH"
	breachColor = color or RED

	-- Banner: sticky breach message.
	showBanner(breachText, breachColor, nil, true)

	-- Vignette: visible + gently pulsing transparency for an ominous alarm.
	vignette.Visible = true
	vignette.BackgroundTransparency = 0.85
	vignetteStroke.Transparency = 0.4

	stopPulse()
	pulseTween = TweenService:Create(
		vignette,
		TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ BackgroundTransparency = 0.55 }
	)
	pulseTween:Play()
	-- Pulse the border too (separate tween; reversing/looping in lockstep).
	TweenService:Create(
		vignetteStroke,
		TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Transparency = 0.05 }
	):Play()
end

local function endBreach()
	breachActive = false
	stopPulse()

	local fade = TweenService:Create(vignette, TweenInfo.new(0.6), { BackgroundTransparency = 1 })
	TweenService:Create(vignetteStroke, TweenInfo.new(0.6), { Transparency = 1 }):Play()
	local myFade = fade
	fade.Completed:Connect(function()
		-- Only hide if no new breach started during the fade.
		if not breachActive and pulseTween == nil and myFade then
			vignette.Visible = false
		end
	end)
	fade:Play()

	hideBanner()
end

-- ---------------------------------------------------------------------------
-- Critter catch: brief screen shake + knockback (zombie / dino threat)
-- ---------------------------------------------------------------------------

local function screenShake(intensity, duration)
	intensity = intensity or 1.2
	duration = duration or 0.45
	local elapsed = 0
	RunService:BindToRenderStep("AmbientShake", Enum.RenderPriority.Camera.Value + 1, function(dt)
		elapsed += dt
		local cam = workspace.CurrentCamera
		if not cam or elapsed >= duration then
			RunService:UnbindFromRenderStep("AmbientShake")
			return
		end
		local f = 1 - (elapsed / duration)
		local m = intensity * f
		cam.CFrame = cam.CFrame
			* CFrame.new((math.random() - 0.5) * m, (math.random() - 0.5) * m, 0)
			* CFrame.Angles(0, 0, (math.random() - 0.5) * 0.05 * f)
	end)
end

local function knockback(fromPos)
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then
		return
	end
	local dir
	if typeof(fromPos) == "Vector3" then
		dir = Vector3.new(hrp.Position.X - fromPos.X, 0, hrp.Position.Z - fromPos.Z)
	end
	if not dir or dir.Magnitude < 0.05 then
		local lv = hrp.CFrame.LookVector
		dir = Vector3.new(-lv.X, 0, -lv.Z)
	end
	if dir.Magnitude < 0.05 then
		dir = Vector3.new(0, 0, 1)
	end
	dir = dir.Unit
	-- Client owns its own character, so this knock applies reliably (~10 studs).
	hrp.AssemblyLinearVelocity = dir * 36 + Vector3.new(0, 22, 0)
end

-- ---------------------------------------------------------------------------
-- Abduction drama: red overlay + "ABDUCTION DETECTED" + spinning screen + sound
-- ---------------------------------------------------------------------------

local abductFrame = Instance.new("Frame")
abductFrame.Name = "Abduction"
abductFrame.Size = UDim2.fromScale(1, 1)
abductFrame.BackgroundColor3 = RED
abductFrame.BackgroundTransparency = 1
abductFrame.BorderSizePixel = 0
abductFrame.Visible = false
abductFrame.ZIndex = 50
abductFrame.Parent = gui

local abductLabel = Instance.new("TextLabel")
abductLabel.AnchorPoint = Vector2.new(0.5, 0.5)
abductLabel.Position = UDim2.fromScale(0.5, 0.5)
abductLabel.Size = UDim2.fromScale(0.85, 0.18)
abductLabel.BackgroundTransparency = 1
abductLabel.Font = Enum.Font.GothamBlack
abductLabel.TextScaled = true
abductLabel.TextColor3 = Color3.fromRGB(255, 70, 70)
abductLabel.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
abductLabel.TextStrokeTransparency = 0.2
abductLabel.Text = "\u{26A0} ABDUCTION DETECTED"
abductLabel.TextTransparency = 1
abductLabel.ZIndex = 51
abductLabel.Parent = abductFrame

local abductSound = Instance.new("Sound")
abductSound.Name = "AbductWarn"
abductSound.Volume = 1
abductSound.Parent = abductFrame

local abductPulse: Tween? = nil

local function stopAbduction()
	RunService:UnbindFromRenderStep("AbductSpin")
	if abductPulse then
		abductPulse:Cancel()
		abductPulse = nil
	end
	if abductSound then
		abductSound:Stop()
	end
	TweenService:Create(abductFrame, TweenInfo.new(0.4), { BackgroundTransparency = 1 }):Play()
	TweenService:Create(abductLabel, TweenInfo.new(0.4), { TextTransparency = 1 }):Play()
	task.delay(0.45, function()
		abductFrame.Visible = false
	end)
end

local function startAbduction(duration, soundId)
	duration = duration or 8
	abductFrame.Visible = true
	abductFrame.BackgroundTransparency = 0.55
	abductLabel.TextTransparency = 0
	if soundId then
		abductSound.SoundId = soundId
		pcall(function()
			abductSound:Play()
		end)
	end
	if abductPulse then
		abductPulse:Cancel()
	end
	abductPulse = TweenService:Create(
		abductFrame,
		TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ BackgroundTransparency = 0.3 }
	)
	abductPulse:Play()
	-- Spinning screen (the player is held/anchored server-side for the duration).
	local elapsed = 0
	RunService:BindToRenderStep("AbductSpin", Enum.RenderPriority.Camera.Value + 1, function(dt)
		elapsed += dt
		local cam = workspace.CurrentCamera
		if not cam or elapsed >= duration then
			RunService:UnbindFromRenderStep("AbductSpin")
			return
		end
		cam.CFrame = cam.CFrame * CFrame.Angles(0, 0, (elapsed * 2.2) % (math.pi * 2))
	end)
	task.delay(duration + 0.6, stopAbduction)
end

-- ---------------------------------------------------------------------------
-- "INFECTED - BITS LOST" red flash (zombie / dino catch consequence)
-- ---------------------------------------------------------------------------

local infectFrame = Instance.new("Frame")
infectFrame.Name = "Infected"
infectFrame.Size = UDim2.fromScale(1, 1)
infectFrame.BackgroundColor3 = RED
infectFrame.BackgroundTransparency = 1
infectFrame.BorderSizePixel = 0
infectFrame.Visible = false
infectFrame.ZIndex = 40
infectFrame.Parent = gui

local infectLabel = Instance.new("TextLabel")
infectLabel.AnchorPoint = Vector2.new(0.5, 0.5)
infectLabel.Position = UDim2.fromScale(0.5, 0.4)
infectLabel.Size = UDim2.fromScale(0.8, 0.14)
infectLabel.BackgroundTransparency = 1
infectLabel.Font = Enum.Font.GothamBlack
infectLabel.TextScaled = true
infectLabel.TextColor3 = Color3.fromRGB(255, 60, 60)
infectLabel.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
infectLabel.TextStrokeTransparency = 0.2
infectLabel.TextTransparency = 1
infectLabel.ZIndex = 41
infectLabel.Parent = infectFrame

local function flashInfected(lost)
	local txt = "INFECTED \u{2014} BITS LOST"
	if typeof(lost) == "number" and lost > 0 then
		txt = txt .. "\n-" .. tostring(lost)
	end
	infectLabel.Text = txt
	infectFrame.Visible = true
	infectFrame.BackgroundTransparency = 0.5
	infectLabel.TextTransparency = 0
	TweenService:Create(infectFrame, TweenInfo.new(1.1), { BackgroundTransparency = 1 }):Play()
	local t = TweenService:Create(infectLabel, TweenInfo.new(1.1), { TextTransparency = 1 })
	t:Play()
	t.Completed:Connect(function()
		infectFrame.Visible = false
	end)
end

-- ---------------------------------------------------------------------------
-- Remote handling
-- ---------------------------------------------------------------------------

remote.OnClientEvent:Connect(function(kind, data)
	if typeof(kind) ~= "string" then
		return
	end
	data = (typeof(data) == "table") and data or {}

	if kind == "announce" or kind == "meteor" or kind == "surge" or kind == "abduct" then
		local text = (typeof(data.text) == "string") and data.text or ""
		if text == "" then
			return
		end
		local color = (typeof(data.color) == "Color3") and data.color or WHITE
		local duration = (typeof(data.duration) == "number") and data.duration or 3
		-- Reuse the one banner (latest wins). If a breach is currently sticky,
		-- this transient message briefly shows over it; once it fades, the
		-- breach banner is re-asserted by the breach handler still owning state.
		showBanner(text, color, duration, false)
		if breachActive then
			-- Re-show the sticky breach banner after this transient clears.
			task.delay(duration, function()
				if breachActive then
					startBreach(breachText, breachColor)
				end
			end)
		end
	elseif kind == "breach_start" then
		local text = (typeof(data.text) == "string" and data.text ~= "") and data.text or "SECURITY BREACH"
		local color = (typeof(data.color) == "Color3") and data.color or RED
		startBreach(text, color)
	elseif kind == "breach_end" then
		endBreach()
	elseif kind == "critter_hit" then
		screenShake(1.4, 0.45)
		knockback(data.from)
		flashInfected(data.lost)
	elseif kind == "abduct_warn" then
		local dur = (typeof(data.duration) == "number") and data.duration or 8
		local snd = (typeof(data.sound) == "string") and data.sound or nil
		startAbduction(dur, snd)
	elseif kind == "abduct_end" then
		stopAbduction()
	end
end)
