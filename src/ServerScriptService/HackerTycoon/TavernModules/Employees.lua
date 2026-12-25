local Players=game:GetService("Players")
local M={}
function M.start(ctx)
local part,root,origin,seats,rng,wood,stone,dark,iron,counter=ctx.part,ctx.root,ctx.origin,ctx.seats,ctx.rng,ctx.wood,ctx.stone,ctx.dark,ctx.iron,ctx.counter
local account,publish,nearby,prompt,livingCharacter=ctx.account,ctx.publish,ctx.nearby,ctx.prompt,ctx.livingCharacter
local accounts,jobs,pending,menu,occupied=ctx.accounts,ctx.jobs,ctx.pending,ctx.menu,ctx.occupied
local colors={Cook=Color3.fromRGB(170,140,85),Server=Color3.fromRGB(70,120,90),Manager=Color3.fromRGB(90,70,130),Quartermaster=Color3.fromRGB(105,75,45),Bard=Color3.fromRGB(140,55,85)}
local figures={}
local orderAge=setmetatable({}, {__mode="k"})
local sequence=0
local stations={Cook=Vector3.new(3,2,-4),Server=Vector3.new(0,2,4),Manager=Vector3.new(4,2,-6),Quartermaster=Vector3.new(12,2,-1),Bard=Vector3.new(-5,2,10)}
local function staffFigure(role,i,p)
 local pos=Vector3.new(-18,1.5,-10+i*4)
 pos=stations[role] or pos
 local body=part(role,Vector3.new(1.5,2.5,1),pos,colors[role] or Color3.fromRGB(90,70,130))
 body.CanCollide=false body:SetAttribute("StaffOwner",p.UserId)
 local head=part(role.." head",Vector3.new(1,1,1),pos+Vector3.new(0,1.75,0),Color3.fromRGB(210,170,125))
 head.CanCollide=false head:SetAttribute("StaffOwner",p.UserId)
 local gui=Instance.new("BillboardGui") gui.Size=UDim2.fromOffset(150,35) gui.StudsOffset=Vector3.new(0,2,0) gui.AlwaysOnTop=true gui.MaxDistance=45 gui.Parent=head
 local label=Instance.new("TextLabel") label.Size=UDim2.fromScale(1,1) label.BackgroundTransparency=1 label.TextColor3=Color3.new(1,1,1) label.TextScaled=true label.Text=role.." | "..p.DisplayName label.Parent=gui
 local figure={body,head}
 local details={}
 local function detail(name,size,offset,color)
  local obj=part(role.." "..name,size,pos+offset,color)
  obj.CanCollide=false obj:SetAttribute("StaffOwner",p.UserId)
  table.insert(details,{obj=obj,offset=offset})
 end
 detail("left arm",Vector3.new(.45,1.5,.55),Vector3.new(-1,0,0),colors[role])
 detail("right arm",Vector3.new(.45,1.5,.55),Vector3.new(1,0,0),colors[role])
 detail("left boot",Vector3.new(.55,.8,.7),Vector3.new(-.4,-1.55,0),dark)
 detail("right boot",Vector3.new(.55,.8,.7),Vector3.new(.4,-1.55,0),dark)
 local hats={Cook=Vector3.new(1.3,.7,1.3),Server=Vector3.new(1.2,.25,1.2),Manager=Vector3.new(1.5,.4,1.5),Quartermaster=Vector3.new(1.2,.5,1.2),Bard=Vector3.new(1.7,.3,1.4)}
 detail("cap",hats[role] or Vector3.new(1.2,.3,1.2),Vector3.new(0,2.4,0),role=="Cook" and Color3.fromRGB(235,220,190) or dark)
 detail(role=="Server" and "tray" or "work apron",role=="Server" and Vector3.new(1.5,.15,1) or Vector3.new(1.1,1.5,.12),role=="Server" and Vector3.new(0,-.15,-1.1) or Vector3.new(0,-.35,-.57),role=="Server" and wood or colors[role]:Lerp(Color3.new(1,1,1),.35))
 figures[figure]={label=label,home=body.Position,role=role,owner=p,details=details}
 return figure
end
for i,job in ipairs(jobs) do
 local role,cost=job[1],job[2]
 local desk=part(role.." hiring post",Vector3.new(1.5,2,1.5),Vector3.new(-18,1,-10+i*4),dark)
 prompt(desk,"Hire "..role.." ("..cost.." gold)","Staff courtyard").Triggered:Connect(function(p)
  local a=account(p)
  if not a.inside or not livingCharacter(p) or not nearby(p,desk) then return end
  if a.staff[role] or (a.staffRoles and table.find(a.staffRoles,role)) then a.notice=role.." already hired"
  elseif a.gold<cost then a.notice=role..": "..(cost-a.gold).." more gold needed"
  else a.gold-=cost a.staff[role]=staffFigure(role,i,p) a.notice=role.." hired" end
  publish(p)
 end)
end
Players.PlayerRemoving:Connect(function(p)
 for figure,data in pairs(figures) do if data.owner==p then figures[figure]=nil end end
 for _,obj in ipairs(root:GetChildren()) do
  if obj:GetAttribute("StaffOwner")==p.UserId then obj:Destroy() end
 end
end)
-- Work is reserved by the figure's busy flag, not by debiting inventory.
local function activity(p,a,figure,message,destination,complete,workSeconds,stillNeeded)
 local data=figures[figure]
 if not data or data.busy or not figure[1].Parent or not figure[2].Parent or not data.label.Parent then return end
 local character=p.Character
 local visit=a.lastTravel
 local function valid()
  for _,d in ipairs(data.details) do if not d.obj.Parent then return false end end
  return root.Parent and figures[figure]==data and figure[1].Parent and figure[2].Parent
   and data.label.Parent and accounts[p]==a and a.inside and p.Character==character and a.lastTravel==visit and livingCharacter(p)
 end
 data.busy=true
 data.label.Text=data.role.." | "..message
 task.spawn(function()
  local rotation=CFrame.identity
  local function pose(pos,phase,working)
   figure[1].CFrame=CFrame.new(pos)*rotation
   figure[2].CFrame=CFrame.new(pos+Vector3.new(0,1.75,0))*rotation
   for i,d in ipairs(data.details) do
    local angle=0
    if i<=4 and phase then
     if working then
      if i<=2 then
       if message=="Cooking Ale" then angle=-.8+math.sin(phase*.6)*.2
       elseif message=="Cooking Bread" then angle=-.65+math.sin(phase+i*math.pi)*.45
       elseif message=="Cooking Stew" then angle=-.65+math.sin(phase)*.3
       elseif message=="Cooking Roast" then angle=-.45+math.sin(phase*.5+i)*.5
       elseif data.role=="Server" then angle=-1.1
       elseif data.role=="Bard" then angle=-.4+math.sin(phase*1.3+i)*.65
       elseif data.role=="Quartermaster" then angle=-.9+math.sin(phase*.6)*.25
       else angle=-.35+math.sin(phase*.8+i)*.2 end
      end
     else angle=(data.role=="Server" and i<=2) and -.85 or math.sin(phase+(i%2)*math.pi)*.4 end
    end
    d.obj.CFrame=CFrame.new(pos+rotation:VectorToWorldSpace(d.offset))*rotation*CFrame.Angles(angle,0,0)
   end
  end
  local function travel(target,checkDemand)
   if not valid() then return false end
   local from=figure[1].Position
   local delta=target-from
   local flat=Vector3.new(delta.X,0,delta.Z)
   if flat.Magnitude>.01 then rotation=CFrame.lookAt(Vector3.zero,flat.Unit) end
   local duration=math.max(.15,delta.Magnitude/7)
   local started=os.clock()
   while valid() and (not checkDemand or not stillNeeded or stillNeeded()) do
    local elapsed=os.clock()-started
    local alpha=math.min(1,elapsed/duration)
    pose(from:Lerp(target,alpha),elapsed*10,false)
    if alpha>=1 then return true end
    task.wait(.05)
   end
   return false
  end
  local function route(target,checkDemand)
   if data.role=="Server" then
    local current=figure[1].Position-origin
    local dest=target-origin
    if not travel(origin+Vector3.new(0,2,current.Z),checkDemand) then return false end
    if not travel(origin+Vector3.new(0,2,dest.Z),checkDemand) then return false end
   end
   return travel(target,checkDemand)
  end
  local ok,err=pcall(function()
   local target=destination and origin+destination or data.home+Vector3.new(.65,.15,0)
   if route(target,true) then
    local untilTime=os.clock()+(workSeconds or .4)
    while valid() and (not stillNeeded or stillNeeded()) and os.clock()<untilTime do
     pose(target,os.clock()*8,true) task.wait(.05)
    end
    if valid() and (not stillNeeded or stillNeeded()) then
     if complete then complete() publish(p) end
    end
   end
   if valid() and data.role~="Cook" and data.role~="Server" then route(data.home,false) end
  end)
  if not ok then warn("[Tavern staff] "..tostring(err)) end
  if figures[figure]==data and figure[1].Parent and figure[2].Parent then
   local keepPosition=valid() and (data.role=="Cook" or data.role=="Server")
   local resting=keepPosition and figure[1].Position or data.home
   local facing=keepPosition and figure[1].CFrame.Rotation or CFrame.identity
   figure[1].CFrame=CFrame.new(resting)*facing
   figure[2].CFrame=CFrame.new(resting+Vector3.new(0,1.75,0))*facing
   for _,d in ipairs(data.details) do if d.obj.Parent then d.obj.CFrame=CFrame.new(resting+facing:VectorToWorldSpace(d.offset))*facing end end
   if data.label.Parent then data.label.Text=data.role.." | Ready" end
  end
  data.busy=false
 end)
 return true
end
local function inventory(a)
 local n=a.stock+(a.item~="" and 1 or 0)+(a.readyAt>0 and 1 or 0)
 for _,ready in pairs(a.prepared) do if ready then n+=1 end end
 return n
end
task.spawn(function()
 while root.Parent do
  task.wait(1)
  for p,a in pairs(accounts) do
   if a.inside and livingCharacter(p) then
    if a.staffRoles then
     for i,job in ipairs(jobs) do if table.find(a.staffRoles,job[1]) and not a.staff[job[1]] then a.staff[job[1]]=staffFigure(job[1],i,p) end end
     a.staffRoles=nil
    end
    for role,figure in pairs(a.staff) do
     local data=figures[figure]
     if data and not data.busy and data.label.Parent then data.label.Text=role.." | Ready" end
    end
    if a.staff.Bard then activity(p,a,a.staff.Bard,"Performing") end
    if a.staff.Manager and a.cash>0 then
     activity(p,a,a.staff.Manager,"Collecting gold",Vector3.new(4,2,-7),function()
      a.gold+=a.cash a.cash=0
     end)
    end
    if a.staff.Quartermaster and a.stock<=3 and inventory(a)<60 and a.gold>=math.ceil(math.min(12,60-inventory(a))*5/12) then
     activity(p,a,a.staff.Quartermaster,"Restocking",Vector3.new(12,2,-2),function()
      local quantity=math.min(12,math.max(0,60-inventory(a)))
      local cost=math.ceil(quantity*5/12)
      if a.stock<=3 and quantity>0 and a.gold>=cost then a.gold-=cost a.stock+=quantity end
     end)
    end
    local demand={}
    local queue={}
    for seatIndex,order in pairs(pending) do
     if not order.done then
      demand[order.name]=true
      if not orderAge[order] then sequence+=1 orderAge[order]=sequence end
      table.insert(queue,{seat=seatIndex,order=order})
     end
    end
    table.sort(queue,function(x,y) return orderAge[x.order]<orderAge[y.order] end)
    for name,ready in pairs(a.prepared) do
     if ready and not demand[name] then a.prepared[name]=nil a.stock+=1 end
    end
    for _,job in ipairs(queue) do
     local seatIndex,order=job.seat,job.order
     if not order.done then
      local name=order.name
      if a.staff.Cook and a.stock>0 and not a.prepared[name] then
       local assigned=activity(p,a,a.staff.Cook,"Cooking "..name,({Ale=Vector3.new(0,2,-6),Bread=Vector3.new(-6,2,-3),Stew=Vector3.new(6,2,-3),Roast=Vector3.new(10,2,0)})[name],function()
        if pending[seatIndex]==order and not order.done and a.stock>0 and not a.prepared[name] then
         a.stock-=1 a.prepared[name]=true a.notice="Cook prepared "..name
        end
       end,({Ale=1,Bread=2,Stew=3,Roast=4})[name] or 1,function()
        return pending[seatIndex]==order and not order.done and a.stock>0 and not a.prepared[name]
       end)
       if assigned then break end
      end
     end
    end
    for _,job in ipairs(queue) do
     local seatIndex,order=job.seat,job.order
     local name=order.name
     if not order.done then
      if a.staff.Server and a.prepared[name] then
       activity(p,a,a.staff.Server,"Serving "..name,seats[seatIndex] and Vector3.new(seats[seatIndex].X-math.sign(seats[seatIndex].X)*3.5,2,seats[seatIndex].Z),function()
        if pending[seatIndex]==order and not order.done and a.prepared[name] then
         local before=a.served
         order.finish(p,true)
         if a.served>before then a.prepared[name]=nil end
        end
       end,.65,function()
        return pending[seatIndex]==order and not order.done and a.prepared[name]
       end)
       break
      end
     end
    end
    publish(p)
   end
  end
 end
end)

end
return M
