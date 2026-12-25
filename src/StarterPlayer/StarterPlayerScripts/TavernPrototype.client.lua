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
local remote=game:GetService("ReplicatedStorage"):WaitForChild("TavernPrototypeTravel",15)
local button=Instance.new("TextButton")
button.Size=UDim2.fromOffset(240,48)
button.Position=UDim2.new(.5,-120,0,80)
button.BackgroundColor3=Color3.fromRGB(105,66,34)
button.TextColor3=Color3.fromRGB(255,232,180)
button.Font=Enum.Font.GothamBold
button.TextSize=20
button.Parent=gui
local corner=Instance.new("UICorner") corner.CornerRadius=UDim.new(0,8) corner.Parent=button
button.Activated:Connect(function()
 if remote then remote:FireServer(p:GetAttribute("TavernInside") and "return" or "enter") end
end)
local function update()
 button.Text=not remote and "Tavern unavailable" or (p:GetAttribute("TavernInside") and "Return to Hacker Tycoon" or "Enter Tavern")
 label.Visible=p:GetAttribute("TavernInside")==true
 label.Text=string.format("THE COPPER MUG\nGold: %d | Cashbox: %d | Level: %d\nServed: %d | Supplies: %d | Holding: %s\nFurniture: %s | Patio: %s\n%s\nReputation: %d | Staff: %s",p:GetAttribute("TavernGold") or 0,p:GetAttribute("TavernCash") or 0,p:GetAttribute("TavernLevel") or 1,p:GetAttribute("TavernServed") or 0,p:GetAttribute("TavernStock") or 0,p:GetAttribute("TavernItem")~="" and (p:GetAttribute("TavernItem") or "None") or "None",p:GetAttribute("TavernFurniture") and "Fine" or "Basic",(p:GetAttribute("TavernExpansion") or 0)>0 and "Open" or "Locked",p:GetAttribute("TavernNotice") or "Prepare an order",p:GetAttribute("TavernReputation") or 0,p:GetAttribute("TavernStaff") or "")
end
for _,key in ipairs({"TavernGold","TavernServed","TavernLevel","TavernHasAle","TavernInside","TavernCash","TavernStock","TavernItem","TavernNotice","TavernFurniture","TavernExpansion","TavernReputation","TavernStaff"}) do p:GetAttributeChangedSignal(key):Connect(update) end
update()
