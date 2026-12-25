local Players=game:GetService("Players")
local TweenService=game:GetService("TweenService")
local M={}
function M.start(ctx)
local part,root,origin,seats,rng,wood,stone,dark,iron,counter=ctx.part,ctx.root,ctx.origin,ctx.seats,ctx.rng,ctx.wood,ctx.stone,ctx.dark,ctx.iron,ctx.counter
local account,publish,nearby,prompt,livingCharacter=ctx.account,ctx.publish,ctx.nearby,ctx.prompt,ctx.livingCharacter
local accounts,jobs,pending,menu,occupied=ctx.accounts,ctx.jobs,ctx.pending,ctx.menu,ctx.occupied
local function customer(index)
 occupied[index]=true
 local kind=rng:NextInteger(1,4)
 local personality=({"Traveler","Mercenary","Merchant","Pilgrim"})[kind]
 local speed=rng:NextNumber(4.5,6)
 local patience=rng:NextInteger(55,75)
 local npc=part("Adventurer",Vector3.new(2,3,2),Vector3.new(0,2,16),({Color3.fromRGB(60,100,70),Color3.fromRGB(110,55,45),Color3.fromRGB(55,75,110),Color3.fromRGB(125,100,55)})[kind],Enum.Material.SmoothPlastic)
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
 local function face(direction)
  local flat=Vector3.new(direction.X,0,direction.Z)
  if flat.Magnitude<.01 then return end
  local rotation=CFrame.lookAt(Vector3.zero,flat.Unit)
  npc.CFrame=CFrame.new(npc.Position)*rotation
  head.CFrame=CFrame.new(head.Position)*rotation
  for _,d in ipairs(details) do
   d.part.CFrame=CFrame.new(npc.Position+rotation:VectorToWorldSpace(d.offset))*rotation
  end
  return rotation
 end
 local function move(pos)
  if not npc.Parent then return end
  local rotation=face(origin+pos-npc.Position) or npc.CFrame.Rotation
  local duration=math.max(.25,(npc.Position-(origin+pos)).Magnitude/speed)
  local t=TweenService:Create(npc,TweenInfo.new(duration,Enum.EasingStyle.Linear),{Position=origin+pos})
  local h=TweenService:Create(head,TweenInfo.new(duration,Enum.EasingStyle.Linear),{Position=origin+pos+Vector3.new(0,2.25,0)})
  for _,d in ipairs(details) do
   TweenService:Create(d.part,TweenInfo.new(duration,Enum.EasingStyle.Linear),{Position=origin+pos+rotation:VectorToWorldSpace(d.offset)}):Play()
  end
  t:Play() h:Play()
  local walking=true
  task.spawn(function()
   local phase=0
   while walking and npc.Parent do
    phase+=.65
    for j=1,4 do
     local d=details[j]
     if d.part.Parent then d.part.CFrame=CFrame.new(d.part.Position)*rotation*CFrame.Angles(math.rad(math.sin(phase+j*math.pi)*18),0,0) end
    end
    task.wait(.08)
   end
  end)
  t.Completed:Wait() walking=false
  for j=1,4 do if details[j].part.Parent then details[j].part.CFrame=CFrame.new(details[j].part.Position)*rotation end end
 end
 local seat=seats[index]
 local aisle=Vector3.new(0,2,seat.Z)
 move(aisle) move(seat)
 face(Vector3.new(0,0,-1))
 local served=false
 local expired=false
 local deadline=os.clock()+patience
 local owner=ctx.owner and Players:GetPlayerByUserId(ctx.owner)
 if owner and account(owner).staff.Bard then deadline+=30 end
 local order=menu[rng:NextInteger(1,#menu)]
 local q=prompt(npc,"Serve "..order.name,"Order: "..order.name)
 local entry={name=order.name,done=false}
 local orderGui=Instance.new("BillboardGui") orderGui.Size=UDim2.fromOffset(170,48) orderGui.StudsOffset=Vector3.new(0,2,0) orderGui.AlwaysOnTop=true orderGui.MaxDistance=45 orderGui.Parent=head
 local orderLabel=Instance.new("TextLabel") orderLabel.Size=UDim2.fromScale(1,1) orderLabel.BackgroundColor3=dark orderLabel.TextColor3=Color3.fromRGB(255,220,155) orderLabel.TextScaled=true orderLabel.Text=personality.." | "..order.name orderLabel.Parent=orderGui
 local function finish(p,automatic)
  local a=account(p)
  if served or expired or os.clock()>=deadline or not a.inside or not livingCharacter(p) or (not automatic and not nearby(p,npc)) then return end
  if not automatic and a.item~=order.name then a.notice="Guest wants "..order.name publish(p) return end
  served=true entry.done=true q.Enabled=false orderLabel.Text="Thank you! +"..order.price*a.level.." base gold"
  orderLabel.TextColor3=Color3.fromRGB(155,235,155)
  if not automatic then a.ale=false a.item="" end
  local reward=order.price*a.level+(ctx.furniture and 3 or 0)+(a.staff.Bard and 5 or 0)
  a.reputation+=1
  a.cash+=reward a.served+=1 a.notice="Earned "..reward.." gold; collect at cashbox" publish(p)
 end
 entry.finish=finish pending[index]=entry
 q.Triggered:Connect(function(p) finish(p,false) end)
 while not served and os.clock()<deadline and root.Parent do
  local remaining=math.max(0,math.ceil(deadline-os.clock()))
  orderLabel.Text=personality.." | "..order.name.."\n"..remaining.."s remaining"
  orderLabel.TextColor3=remaining<=10 and Color3.fromRGB(255,125,100) or Color3.fromRGB(255,220,155)
  task.wait(.5)
 end
 expired=not served
 if expired then orderLabel.Text="Leaving hungry" else task.wait(1.25) end
 entry.done=true pending[index]=nil
 q:Destroy()
 if root.Parent then move(aisle) move(Vector3.new(0,2,16)) end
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

end
return M
