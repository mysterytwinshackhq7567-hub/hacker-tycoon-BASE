local Players=game:GetService("Players")
local TweenService=game:GetService("TweenService")
local M={}
function M.start(ctx)
local part,root,origin,seats,rng,wood,stone,dark,iron,counter=ctx.part,ctx.root,ctx.origin,ctx.seats,ctx.rng,ctx.wood,ctx.stone,ctx.dark,ctx.iron,ctx.counter
local account,publish,nearby,prompt,livingCharacter=ctx.account,ctx.publish,ctx.nearby,ctx.prompt,ctx.livingCharacter
local accounts,jobs,pending,menu,occupied=ctx.accounts,ctx.jobs,ctx.pending,ctx.menu,ctx.occupied
local colors={Cook=Color3.fromRGB(170,140,85),Server=Color3.fromRGB(70,120,90),Manager=Color3.fromRGB(90,70,130),Quartermaster=Color3.fromRGB(105,75,45),Bard=Color3.fromRGB(140,55,85)}
local figures={}
local stations={Cook=Vector3.new(3,2,-4),Server=Vector3.new(0,2,4),Manager=Vector3.new(4,2,-6),Quartermaster=Vector3.new(12,2,-1),Bard=Vector3.new(-5,2,10)}
local function staffFigure(role,i,p)
 local pos=Vector3.new(-18,1.5,-10+i*4)
 pos=stations[role] or pos
 local body=part(role,Vector3.new(1.5,2.5,1),pos,colors[role] or Color3.fromRGB(90,70,130))
 body.CanCollide=false body:SetAttribute("StaffOwner",p.UserId)
 local head=part(role.." head",Vector3.new(1,1,1),pos+Vector3.new(0,1.75,0),Color3.fromRGB(210,170,125))
 head.CanCollide=false head:SetAttribute("StaffOwner",p.UserId)
 local gui=Instance.new("BillboardGui") gui.Size=UDim2.fromOffset(150,35) gui.StudsOffset=Vector3.new(0,2,0) gui.AlwaysOnTop=true gui.Parent=head
 local label=Instance.new("TextLabel") label.Size=UDim2.fromScale(1,1) label.BackgroundTransparency=1 label.TextColor3=Color3.new(1,1,1) label.TextScaled=true label.Text=role.." | "..p.DisplayName label.Parent=gui
 local figure={body,head}
 figures[figure]={label=label,home=body.Position,role=role,owner=p}
 return figure
end
for i,job in ipairs(jobs) do
 local role,cost=job[1],job[2]
 local desk=part(role.." hiring post",Vector3.new(1.5,2,1.5),Vector3.new(-18,1,-10+i*4),dark)
 prompt(desk,"Hire "..role.." ("..cost.." gold)","Staff courtyard").Triggered:Connect(function(p)
  local a=account(p)
  if not a.inside or not livingCharacter(p) or not nearby(p,desk) then return end
  if a.staff[role] then a.notice=role.." already hired"
  elseif a.gold<cost then a.notice="Need "..cost.." gold"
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
local function activity(figure,message,destination)
 local data=figures[figure]
 if not data or not figure[1].Parent or not figure[2].Parent then return end
 data.label.Text=data.role.." | "..message
 if data.busy then return end
 data.busy=true
 task.spawn(function()
  local function travel(target)
   if not figures[figure] or not figure[1].Parent or not figure[2].Parent then return false end
   local duration=math.max(.2,(figure[1].Position-target).Magnitude/7)
   local tween=TweenService:Create(figure[1],TweenInfo.new(duration,Enum.EasingStyle.Linear),{Position=target})
   TweenService:Create(figure[2],TweenInfo.new(duration,Enum.EasingStyle.Linear),{Position=target+Vector3.new(0,1.75,0)}):Play()
   tween:Play() tween.Completed:Wait()
   return figures[figure]~=nil
  end
  local target=destination and origin+destination or data.home+Vector3.new(.65,.15,0)
  if travel(target) then task.wait(.4) travel(data.home) end
  data.busy=false
 end)
end
task.spawn(function()
 while root.Parent do
  task.wait(4)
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
    if a.staff.Bard then activity(a.staff.Bard,"Performing") end
    if a.staff.Manager and a.cash>0 then a.gold+=a.cash a.cash=0 activity(a.staff.Manager,"Collecting gold") end
    if a.staff.Quartermaster and a.stock<=3 and a.gold>=5 then a.gold-=5 a.stock+=12 activity(a.staff.Quartermaster,"Restocking") end
    local demand={}
    for _,order in pairs(pending) do if not order.done then demand[order.name]=true end end
    for name,ready in pairs(a.prepared) do
     if ready and not demand[name] then a.prepared[name]=nil a.stock+=1 end
    end
    for seatIndex,order in pairs(pending) do
     if not order.done then
      if a.staff.Cook and a.stock>0 and not a.prepared[order.name] and not (figures[a.staff.Cook] and figures[a.staff.Cook].busy) then
       a.stock-=1 a.prepared[order.name]=true a.notice="Cook prepared "..order.name activity(a.staff.Cook,"Cooking "..order.name,({Ale=Vector3.new(0,2,-6),Bread=Vector3.new(-6,2,-3),Stew=Vector3.new(6,2,-3),Roast=Vector3.new(10,2,0)})[order.name])
      end
      if a.staff.Server and a.prepared[order.name] and not (figures[a.staff.Server] and figures[a.staff.Server].busy) then
       order.finish(p,true)
       if order.done then
        a.prepared[order.name]=nil
        activity(a.staff.Server,"Serving "..order.name,seats[seatIndex] and Vector3.new(seats[seatIndex].X*.65,2,seats[seatIndex].Z))
       end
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
