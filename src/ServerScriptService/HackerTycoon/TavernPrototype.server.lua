local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
if not RunService:IsStudio() then return end
local standalone=script.Parent:FindFirstChild("StandaloneMode")
standalone=standalone and standalone:IsA("BoolValue") and standalone.Value==true
local modules=script.Parent:WaitForChild("TavernModules")
local ctx=require(modules.WorldBuilder).build()
local part,origin,stone=ctx.part,ctx.origin,ctx.stone
-- Preserve the world module coordinate contract; standalone terrain catches falls.
if standalone then
 local ground=workspace:FindFirstChild("Lobby")
 if ground and ground:IsA("BasePart") then ground.Position=origin+Vector3.new(0,-2,0) end
 local spawn=workspace:FindFirstChild("SpawnLocation")
 if spawn and spawn:IsA("SpawnLocation") then spawn.Position=origin+Vector3.new(0,.5,75) end
end
local function prompt(p,action,object)
 local q=Instance.new("ProximityPrompt") q.ActionText=action q.ObjectText=object q.MaxActivationDistance=10 q.RequiresLineOfSight=false q.Parent=p return q
end
local accounts={}
ctx.expansion=0
local jobs={{"Cook",45},{"Server",65},{"Bard",90},{"Quartermaster",110},{"Manager",150}}
local pending={}
ctx.owner=nil
local savedSession={}
ctx.furniture=false
local menu={{name="Ale",price=10},{name="Bread",price=15},{name="Stew",price=22},{name="Roast",price=30}}
local function account(p)
 if not accounts[p] then accounts[p]={gold=0,served=0,level=1,ale=false,inside=false,cash=0,stock=12,item="",readyAt=0,notice="Welcome to the Copper Mug",staff={},reputation=0,prepared={}} end
 local a=accounts[p]
 local saved=savedSession[p.UserId]
 if saved then
  -- Restore only the vetted Studio snapshot fields; never transient session state.
  for _,key in ipairs({"gold","cash","stock","served","level","reputation"}) do
   if type(saved[key])=="number" then a[key]=saved[key] end
  end
  if type(saved.staffRoles)=="table" then
   a.staffRoles={}
   local allowed={Cook=true,Server=true,Bard=true,Quartermaster=true,Manager=true}
   for _,role in ipairs(saved.staffRoles) do
    if allowed[role] and not table.find(a.staffRoles,role) then table.insert(a.staffRoles,role) end
   end
  end
  savedSession[p.UserId]=nil
 end
 return a
end
local function publish(p)
 if p.Parent~=Players then return end
 local a=accounts[p]
 if not a then return end
 p:SetAttribute("TavernGold",a.gold) p:SetAttribute("TavernServed",a.served)
 p:SetAttribute("TavernInside",a.inside)
 p:SetAttribute("TavernCash",a.cash)
 local names={}
 for _,job in ipairs(jobs) do
  if a.staff[job[1]] or (a.staffRoles and table.find(a.staffRoles,job[1])) then table.insert(names,job[1]) end
 end
 p:SetAttribute("TavernStaff",table.concat(names,", "))
 p:SetAttribute("TavernReputation",a.reputation)
 p:SetAttribute("TavernStock",a.stock)
 p:SetAttribute("TavernItem",a.item)
 p:SetAttribute("TavernNotice",a.notice)
 p:SetAttribute("TavernExpansion",ctx.expansion)
 p:SetAttribute("TavernFurniture",ctx.furniture)
 p:SetAttribute("TavernLevel",a.level) p:SetAttribute("TavernHasAle",a.ale)
end
local function nearby(p,object)
 local hrp=p.Character and p.Character:FindFirstChild("HumanoidRootPart")
 local h=p.Character and p.Character:FindFirstChildOfClass("Humanoid")
 return h and h.Health>0 and hrp and (hrp.Position-object.Position).Magnitude<=12
end
local function livingCharacter(p)
 local c=p.Character
 local h=c and c:FindFirstChildOfClass("Humanoid")
 local r=c and c:FindFirstChild("HumanoidRootPart")
 if c and h and h.Health>0 and r then return c,r end
end
local function enter(p)
 if p.Parent~=Players then return end
 local a=account(p)
 local c,r=livingCharacter(p)
 if not c or a.inside then return end
 if ctx.owner and ctx.owner~=p.UserId then a.notice="Tavern occupied by another player" publish(p) return end
 ctx.owner=p.UserId
 a.lastTravel=os.clock()
 a.returnTo=standalone and CFrame.new(origin+Vector3.new(0,4,75)) or c:GetPivot()
 c:PivotTo(CFrame.new(origin+Vector3.new(0,4,10)))
 r.AssemblyLinearVelocity=Vector3.zero
 r.AssemblyAngularVelocity=Vector3.zero
 a.inside=true publish(p)
end
local function invalidateOrders()
 for _,entry in pairs(pending) do entry.done=true end
 table.clear(pending)
end
local function cancelPreparation(a)
 if a.readyAt>0 then a.readyAt=0 a.stock+=1 end
end
local function leave(p)
 if p.Parent~=Players then return end
 local a=account(p)
 local c,r=livingCharacter(p)
 if not c or not a.inside or not a.returnTo then return end
 c:PivotTo(a.returnTo)
 r.AssemblyLinearVelocity=Vector3.zero
 r.AssemblyAngularVelocity=Vector3.zero
 invalidateOrders()
 cancelPreparation(a)
 a.lastTravel=os.clock()
 a.inside=false a.ale=false if a.item~="" then a.stock+=1 end a.item="" publish(p)
end
-- Entry via chat keeps existing map and spawn behavior unchanged.
local initialized={}
local function setup(p)
 if initialized[p] then return end
 initialized[p]=true
 p.Chatted:Connect(function(message)
  if message:lower()=="!tavern" and not account(p).inside then enter(p) end
 end)
 local function resetVisit()
  local a=accounts[p]
  if not a then return end
  if a.inside and ctx.owner==p.UserId then invalidateOrders() end
  cancelPreparation(a)
  a.lastTravel=os.clock()
  a.inside=false a.ale=false
  if a.item~="" then a.stock+=1 end
  a.item="" publish(p)
 end
 p.CharacterRemoving:Connect(resetVisit)
 p.CharacterAdded:Connect(resetVisit)
 p:SetAttribute("TavernStandalone",standalone==true)
 account(p)
 publish(p)
 if standalone then
  local function firstEntry(character)
   task.spawn(function()
    character:WaitForChild("HumanoidRootPart",10)
    if initialized[p] and p.Parent==Players and p.Character==character and accounts[p] and not accounts[p].returnTo then enter(p) end
   end)
  end
  p.CharacterAdded:Connect(firstEntry)
  if p.Character then firstEntry(p.Character) end
 end
end
Players.PlayerRemoving:Connect(function(p)
 if ctx.owner==p.UserId then invalidateOrders() end
 initialized[p]=nil
end)
Players.PlayerAdded:Connect(setup)
for _,p in ipairs(Players:GetPlayers()) do setup(p) end
local remote=Instance.new("RemoteEvent")
remote.Name="TavernPrototypeTravel"
remote.OnServerEvent:Connect(function(p,action)
 if action~="enter" and action~="return" then return end
 local a=account(p)
 if os.clock()-(a.lastTravelRequest or -10)<1 then return end
 a.lastTravelRequest=os.clock()
 if action=="enter" then enter(p) else leave(p) end
end)
remote.Parent=ReplicatedStorage
local exit=part("Exit",Vector3.new(3,1,3),Vector3.new(0,.5,17),stone)
prompt(exit,"Return",standalone and "Tavern lobby" or "Hacker Tycoon").Triggered:Connect(function(p)
 local a=account(p)
 if a.inside and nearby(p,exit) and a.returnTo and p.Character then
  leave(p)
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
ctx.accounts=accounts ctx.jobs=jobs ctx.pending=pending ctx.savedSession=savedSession ctx.menu=menu ctx.occupied=occupied
ctx.account=account ctx.publish=publish ctx.nearby=nearby ctx.prompt=prompt ctx.livingCharacter=livingCharacter
require(modules.Persistence).start(ctx)
require(modules.Economy).start(ctx)
require(modules.Employees).start(ctx)
require(modules.Customers).start(ctx)
print("[TavernPrototype] Modular Studio prototype ready.")
