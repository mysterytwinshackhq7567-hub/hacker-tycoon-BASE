local RunService=game:GetService("RunService")
if not RunService:IsStudio() then return end
local p=game:GetService("Players").LocalPlayer
local gui=Instance.new("ScreenGui")
gui.Name="TavernPrototypeHUD"
gui.ResetOnSpawn=false
gui.Parent=p:WaitForChild("PlayerGui")
local label=Instance.new("TextLabel")
label.Size=UDim2.fromOffset(320,88)
label.Position=UDim2.new(0,12,1,-100)
label.BackgroundColor3=Color3.fromRGB(45,30,20)
label.TextColor3=Color3.fromRGB(255,220,155)
label.TextSize=17
label.TextWrapped=true
label.Font=Enum.Font.GothamMedium
label.Parent=gui
local function update()
 label.Text=string.format("TAVERN PROTOTYPE | Chat !tavern to enter\nGold: %d | Served: %d | Level: %d\n%s",p:GetAttribute("TavernGold") or 0,p:GetAttribute("TavernServed") or 0,p:GetAttribute("TavernLevel") or 1,p:GetAttribute("TavernHasAle") and "Ale ready: serve a guest" or "Collect ale at the counter")
end
for _,key in ipairs({"TavernGold","TavernServed","TavernLevel","TavernHasAle"}) do p:GetAttributeChangedSignal(key):Connect(update) end
update()
