-- Tavern Tycoon isolated Studio prototype; does not alter HackerTycoon economy.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
if not RunService:IsStudio() then return end
local origin = Vector3.new(0, 500, 0)
local root = Instance.new("Folder")
root.Name = "TavernPrototype"
root.Parent = workspace
local wood = Color3.fromRGB(100,65,38)
local stone = Color3.fromRGB(115,112,104)
local function part(name,size,pos,color,material)
 local p=Instance.new("Part")
 p.Name=name p.Size=size p.Position=origin+pos p.Color=color
 p.Material=material or Enum.Material.WoodPlanks p.Anchored=true p.Parent=root
 return p
end
part("Foundation",Vector3.new(40,1,40),Vector3.new(0,-.5,0),stone,Enum.Material.Cobblestone)
part("Floor",Vector3.new(32,.5,26),Vector3.new(0,.25,0),wood)
for _,x in ipairs({-16,16}) do
 part("Side wall",Vector3.new(1,10,26),Vector3.new(x,5,0),wood)
end
part("Back wall",Vector3.new(32,10,1),Vector3.new(0,5,-13),wood)
for _,x in ipairs({-10,10}) do
 part("Front wall",Vector3.new(12,10,1),Vector3.new(x,5,13),wood)
end
part("Lintel",Vector3.new(8,3,1),Vector3.new(0,8.5,13),wood)
local counter=part("Ale counter",Vector3.new(12,3,3),Vector3.new(0,1.5,-9),wood)
local lamp=Instance.new("PointLight") lamp.Color=Color3.fromRGB(255,185,90) lamp.Range=24 lamp.Brightness=2 lamp.Parent=counter
local seats={}
for _,x in ipairs({-9,9}) do
 for _,z in ipairs({-2,6}) do
  part("Table",Vector3.new(4,2.5,4),Vector3.new(x,1.25,z),wood)
  part("Bench",Vector3.new(4,1.5,1.5),Vector3.new(x,0.75,z+3),wood)
  table.insert(seats,Vector3.new(x,2,z+3))
 end
end
local function prompt(p,action,object)
 local q=Instance.new("ProximityPrompt") q.ActionText=action q.ObjectText=object q.MaxActivationDistance=10 q.RequiresLineOfSight=false q.Parent=p return q
end
local accounts={}
local function account(p)
 if not accounts[p] then accounts[p]={gold=0,served=0,level=1,ale=false,inside=false} end
 return accounts[p]
end
local function publish(p)
 local a=account(p)
 p:SetAttribute("TavernGold",a.gold) p:SetAttribute("TavernServed",a.served)
 p:SetAttribute("TavernLevel",a.level) p:SetAttribute("TavernHasAle",a.ale)
end
local function nearby(p,object)
 local hrp=p.Character and p.Character:FindFirstChild("HumanoidRootPart")
 return hrp and (hrp.Position-object.Position).Magnitude<=12
end
local function enter(p)
 local a=account(p)
 if p.Character then
  a.returnTo=p.Character:GetPivot() a.inside=true
  p.Character:PivotTo(CFrame.new(origin+Vector3.new(0,4,16))) publish(p)
 end
end
-- Entry via chat keeps existing map and spawn behavior unchanged.
local function setup(p)
 p.Chatted:Connect(function(message)
  if message:lower()=="!tavern" and not account(p).inside then enter(p) end
 end)
 p.CharacterAdded:Connect(function() account(p).inside=false account(p).ale=false publish(p) end)
 publish(p)
end
Players.PlayerAdded:Connect(setup)
Players.PlayerRemoving:Connect(function(p) accounts[p]=nil end)
for _,p in ipairs(Players:GetPlayers()) do setup(p) end
prompt(counter,"Collect ale","Free ale").Triggered:Connect(function(p)
 local a=account(p) if a.inside and nearby(p,counter) then a.ale=true publish(p) end
end)
local exit=part("Exit",Vector3.new(3,1,3),Vector3.new(0,.5,17),stone)
prompt(exit,"Return","Hacker Tycoon").Triggered:Connect(function(p)
 local a=account(p)
 if a.inside and nearby(p,exit) and a.returnTo and p.Character then
  a.inside=false a.ale=false p.Character:PivotTo(a.returnTo) publish(p)
 end
end)
local upgrade=part("Upgrade",Vector3.new(3,3,3),Vector3.new(10,1.5,-9),Color3.fromRGB(190,140,45))
prompt(upgrade,"Upgrade (30 x level gold)","Better ale").Triggered:Connect(function(p)
 local a=account(p) local cost=30*a.level
 if a.inside and nearby(p,upgrade) and a.gold>=cost and a.level<5 then
  a.gold-=cost a.level+=1 publish(p)
 end
end)
local occupied={}
local function customer(index)
 occupied[index]=true
 local npc=part("Adventurer",Vector3.new(2,3,2),Vector3.new(0,2,16),Color3.fromRGB(60,100,70),Enum.Material.SmoothPlastic)
 npc.CanCollide=false
 local head=part("Adventurer head",Vector3.new(1.5,1.5,1.5),Vector3.new(0,4.25,16),Color3.fromRGB(211,165,120),Enum.Material.SmoothPlastic)
 head.CanCollide=false
 local function move(pos)
  local t=TweenService:Create(npc,TweenInfo.new(2,Enum.EasingStyle.Linear),{Position=origin+pos})
  local h=TweenService:Create(head,TweenInfo.new(2,Enum.EasingStyle.Linear),{Position=origin+pos+Vector3.new(0,2.25,0)})
  t:Play() h:Play() t.Completed:Wait()
 end
 move(Vector3.new(0,2,0)) move(seats[index])
 local served=false
 local q=prompt(npc,"Serve ale","Thirsty adventurer")
 q.Triggered:Connect(function(p)
  local a=account(p)
  if served or not a.inside or not a.ale or not nearby(p,npc) then return end
  served=true q.Enabled=false a.ale=false a.gold+=10*a.level a.served+=1 publish(p)
 end)
 local deadline=os.clock()+60
 repeat task.wait(.5) until served or os.clock()>=deadline
 q:Destroy()
 move(Vector3.new(0,2,0)) move(Vector3.new(0,2,16))
 npc:Destroy() head:Destroy() occupied[index]=nil
end
task.spawn(function()
 while root.Parent do
  local active=false
  for _,a in pairs(accounts) do if a.inside then active=true break end end
  if active then
   for i=1,#seats do if not occupied[i] then occupied[i]=true task.spawn(customer,i) break end end
  end
  task.wait(8)
 end
end)
print("[TavernPrototype] Studio-only prototype ready. Chat !tavern to enter.")
