local RunService=game:GetService("RunService")
if not RunService:IsStudio() then return end
local p=game:GetService("Players").LocalPlayer
local gui=Instance.new("ScreenGui")
gui.Name="TavernPrototypeHUD"
gui.ResetOnSpawn=false
gui.Parent=p:WaitForChild("PlayerGui")
local label=Instance.new("TextLabel")
label.Size=UDim2.fromOffset(390,210)
label.Position=UDim2.new(0,12,1,-222)
label.BackgroundColor3=Color3.fromRGB(45,30,20)
label.TextColor3=Color3.fromRGB(255,220,155)
label.TextSize=17
label.TextWrapped=true
label.Font=Enum.Font.GothamMedium
label.Parent=gui
local labelCorner=Instance.new("UICorner")
labelCorner.CornerRadius=UDim.new(0,10)
labelCorner.Parent=label
local border=Instance.new("UIStroke")
border.Color=Color3.fromRGB(170,126,69)
border.Thickness=2
border.Parent=label
local padding=Instance.new("UIPadding")
padding.PaddingLeft=UDim.new(0,14)
padding.PaddingRight=UDim.new(0,14)
padding.PaddingTop=UDim.new(0,10)
padding.PaddingBottom=UDim.new(0,10)
padding.Parent=label
label.TextXAlignment=Enum.TextXAlignment.Left
label.TextYAlignment=Enum.TextYAlignment.Center
local sizeLimit=Instance.new("UISizeConstraint")
sizeLimit.MinSize=Vector2.new(250,180)
sizeLimit.Parent=label
local scale=Instance.new("UIScale")
scale.Parent=label
local camera=workspace.CurrentCamera
local function fitHUD()
 local viewport=(workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize) or Vector2.new(1280,720)
 scale.Scale=math.clamp(viewport.X/950,.72,1)
end
fitHUD()
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(fitHUD)

local remote=game:GetService("ReplicatedStorage"):WaitForChild("TavernPrototypeTravel",15)
local button=Instance.new("TextButton")
button.Size=UDim2.fromOffset(240,48)
button.Position=UDim2.new(.5,-120,0,80)
button.BackgroundColor3=Color3.fromRGB(105,66,34)
button.TextColor3=Color3.fromRGB(255,232,180)
button.Font=Enum.Font.GothamBold
button.TextSize=20
button.Parent=gui
local buttonStroke=Instance.new("UIStroke")
buttonStroke.Color=Color3.fromRGB(216,164,91)
buttonStroke.Thickness=2
buttonStroke.Parent=button
local hint=Instance.new("TextLabel")
hint.Name="TavernOnboarding"
hint.AnchorPoint=Vector2.new(.5,0)
hint.Position=UDim2.new(.5,0,0,138)
hint.Size=UDim2.new(.9,0,0,56)
hint.BackgroundColor3=Color3.fromRGB(40,27,19)
hint.BackgroundTransparency=.12
hint.TextColor3=Color3.fromRGB(255,222,166)
hint.Font=Enum.Font.Garamond
hint.TextSize=18
hint.TextWrapped=true
hint.Parent=gui
local hintCorner=Instance.new("UICorner")
hintCorner.CornerRadius=UDim.new(0,8)
hintCorner.Parent=hint

local corner=Instance.new("UICorner") corner.CornerRadius=UDim.new(0,8) corner.Parent=button
button.Activated:Connect(function()
 if remote then remote:FireServer(p:GetAttribute("TavernInside") and "return" or "enter") end
end)
local function update()
 button.Text=not remote and "Tavern unavailable" or (p:GetAttribute("TavernInside") and "Return to Hacker Tycoon" or "Enter Tavern")
 local inside=p:GetAttribute("TavernInside")==true
 label.Visible=inside
 hint.Visible=inside
 hint.Text=(p:GetAttribute("TavernServed") or 0)==0 and "WELCOME, INNKEEPER  •  Prepare an order, serve a guest, then collect your earnings." or "TAVERN GUIDE  •  Restock supplies, improve furniture, hire staff and expand your patio."
 button.BackgroundColor3=inside and Color3.fromRGB(91,53,39) or Color3.fromRGB(105,66,34)
 label.Text=string.format("THE COPPER MUG\nGold: %d | Cashbox: %d | Level: %d\nServed: %d | Supplies: %d | Holding: %s\nFurniture: %s | Patio: %s\n%s\nReputation: %d | Staff: %s",p:GetAttribute("TavernGold") or 0,p:GetAttribute("TavernCash") or 0,p:GetAttribute("TavernLevel") or 1,p:GetAttribute("TavernServed") or 0,p:GetAttribute("TavernStock") or 0,p:GetAttribute("TavernItem")~="" and (p:GetAttribute("TavernItem") or "None") or "None",p:GetAttribute("TavernFurniture") and "Fine" or "Basic",(p:GetAttribute("TavernExpansion") or 0)>0 and "Open" or "Locked",p:GetAttribute("TavernNotice") or "Prepare an order",p:GetAttribute("TavernReputation") or 0,p:GetAttribute("TavernStaff") or "")
end
for _,key in ipairs({"TavernGold","TavernServed","TavernLevel","TavernHasAle","TavernInside","TavernCash","TavernStock","TavernItem","TavernNotice","TavernFurniture","TavernExpansion","TavernReputation","TavernStaff"}) do p:GetAttributeChangedSignal(key):Connect(update) end
update()
