-- Tavern Tycoon isolated Studio prototype; does not alter HackerTycoon economy.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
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
local dark=Color3.fromRGB(57,35,23)
local plaster=Color3.fromRGB(210,185,145)
local grass=Color3.fromRGB(83,112,58)
local iron=Color3.fromRGB(52,48,43)
local rng=Random.new(42)
part("Meadow",Vector3.new(100,2,100),Vector3.new(0,-2,0),grass,Enum.Material.Grass)
part("Foundation",Vector3.new(40,1,40),Vector3.new(0,-.5,0),stone,Enum.Material.Cobblestone)
part("Staff courtyard",Vector3.new(5,.5,24),Vector3.new(-18,.1,2),stone,Enum.Material.Cobblestone)
part("Road",Vector3.new(8,.2,30),Vector3.new(0,-.8,35),stone,Enum.Material.Cobblestone)
for i=0,15 do
 part("Floorboard",Vector3.new(1.98,.5,26),Vector3.new(-15+i*2,.25,0),wood:Lerp(dark,rng:NextNumber(0,.25)))
end
local function beam(a,b,width)
 local p=part("Timber brace",Vector3.new(width,(b-a).Magnitude,width),(a+b)/2,dark)
 p.CFrame=CFrame.lookAt(origin+(a+b)/2,origin+b)*CFrame.Angles(math.pi/2,0,0)
 return p
end
for _,x in ipairs({-16,16}) do
 for _,z in ipairs({-9,-3,3,9}) do
  part("Stone plinth",Vector3.new(1,2,6),Vector3.new(x,1,z),stone,Enum.Material.Cobblestone)
  part("Lower plaster",Vector3.new(1,2,6),Vector3.new(x,3,z),plaster,Enum.Material.Concrete)
  part("Upper plaster",Vector3.new(1,3,6),Vector3.new(x,8.5,z),plaster,Enum.Material.Concrete)
  for _,dz in ipairs({-2.4,2.4}) do
   part("Window jamb",Vector3.new(1,3,1.2),Vector3.new(x,5.5,z+dz),plaster,Enum.Material.Concrete)
  end
  local glass=part("Amber window",Vector3.new(.25,3,3.6),Vector3.new(x,5.5,z),Color3.fromRGB(230,178,93),Enum.Material.Glass)
  glass.Transparency=.25
  part("Window mullion",Vector3.new(1.2,3,.18),Vector3.new(x,5.5,z),dark)
  part("Window sill",Vector3.new(1.8,.3,4.5),Vector3.new(x,4,z),dark)
 end
 for _,z in ipairs({-13,-6,0,6,13}) do
  part("Timber post",Vector3.new(1.3,10.5,1.3),Vector3.new(x,5,z),dark)
 end
 part("Eave beam",Vector3.new(1.3,1,27),Vector3.new(x,10,0),dark)
end
part("Back wall",Vector3.new(32,10,1),Vector3.new(0,5,-13),plaster,Enum.Material.Concrete)
for _,x in ipairs({-10,10}) do
 part("Front wall",Vector3.new(12,10,1),Vector3.new(x,5,13),plaster,Enum.Material.Concrete)
 beam(Vector3.new(x-5,2,13.6),Vector3.new(x+5,9,13.6),.45)
end
part("Lintel",Vector3.new(8,3,1),Vector3.new(0,8.5,13),dark)
for _,z in ipairs({-13,13}) do
 part("Crossbeam",Vector3.new(33,1,1.4),Vector3.new(0,10,z),dark)
 for i=0,15 do
  local x=-15+i*2
  local h=8*(1-math.abs(x)/16)
  part("Gable infill",Vector3.new(2,h,1),Vector3.new(x,10+h/2,z),plaster,Enum.Material.Concrete)
 end
end
for _,side in ipairs({-1,1}) do
 local angle=math.atan(8/17)
 local roof=part("Slate roof",Vector3.new(math.sqrt(17^2+8^2),.7,29),Vector3.new(side*8.5,14,0),Color3.fromRGB(65,76,83),Enum.Material.Slate)
 roof.CFrame=CFrame.new(roof.Position)*CFrame.Angles(0,0,-side*angle)
 for i=0,7 do
  local x=side*(i+.5)*17/8
  local ridge=part("Roof seam",Vector3.new(.15,.22,29),Vector3.new(x,18-8*math.abs(x)/17+.45,0),iron,Enum.Material.Metal)
  ridge.CanCollide=false
 end
end
part("Ridge cap",Vector3.new(.8,.7,29),Vector3.new(0,18.4,0),iron,Enum.Material.Slate)
local sign=part("Tavern sign",Vector3.new(7,2,.4),Vector3.new(0,8.5,13.8),dark)
local surface=Instance.new("SurfaceGui") surface.Face=Enum.NormalId.Back surface.Parent=sign
local title=Instance.new("TextLabel") title.Size=UDim2.fromScale(1,1) title.BackgroundTransparency=1 title.Text="THE COPPER MUG" title.TextScaled=true title.Font=Enum.Font.Garamond title.TextColor3=Color3.fromRGB(255,219,143) title.Parent=surface
local counter=part("Ale counter",Vector3.new(12,3,3),Vector3.new(0,1.5,-9),wood)
part("Counter top",Vector3.new(12.5,.35,3.5),Vector3.new(0,3.1,-9),dark)
local lamp=Instance.new("PointLight") lamp.Color=Color3.fromRGB(255,185,90) lamp.Range=24 lamp.Brightness=2 lamp.Parent=counter
for _,x in ipairs({-12,12}) do
 local barrel=part("Ale barrel",Vector3.new(3,3,3),Vector3.new(x,1.5,-11),wood)
 barrel.Shape=Enum.PartType.Cylinder
 barrel.CFrame=CFrame.new(barrel.Position)*CFrame.Angles(0,0,math.pi/2)
 for _,y in ipairs({.6,2.4}) do
  local band=part("Barrel hoop",Vector3.new(.22,3.12,3.12),Vector3.new(x,y,-11),iron,Enum.Material.Metal)
  band.Shape=Enum.PartType.Cylinder band.CFrame=CFrame.new(band.Position)*CFrame.Angles(0,0,math.pi/2)
 end
end
for _,z in ipairs({-5,5}) do
 part("Lantern chain",Vector3.new(.15,4,.15),Vector3.new(0,10,z),iron,Enum.Material.Metal)
 local lantern=part("Hanging lantern",Vector3.new(1,1.5,1),Vector3.new(0,7.5,z),Color3.fromRGB(255,184,80),Enum.Material.Neon)
 local light=Instance.new("PointLight") light.Color=lantern.Color light.Range=18 light.Brightness=1.5 light.Parent=lantern
end
part("Hearth",Vector3.new(5,1,3),Vector3.new(-13,.8,-8),stone,Enum.Material.Cobblestone)
part("Chimney",Vector3.new(3,18,2),Vector3.new(-14,9,-9),stone,Enum.Material.Brick)
local fire=part("Embers",Vector3.new(2,.3,1),Vector3.new(-13,1.5,-7),Color3.fromRGB(255,100,30),Enum.Material.Neon)
local glow=Instance.new("PointLight") glow.Color=fire.Color glow.Range=12 glow.Parent=fire
local flame=Instance.new("Fire") flame.Size=3 flame.Heat=4 flame.Parent=fire
local seats={}
for _,x in ipairs({-9,9}) do
 for _,z in ipairs({-2,6}) do
  part("Table top",Vector3.new(4,.35,4),Vector3.new(x,2.5,z),wood)
  for _,dx in ipairs({-1.5,1.5}) do
   for _,dz in ipairs({-1.5,1.5}) do
    part("Table leg",Vector3.new(.35,2,.35),Vector3.new(x+dx,1.4,z+dz),dark)
   end
  end
  part("Bench seat",Vector3.new(4,.35,1.5),Vector3.new(x,1.5,z+3),wood)
  for _,dx in ipairs({-1.5,1.5}) do
   part("Bench leg",Vector3.new(.4,1.1,1),Vector3.new(x+dx,.9,z+3),dark)
  end
  local mug=part("Pewter mug",Vector3.new(.7,.65,.65),Vector3.new(x,3,z),iron,Enum.Material.Metal)
  mug.Shape=Enum.PartType.Cylinder mug.CFrame=CFrame.new(mug.Position)*CFrame.Angles(0,0,math.pi/2)
  table.insert(seats,Vector3.new(x,2.5,z+3))
 end
end
for _,x in ipairs({-30,30}) do
 for _,z in ipairs({-32,-18,2,22,36}) do
  part("Oak trunk",Vector3.new(2,9,2),Vector3.new(x,3.5,z),dark,Enum.Material.Wood)
  local crown=part("Oak canopy",Vector3.new(10,9,10),Vector3.new(x,10,z),grass:Lerp(Color3.fromRGB(35,65,29),rng:NextNumber()),Enum.Material.Grass)
  crown.Shape=Enum.PartType.Ball crown.CanCollide=false
 end
end
for _,x in ipairs({-22,22}) do
 for z=-20,20,5 do
  part("Fence post",Vector3.new(.6,3,.6),Vector3.new(x,1,z),dark)
  if z<20 then part("Fence rail",Vector3.new(.3,.4,5),Vector3.new(x,1.5,z+2.5),wood) end
 end
end
local function prompt(p,action,object)
 local q=Instance.new("ProximityPrompt") q.ActionText=action q.ObjectText=object q.MaxActivationDistance=10 q.RequiresLineOfSight=false q.Parent=p return q
end
local accounts={}
local expansion=0
local jobs={{"Cook",45},{"Server",65},{"Bard",90},{"Quartermaster",110},{"Manager",150}}
local pending={}
local owner=nil
local savedSession={}
local furniture=false
local menu={{name="Ale",price=10},{name="Bread",price=15},{name="Stew",price=22},{name="Roast",price=30}}
local function addPatio()
 for _,x in ipairs({-14,14}) do
  for _,z in ipairs({23,33}) do part("Patio canopy post",Vector3.new(.7,7,.7),Vector3.new(x,3.5,z),dark) end
 end
 part("Patio canopy",Vector3.new(30,.5,12),Vector3.new(0,7,28),Color3.fromRGB(120,55,40),Enum.Material.Fabric)
 part("Patio floor",Vector3.new(30,1,14),Vector3.new(0,-.5,28),stone,Enum.Material.Cobblestone)
 for _,x in ipairs({-9,9}) do
  part("Patio table",Vector3.new(4,2.5,4),Vector3.new(x,1.25,27),wood)
  part("Patio bench",Vector3.new(4,1.5,1.5),Vector3.new(x,.75,30),wood)
  table.insert(seats,Vector3.new(x,2,30))
 end
end
local function account(p)
 if not accounts[p] then accounts[p]={gold=0,served=0,level=1,ale=false,inside=false,cash=0,stock=12,item="",readyAt=0,notice="Welcome to the Copper Mug",staff={},reputation=0,prepared={}} end
 local a=accounts[p]
 local saved=savedSession[p.UserId]
 if saved then for k,v in pairs(saved) do a[k]=v end savedSession[p.UserId]=nil end
 return a
end
local function publish(p)
 local a=account(p)
 p:SetAttribute("TavernGold",a.gold) p:SetAttribute("TavernServed",a.served)
 p:SetAttribute("TavernInside",a.inside)
 p:SetAttribute("TavernCash",a.cash)
 local names={}
 for _,job in ipairs(jobs) do if a.staff[job[1]] then table.insert(names,job[1]) end end
 p:SetAttribute("TavernStaff",table.concat(names,", "))
 p:SetAttribute("TavernReputation",a.reputation)
 p:SetAttribute("TavernStock",a.stock)
 p:SetAttribute("TavernItem",a.item)
 p:SetAttribute("TavernNotice",a.notice)
 p:SetAttribute("TavernExpansion",expansion)
 p:SetAttribute("TavernFurniture",furniture)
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
 local a=account(p)
 local c,r=livingCharacter(p)
 if not c or a.inside then return end
 if owner and owner~=p.UserId then a.notice="Tavern occupied by another player" publish(p) return end
 owner=p.UserId
 a.returnTo=c:GetPivot()
 c:PivotTo(CFrame.new(origin+Vector3.new(0,4,10)))
 r.AssemblyLinearVelocity=Vector3.zero
 r.AssemblyAngularVelocity=Vector3.zero
 a.inside=true publish(p)
end
local function leave(p)
 local a=account(p)
 local c,r=livingCharacter(p)
 if not c or not a.inside or not a.returnTo then return end
 c:PivotTo(a.returnTo)
 r.AssemblyLinearVelocity=Vector3.zero
 r.AssemblyAngularVelocity=Vector3.zero
 a.inside=false a.ale=false if a.item~="" then a.stock+=1 end a.item="" publish(p)
end
-- Entry via chat keeps existing map and spawn behavior unchanged.
local function setup(p)
 p.Chatted:Connect(function(message)
  if message:lower()=="!tavern" and not account(p).inside then enter(p) end
 end)
 p.CharacterAdded:Connect(function() local a=account(p) a.inside=false a.ale=false if a.item~="" then a.stock+=1 end a.item="" publish(p) end)
 publish(p)
end
Players.PlayerAdded:Connect(setup)
Players.PlayerRemoving:Connect(function(p)
 local a=accounts[p]
 if a then savedSession[p.UserId]={gold=a.gold,cash=a.cash,stock=a.stock+(a.item~="" and 1 or 0)+(a.readyAt>0 and 1 or 0)+(function() local n=0 for _ in pairs(a.prepared) do n+=1 end return n end)(),served=a.served,level=a.level,reputation=a.reputation,staffRoles={}} for role in pairs(a.staff) do table.insert(savedSession[p.UserId].staffRoles,role) end if a.staffRoles then savedSession[p.UserId].staffRoles=a.staffRoles end end
 -- Retain owner identity until this Studio session ends.
 accounts[p]=nil
end)
for _,p in ipairs(Players:GetPlayers()) do setup(p) end
local remote=Instance.new("RemoteEvent")
remote.Name="TavernPrototypeTravel"
remote.OnServerEvent:Connect(function(p,action)
 if action~="enter" and action~="return" then return end
 local a=account(p)
 if os.clock()-(a.lastTravel or -10)<1 then return end
 a.lastTravel=os.clock()
 if action=="enter" then enter(p) else leave(p) end
end)
remote.Parent=ReplicatedStorage
local function station(object,item,seconds)
 prompt(object,"Prepare "..item,item.." station").Triggered:Connect(function(p)
  local a=account(p)
  if not a.inside or not nearby(p,object) then return end
  if a.item~="" then a.notice="Serve your carried order first"
  elseif a.stock<1 then a.notice="Restock at the supply crate"
  elseif a.readyAt>0 then a.notice="Preparation in progress"
  else
   a.stock-=1 a.readyAt=os.clock()+seconds a.notice="Preparing "..item
   task.delay(seconds,function()
    if accounts[p]~=a then return end
    if a.inside and a.item=="" and nearby(p,object) then a.item=item a.ale=item=="Ale" a.notice=item.." ready"
    else a.stock+=1 end
    a.readyAt=0 publish(p)
   end)
  end
  publish(p)
 end)
end
station(counter,"Ale",1)
local bread=part("Bread board",Vector3.new(3,2.5,2),Vector3.new(-6,1.25,-5),wood)
station(bread,"Bread",2)
local stew=part("Stew stove",Vector3.new(3,2.5,2),Vector3.new(6,1.25,-5),iron,Enum.Material.Metal)
station(stew,"Stew",3)
local roast=part("Roasting grill",Vector3.new(3,2,2),Vector3.new(10,1,-2),iron,Enum.Material.Metal)
station(roast,"Roast",4)
local crate=part("Supply crate",Vector3.new(2,2,2),Vector3.new(12,1,-4),wood)
prompt(crate,"Restock 12 (5 gold)","Supplies").Triggered:Connect(function(p)
 local a=account(p)
 if not a.inside or not nearby(p,crate) then return end
 if a.gold>=5 and a.stock<=48 then a.gold-=5 a.stock+=12 a.notice="Supplies replenished"
 elseif a.stock==0 and a.gold+a.cash<5 then a.stock=3 a.notice="Emergency supplies"
 else a.notice="Need 5 gold and storage space" end
 publish(p)
end)
local box=part("Cashbox",Vector3.new(2,1,1.5),Vector3.new(4,3.8,-9),dark)
prompt(box,"Collect earnings","Cashbox").Triggered:Connect(function(p)
 local a=account(p)
 if not a.inside or not nearby(p,box) then return end
 a.notice="Collected "..a.cash.." gold" a.gold+=a.cash a.cash=0 publish(p)
end)
local discard=part("Return tray",Vector3.new(2,1,2),Vector3.new(-4,1,-5),wood)
prompt(discard,"Return carried item","Tray").Triggered:Connect(function(p)
 local a=account(p)
 if a.inside and nearby(p,discard) and a.item~="" then a.item="" a.ale=false a.stock+=1 a.notice="Item returned to supplies" publish(p) end
end)
local build=part("Building ledger",Vector3.new(2,2,2),Vector3.new(-12,1,10),dark)
prompt(build,"Buy furniture (40 gold)","Building ledger").Triggered:Connect(function(p)
 local a=account(p)
 if not a.inside or not nearby(p,build) then return end
 if not furniture and a.gold>=40 then
  a.gold-=40 furniture=true
  for _,x in ipairs({-9,9}) do
   part("Fine bench back",Vector3.new(4,1.5,.3),Vector3.new(x,2.3,10),dark)
  end
  a.notice="Fine furniture installed"
 else a.notice=furniture and "Furniture already installed" or "Need 40 gold" end
 for player in pairs(accounts) do publish(player) end
end)
local patio=part("Expansion ledger",Vector3.new(2,2,2),Vector3.new(5,1,16),dark)
prompt(patio,"Build patio (80 gold)","Expansion ledger").Triggered:Connect(function(p)
 local a=account(p)
 if not a.inside or not nearby(p,patio) then return end
 if expansion==0 and a.gold>=80 then a.gold-=80 expansion=1 addPatio() a.notice="Patio opened: two extra guests"
 else a.notice=expansion>0 and "Patio already built" or "Need 80 gold" end
 for player in pairs(accounts) do publish(player) end
end)
local exit=part("Exit",Vector3.new(3,1,3),Vector3.new(0,.5,17),stone)
prompt(exit,"Return","Hacker Tycoon").Triggered:Connect(function(p)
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
local function staffFigure(role,i,p)
 local pos=Vector3.new(-18,1.5,-10+i*4)
 local body=part(role,Vector3.new(1.5,2.5,1),pos,Color3.fromRGB(90,70,130))
 body.CanCollide=false body:SetAttribute("StaffOwner",p.UserId)
 local head=part(role.." head",Vector3.new(1,1,1),pos+Vector3.new(0,1.75,0),Color3.fromRGB(210,170,125))
 head.CanCollide=false head:SetAttribute("StaffOwner",p.UserId)
 local gui=Instance.new("BillboardGui") gui.Size=UDim2.fromOffset(150,35) gui.StudsOffset=Vector3.new(0,2,0) gui.AlwaysOnTop=true gui.Parent=head
 local label=Instance.new("TextLabel") label.Size=UDim2.fromScale(1,1) label.BackgroundTransparency=1 label.TextColor3=Color3.new(1,1,1) label.TextScaled=true label.Text=role.." | "..p.DisplayName label.Parent=gui
 return {body,head}
end
for i,job in ipairs(jobs) do
 local role,cost=job[1],job[2]
 local desk=part(role.." hiring post",Vector3.new(1.5,2,1.5),Vector3.new(-18,1,-10+i*4),dark)
 prompt(desk,"Hire "..role.." ("..cost.." gold)","Staff courtyard").Triggered:Connect(function(p)
  local a=account(p)
  if not a.inside or not nearby(p,desk) then return end
  if a.staff[role] then a.notice=role.." already hired"
  elseif a.gold<cost then a.notice="Need "..cost.." gold"
  else a.gold-=cost a.staff[role]=staffFigure(role,i,p) a.notice=role.." hired" end
  publish(p)
 end)
end
Players.PlayerRemoving:Connect(function(p)
 for _,obj in ipairs(root:GetChildren()) do
  if obj:GetAttribute("StaffOwner")==p.UserId then obj:Destroy() end
 end
end)
task.spawn(function()
 while root.Parent do
  task.wait(4)
  for p,a in pairs(accounts) do
   if a.inside and livingCharacter(p) then
    if a.staffRoles then
     for i,job in ipairs(jobs) do if table.find(a.staffRoles,job[1]) then a.staff[job[1]]=staffFigure(job[1],i,p) end end
     a.staffRoles=nil
    end
    if a.staff.Manager and a.cash>0 then a.gold+=a.cash a.cash=0 end
    if a.staff.Quartermaster and a.stock<=3 and a.gold>=5 then a.gold-=5 a.stock+=12 end
    for _,order in pairs(pending) do
     if not order.done then
      if a.staff.Cook and a.stock>0 and not a.prepared[order.name] then
       a.stock-=1 a.prepared[order.name]=true a.notice="Cook prepared "..order.name
      end
      if a.staff.Server and a.prepared[order.name] then
       a.prepared[order.name]=nil
       order.finish(p,true)
       break
      end
     end
    end
    publish(p)
   end
  end
 end
end)
local function customer(index)
 occupied[index]=true
 local npc=part("Adventurer",Vector3.new(2,3,2),Vector3.new(0,2,16),({Color3.fromRGB(60,100,70),Color3.fromRGB(110,55,45),Color3.fromRGB(55,75,110),Color3.fromRGB(125,100,55)})[(index-1)%4+1],Enum.Material.SmoothPlastic)
 npc.CanCollide=false
 local head=part("Adventurer head",Vector3.new(1.5,1.5,1.5),Vector3.new(0,4.25,16),Color3.fromRGB(211,165,120),Enum.Material.SmoothPlastic)
 head.CanCollide=false
 local details={}
 for _,spec in ipairs({
  {"Left boot",Vector3.new(.8,1,.9),Vector3.new(-.55,-1.4,0),dark},
  {"Right boot",Vector3.new(.8,1,.9),Vector3.new(.55,-1.4,0),dark},
  {"Left sleeve",Vector3.new(.65,2,.8),Vector3.new(-1.3,0,0),wood},
  {"Right sleeve",Vector3.new(.65,2,.8),Vector3.new(1.3,0,0),wood},
  {"Hat brim",Vector3.new(2,.25,2),Vector3.new(0,3,0),dark},
  {"Hat crown",Vector3.new(1.3,.7,1.3),Vector3.new(0,3.4,0),dark},
  {"Belt",Vector3.new(2.1,.3,2.1),Vector3.new(0,-.6,0),dark}
 }) do
  local detail=part(spec[1],spec[2],Vector3.new(0,2,16)+spec[3],spec[4])
  detail.CanCollide=false
  table.insert(details,{part=detail,offset=spec[3]})
 end
 local function move(pos)
  local duration=math.max(.25,(npc.Position-(origin+pos)).Magnitude/5)
  local t=TweenService:Create(npc,TweenInfo.new(duration,Enum.EasingStyle.Linear),{Position=origin+pos})
  local h=TweenService:Create(head,TweenInfo.new(duration,Enum.EasingStyle.Linear),{Position=origin+pos+Vector3.new(0,2.25,0)})
  for _,d in ipairs(details) do
   TweenService:Create(d.part,TweenInfo.new(duration,Enum.EasingStyle.Linear),{Position=origin+pos+d.offset}):Play()
  end
  t:Play() h:Play() t.Completed:Wait()
 end
 move(Vector3.new(0,2,seats[index].Z)) move(seats[index])
 local served=false
 local order=menu[rng:NextInteger(1,#menu)]
 local q=prompt(npc,"Serve "..order.name,"Order: "..order.name)
 local entry={name=order.name,done=false}
 local orderGui=Instance.new("BillboardGui") orderGui.Size=UDim2.fromOffset(130,35) orderGui.StudsOffset=Vector3.new(0,2,0) orderGui.AlwaysOnTop=true orderGui.Parent=head
 local orderLabel=Instance.new("TextLabel") orderLabel.Size=UDim2.fromScale(1,1) orderLabel.BackgroundColor3=dark orderLabel.TextColor3=Color3.fromRGB(255,220,155) orderLabel.TextScaled=true orderLabel.Text=order.name orderLabel.Parent=orderGui
 local function finish(p,automatic)
  local a=account(p)
  if served or not a.inside or not livingCharacter(p) or (not automatic and not nearby(p,npc)) then return end
  if not automatic and a.item~=order.name then a.notice="Guest wants "..order.name publish(p) return end
  served=true entry.done=true q.Enabled=false orderLabel.Text="Thank you!"
  if not automatic then a.ale=false a.item="" end
  local reward=order.price*a.level+(furniture and 3 or 0)+(a.staff.Bard and 5 or 0)
  a.reputation+=1
  a.cash+=reward a.served+=1 a.notice="Earned "..reward.." gold; collect at cashbox" publish(p)
 end
 entry.finish=finish pending[index]=entry
 q.Triggered:Connect(function(p) finish(p,false) end)
 local deadline=os.clock()+((owner and Players:GetPlayerByUserId(owner) and account(Players:GetPlayerByUserId(owner)).staff.Bard) and 90 or 60)
 repeat task.wait(.5) until served or os.clock()>=deadline
 entry.done=true pending[index]=nil
 q:Destroy()
 move(Vector3.new(0,2,seats[index].Z)) move(Vector3.new(0,2,16))
 npc:Destroy() head:Destroy() for _,d in ipairs(details) do d.part:Destroy() end occupied[index]=nil
end
task.spawn(function()
 while root.Parent do
  local active=false
  for _,a in pairs(accounts) do if a.inside then active=true break end end
  if active then
   for i=1,#seats do if not occupied[i] then occupied[i]=true task.spawn(customer,i) break end end
  end
  task.wait(6)
 end
end)
print("[TavernPrototype] Studio-only prototype ready. Chat !tavern to enter.")
