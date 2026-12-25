local Players=game:GetService("Players")
local M={}
function M.start(ctx)
local part,root,origin,seats,rng,wood,stone,dark,iron,counter=ctx.part,ctx.root,ctx.origin,ctx.seats,ctx.rng,ctx.wood,ctx.stone,ctx.dark,ctx.iron,ctx.counter
local account,publish,nearby,prompt,livingCharacter=ctx.account,ctx.publish,ctx.nearby,ctx.prompt,ctx.livingCharacter
local accounts,jobs,pending,menu,occupied=ctx.accounts,ctx.jobs,ctx.pending,ctx.menu,ctx.occupied
local function customer(index)
 occupied[index]=true
 local kind=rng:NextInteger(1,4)
 local personality=({"Traveler","Mercenary","Merchant","Pilgrim"})[kind]
 local speed=rng:NextNumber(4.5,6)*({1,.95,1.05,.9})[kind]
 local patience=rng:NextInteger(55,75)+({0,-5,0,5})[kind]
 local npc=part("Adventurer",Vector3.new(2,3,2),Vector3.new(0,2,16),({Color3.fromRGB(60,100,70),Color3.fromRGB(110,55,45),Color3.fromRGB(55,75,110),Color3.fromRGB(125,100,55)})[kind],Enum.Material.SmoothPlastic)
 npc.CanCollide=false
 local head=part("Adventurer head",Vector3.new(1.5,1.5,1.5),Vector3.new(0,4.25,16),Color3.fromRGB(211,165,120),Enum.Material.SmoothPlastic)
 head.CanCollide=false
 local details={}
 local accessory=({{"Travel pack",Vector3.new(1.45,1.65,.65),Vector3.new(0,.15,1.25),wood},{"Shoulder guard",Vector3.new(.85,.65,1.1),Vector3.new(-1.25,.85,0),iron},{"Coin satchel",Vector3.new(.7,.85,.65),Vector3.new(1.15,-.65,.45),wood},{"Pilgrim cloak",Vector3.new(1.8,2.3,.25),Vector3.new(0,.1,1.15),dark}})[kind]
 for _,spec in ipairs({
  {"Left boot",Vector3.new(.8,1,.9),Vector3.new(-.55,-1.4,0),dark},
  {"Right boot",Vector3.new(.8,1,.9),Vector3.new(.55,-1.4,0),dark},
  {"Left sleeve",Vector3.new(.65,2,.8),Vector3.new(-1.3,0,0),wood},
  {"Right sleeve",Vector3.new(.65,2,.8),Vector3.new(1.3,0,0),wood},
  {"Hat brim",Vector3.new(2,.25,2),Vector3.new(0,3,0),dark},
  {"Hat crown",Vector3.new(1.3,.7,1.3),Vector3.new(0,3.4,0),dark},
  {"Belt",Vector3.new(2.1,.3,2.1),Vector3.new(0,-.6,0),dark},
  accessory
 }) do
  local detailColor=spec[4]
  if spec[1]=="Hat brim" or spec[1]=="Hat crown" then detailColor=({wood,iron,dark,Color3.fromRGB(145,120,80)})[kind] end
  local detail=part(spec[1],spec[2],Vector3.new(0,2,16)+spec[3],detailColor)
  detail.CanCollide=false
  table.insert(details,{part=detail,offset=spec[3]})
 end
 local function alive()
  if not root.Parent or not npc.Parent or not head.Parent then return false end
  for _,d in ipairs(details) do if not d.part.Parent then return false end end
  return true
 end
 local function pose(position,rotation,phase,seated)
  npc.CFrame=CFrame.new(position)*rotation
  local glance=seated and phase and math.sin(phase*.7)*({.13,.07,.18,.05})[kind] or 0
  head.CFrame=CFrame.new(position+Vector3.new(0,2.25,0))*rotation*CFrame.Angles(0,glance,0)
  for j,d in ipairs(details) do
   local offset=d.offset
   local angle=0
   if seated and j<=2 then offset=Vector3.new(offset.X,-1.05,-.85) angle=-math.pi/2
   elseif seated and j<=4 then angle=-.45+(phase and math.sin(phase+j)*.06 or 0)
   elseif phase and j<=4 then angle=math.sin(phase+(j%2)*math.pi)*.32 end
   d.part.CFrame=CFrame.new(position+rotation:VectorToWorldSpace(offset))*rotation*CFrame.Angles(angle,0,0)
  end
 end
 local owner=ctx.owner and Players:GetPlayerByUserId(ctx.owner)
 local ownerAccount=owner and accounts[owner]
 local visit=ownerAccount and ownerAccount.lastTravel
 local function activeVisit()
  return ownerAccount and accounts[owner]==ownerAccount and ownerAccount.inside and ownerAccount.lastTravel==visit and livingCharacter(owner)
 end
 local function move(pos,arriving)
  if not alive() then return false end
  local from=npc.Position
  local target=origin+pos
  local delta=target-from
  local flat=Vector3.new(delta.X,0,delta.Z)
  local rotation=flat.Magnitude>.01 and CFrame.lookAt(Vector3.zero,flat.Unit) or npc.CFrame.Rotation
  local duration=math.max(.15,delta.Magnitude/speed)
  local started=os.clock()
  while alive() and (not arriving or activeVisit()) do
   local elapsed=os.clock()-started
   local alpha=math.min(1,elapsed/duration)
   pose(from:Lerp(target,alpha),rotation,elapsed*9,false)
   if alpha>=1 then pose(target,rotation,nil,false) return true end
   task.wait(.05)
  end
  return false
 end
 local function cleanup()
  npc:Destroy() head:Destroy()
  for _,d in ipairs(details) do d.part:Destroy() end
  occupied[index]=nil
 end
 local seat=seats[index]
 -- Follow the central aisle, then approach the bench from its aisle-facing end.
 -- Patio guests stay outdoors; indoor guests pass through the central doorway.
 local aisle=Vector3.new(0,2,seat.Z)
 local approach=Vector3.new(seat.X-math.sign(seat.X)*3.5,2,seat.Z)
 local sitPosition=origin+seat+Vector3.new(0,.65,.12)
 local facing=CFrame.lookAt(Vector3.zero,Vector3.new(0,0,-1))
 if not move(aisle,true) or not move(approach,true) or not activeVisit() then cleanup() return end
 -- Final short transition onto the bench, rather than walking through its seat.
 pose(sitPosition,facing,nil,true)
 local served=false
 local expired=false
 local deadline=os.clock()+patience
 if ownerAccount.staff.Bard then deadline+=30 end
 local order=menu[rng:NextInteger(1,#menu)]
 local q=prompt(npc,"Serve "..order.name,"Order: "..order.name)
 local entry={name=order.name,done=false}
 local orderGui=Instance.new("BillboardGui") orderGui.Size=UDim2.fromOffset(170,48) orderGui.StudsOffset=Vector3.new(0,2,0) orderGui.AlwaysOnTop=true orderGui.MaxDistance=45 orderGui.Parent=head
 local orderLabel=Instance.new("TextLabel") orderLabel.Size=UDim2.fromScale(1,1) orderLabel.BackgroundColor3=dark orderLabel.TextColor3=Color3.fromRGB(255,220,155) orderLabel.TextScaled=true orderLabel.Text=personality.." | "..order.name orderLabel.Parent=orderGui
 local function finish(p,automatic)
  local a=accounts[p]
  if not a or not activeVisit() or p~=owner or p.UserId~=ctx.owner or not alive() or pending[index]~=entry or served or expired or os.clock()>=deadline or not a.inside or not livingCharacter(p) or (not automatic and not nearby(p,npc)) then return end
  if not automatic and a.item~=order.name then a.notice="Guest wants "..order.name publish(p) return end
  local reward=order.price*a.level+(ctx.furniture and 3 or 0)+(a.staff.Bard and 5 or 0)
  served=true entry.done=true q.Enabled=false orderLabel.Text="Thank you! +"..reward.." gold"
  orderLabel.TextColor3=Color3.fromRGB(155,235,155)
  if not automatic then a.ale=false a.item="" end
  a.reputation+=1
  a.cash+=reward a.served+=1 a.notice="Earned "..reward.." gold; collect at cashbox" publish(p)
 end
 entry.finish=finish pending[index]=entry
 q.Triggered:Connect(function(p) finish(p,false) end)
 while not served and os.clock()<deadline and alive() do
  local remaining=math.max(0,math.ceil(deadline-os.clock()))
  if not activeVisit() then break end
  pose(sitPosition,facing,os.clock()+index,true)
  orderLabel.Text=personality.." | "..order.name.."\n"..remaining.."s remaining"
  orderLabel.TextColor3=remaining<=10 and Color3.fromRGB(255,125,100) or Color3.fromRGB(255,220,155)
  task.wait(.5)
 end
 expired=not served
 entry.done=true
 if pending[index]==entry then pending[index]=nil end
 q.Enabled=false
 if alive() then
  if expired then orderLabel.Text="Leaving hungry" else task.wait(1.25) end
 end
 q:Destroy()
 if alive() then
  pose(origin+approach,facing,nil,false)
  if move(aisle) then move(Vector3.new(0,2,16)) end
 end
 cleanup()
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
