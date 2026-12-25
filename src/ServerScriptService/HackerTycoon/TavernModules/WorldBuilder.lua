local M={}
function M.build()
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
-- Engine-managed ambient effects: no frame callbacks or global lighting changes.
glow.Brightness=1.2
glow.Shadows=false
local sparks=Instance.new("ParticleEmitter")
sparks.Name="Hearth sparks"
sparks.Texture="rbxasset://textures/particles/sparkles_main.dds"
sparks.Rate=3
sparks.Lifetime=NumberRange.new(.5,1.2)
sparks.Speed=NumberRange.new(1,2.5)
sparks.Acceleration=Vector3.new(0,1,0)
sparks.SpreadAngle=Vector2.new(20,20)
sparks.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,.12),NumberSequenceKeypoint.new(1,0)})
sparks.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.2),NumberSequenceKeypoint.new(1,1)})
sparks.Color=ColorSequence.new(Color3.fromRGB(255,207,115),Color3.fromRGB(220,92,35))
sparks.LightEmission=.8
sparks.Parent=fire
local TweenService=game:GetService("TweenService")
local hearthPulse=TweenService:Create(glow,TweenInfo.new(.85,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),{Brightness=1.65})
hearthPulse:Play()
root.Destroying:Connect(function() hearthPulse:Cancel() end)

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
-- Decorative world details remain non-interactive; existing gameplay anchors stay unchanged.
local function decoration(name,size,pos,color,material)
 local p=part(name,size,pos,color,material)
 p.CanCollide=false
 p.CanTouch=false
 p.CanQuery=false
 -- Small decorative pieces need no individual shadow maps.
 if math.max(size.X,size.Y,size.Z)<=1 then p.CastShadow=false end
 return p
end
local brass=Color3.fromRGB(184,137,67)
local linen=Color3.fromRGB(181,139,91)
for _,z in ipairs({-8,0,8}) do
 for _,x in ipairs({-15.1,15.1}) do
  decoration("Timber wall stud",Vector3.new(.3,9,.35),Vector3.new(x,5,z),dark)
  decoration("Iron wall sconce",Vector3.new(.8,.25,.8),Vector3.new(x,7,z),iron,Enum.Material.Metal)
  local glowPart=decoration("Sconce flame",Vector3.new(.35,.7,.35),Vector3.new(x,7.5,z),Color3.fromRGB(255,164,59),Enum.Material.Neon)
  local glowLight=Instance.new("PointLight")
  glowLight.Color=glowPart.Color glowLight.Range=10 glowLight.Brightness=.65 glowLight.Shadows=false glowLight.Parent=glowPart
 end
end
for _,z in ipairs({-10,10}) do
 for _,x in ipairs({-12,12}) do
  decoration("Ceiling cross timber",Vector3.new(7,.55,.55),Vector3.new(x,9.3,z),dark)
 end
end
for _,x in ipairs({-9,9}) do
 for _,z in ipairs({-2,6}) do
  decoration("Table runner",Vector3.new(1.3,.04,3.2),Vector3.new(x,2.71,z),linen,Enum.Material.Fabric)
  decoration("Candle base",Vector3.new(.45,.12,.45),Vector3.new(x+1,2.735,z-1),brass,Enum.Material.Metal)
  local candle=decoration("Table candle",Vector3.new(.22,.65,.22),Vector3.new(x+1,3.12,z-1),Color3.fromRGB(244,223,177),Enum.Material.SmoothPlastic)
  local wick=decoration("Candle flame",Vector3.new(.15,.25,.15),Vector3.new(x+1,3.57,z-1),Color3.fromRGB(255,187,74),Enum.Material.Neon)
  local candleLight=Instance.new("PointLight")
  candleLight.Color=wick.Color candleLight.Brightness=.35 candleLight.Range=6 candleLight.Parent=wick
 end
end
for _,x in ipairs({-7,7}) do
 decoration("Counter brass trim",Vector3.new(.22,.12,3.45),Vector3.new(x*6.1/7,3.335,-9),brass,Enum.Material.Metal)
end
for _,z in ipairs({-8,-4,0,4,8}) do
 decoration("Roadside stone",Vector3.new(1,.35,1.2),Vector3.new(-5,25+z<=20 and .16 or -.52,25+z),stone,Enum.Material.Cobblestone)
 decoration("Roadside stone",Vector3.new(1,.35,1.2),Vector3.new(5,25+z<=20 and .16 or -.52,25+z),stone,Enum.Material.Cobblestone)
end
-- Second-pass medieval scenery: visual-only pieces do not change gameplay collision.
local sceneryRng=Random.new(172)
local copper=Color3.fromRGB(161,94,48)
local moss=Color3.fromRGB(65,92,46)
local parchment=Color3.fromRGB(229,204,154)
-- Roof-end trim and carved gable ornament.
for _,z in ipairs({-13.7,13.7}) do
 decoration("Gable ridge ornament",Vector3.new(1.1,1.2,.35),Vector3.new(0,18,z),copper,Enum.Material.Metal)
 for _,x in ipairs({-12,-8,-4,4,8,12}) do
  local y=10+8*(1-math.abs(x)/16)
  decoration("Gable carved stud",Vector3.new(.65,.65,.4),Vector3.new(x,y-.8,z),dark)
 end
end
-- Hanging copper-mug emblem, with a frame that does not block the doorway.
local emblem=decoration("Copper mug emblem",Vector3.new(.18,2.2,2.2),Vector3.new(0,6.9,14.05),copper,Enum.Material.Metal)
emblem.Shape=Enum.PartType.Cylinder
emblem.CFrame=CFrame.new(emblem.Position)*CFrame.Angles(0,-math.pi/2,0)
local emblemFace=Instance.new("SurfaceGui")
emblemFace.Face=Enum.NormalId.Right
emblemFace.Parent=emblem
local emblemText=Instance.new("TextLabel")
emblemText.Size=UDim2.fromScale(1,1)
emblemText.BackgroundTransparency=1
emblemText.Text="CM"
emblemText.TextScaled=true
emblemText.Font=Enum.Font.Garamond
emblemText.TextColor3=parchment
emblemText.Parent=emblemFace
-- Exterior lanterns flank the entrance rather than crossing its travel path.
for _,x in ipairs({-5.5,5.5}) do
 local lantern=decoration("Entry lantern glass",Vector3.new(.75,1.15,.75),Vector3.new(x,6.8,14.4),Color3.fromRGB(255,172,74),Enum.Material.Glass)
 lantern.Transparency=.2
 local light=Instance.new("PointLight")
 light.Color=Color3.fromRGB(255,175,99)
 light.Brightness=.85
 light.Range=14
 light.Shadows=true
 light.Parent=lantern
end
-- Tavern supplies and wall-mounted crockery; keep counter and prompts untouched.
for _,x in ipairs({-5,-3,3,5}) do
 decoration("Backbar shelf",Vector3.new(1.5,.16,.85),Vector3.new(x,5,-12.1),dark)
 for _,offset in ipairs({-.4,.4}) do
  local bottle=decoration("Backbar bottle",Vector3.new(.3,.9,.3),Vector3.new(x+offset,5.52,-12.1),Color3.fromRGB(76,107,73),Enum.Material.Glass)
  bottle.Transparency=.25
  decoration("Bottle stopper",Vector3.new(.18,.2,.18),Vector3.new(x+offset,6.05,-12.1),copper,Enum.Material.Wood)
 end
end
-- Small planting clusters stay outside the building and customer routes.
for _,x in ipairs({-24,-20,20,24}) do
 for _,z in ipairs({-11,-3,5,13}) do
  local bush=decoration("Hedge shrub",Vector3.new(2.5,1.8,2.5),Vector3.new(x,0.4,z),moss:Lerp(grass,sceneryRng:NextNumber(.1,.55)),Enum.Material.Grass)
  bush.Shape=Enum.PartType.Ball
  for _,dx in ipairs({-.8,.8}) do
   local flower=decoration("Wildflower bloom",Vector3.new(.35,.35,.35),Vector3.new(x+dx,1.15,z+.4),Color3.fromRGB(227,178,95),Enum.Material.SmoothPlastic)
   flower.Shape=Enum.PartType.Ball
  end
 end
end
-- Directional waystones mark the road edges without narrowing the road.
for _,x in ipairs({-6.3,6.3}) do
 for _,z in ipairs({21,32,43}) do
  decoration("Road marker",Vector3.new(.8,1.1,.8),Vector3.new(x,-.05,z),stone,Enum.Material.Cobblestone)
 end
end
-- Second-pass decorative detailing; separate RNG preserves gameplay randomness.
local decorRng=Random.new(271)
local burgundy=Color3.fromRGB(112,43,37)
for _,z in ipairs({-13.65,13.65}) do
 for _,side in ipairs({-1,1}) do
  local a=Vector3.new(side*16,10,z)
  local b=Vector3.new(0,18,z)
  local trim=decoration("Gable rake trim",Vector3.new(.42,(b-a).Magnitude,.42),(a+b)/2,dark)
  trim.CFrame=CFrame.lookAt(origin+(a+b)/2,origin+b)*CFrame.Angles(math.pi/2,0,0)
 end
 decoration("Gable king post",Vector3.new(.55,7.5,.45),Vector3.new(0,13.75,z),dark)
end
for _,x in ipairs({-5,5}) do
 decoration("Entrance pilaster",Vector3.new(.55,7,.55),Vector3.new(x,3.5,13.7),dark)
 decoration("Entrance lantern bracket",Vector3.new(.25,.25,1.1),Vector3.new(x*1.1,7.5,14.2),iron,Enum.Material.Metal)
 decoration("Entrance lantern cap",Vector3.new(.85,.2,.85),Vector3.new(x*1.1,7.5,14.4),iron,Enum.Material.Metal)
end
for _,x in ipairs({-11,11}) do
 decoration("Heraldic banner",Vector3.new(2.2,3.6,.08),Vector3.new(x,6.5,13.8),burgundy,Enum.Material.Fabric)
 decoration("Banner gold stripe",Vector3.new(.2,3.4,.09),Vector3.new(x,6.5,13.86),brass,Enum.Material.Fabric)
 decoration("Banner rod",Vector3.new(2.7,.16,.16),Vector3.new(x,8.35,13.8),dark)
end
for _,x in ipairs({-9,9}) do
 for _,z in ipairs({-2,6}) do
  for _,dx in ipairs({-1.15,1.15}) do
   local plate=decoration("Earthenware plate",Vector3.new(.12,.85,.85),Vector3.new(x+dx,2.74,z+.85),Color3.fromRGB(170,132,92),Enum.Material.SmoothPlastic)
   plate.Shape=Enum.PartType.Cylinder plate.CFrame=CFrame.new(plate.Position)*CFrame.Angles(0,0,math.pi/2)
  end
  decoration("Bench edge trim",Vector3.new(3.8,.15,.1),Vector3.new(x,1.52,z+3.78),dark)
 end
end
for _,x in ipairs({-25,25}) do
 for _,z in ipairs({-15,-5,5,15,25,35}) do
  local shrub=decoration("Meadow shrub",Vector3.new(2.4,1.5,2.2),Vector3.new(x,-.1,z),grass:Lerp(Color3.fromRGB(38,74,36),decorRng:NextNumber()),Enum.Material.Grass)
  shrub.Shape=Enum.PartType.Ball
  for i=1,3 do
   local flower=decoration("Wildflower",Vector3.new(.24,.24,.24),Vector3.new(x+decorRng:NextNumber(-.8,.8),.55,z+decorRng:NextNumber(-.7,.7)),Color3.fromRGB(236,195,95),Enum.Material.SmoothPlastic)
   flower.Shape=Enum.PartType.Ball
  end
 end
end
-- Round 3: visual-only hearth, roof, crockery and foliage.
local mortar=Color3.fromRGB(139,128,112)
for _,x in ipairs({-14.7,-11.3}) do
 for i=0,4 do
  decoration("Hearth jamb stone",Vector3.new(.85,.65,.85),Vector3.new(x,1.65+i*.67,-7.8),stone:Lerp(mortar,i%2*.35),Enum.Material.Cobblestone)
 end
end
decoration("Hearth mantel",Vector3.new(5.1,.45,1.5),Vector3.new(-13,5,-7.8),dark)
for _,x in ipairs({-14,-12}) do
 local log=decoration("Hearth firewood",Vector3.new(1.3,.4,.4),Vector3.new(x,1.5,-7.1),wood,Enum.Material.Wood)
 log.Shape=Enum.PartType.Cylinder
end
for _,side in ipairs({-1,1}) do
 decoration("Roof fascia",Vector3.new(.45,.65,29.4),Vector3.new(side*17,10,0),dark)
 for _,z in ipairs({-12,-8,-4,0,4,8,12}) do
  decoration("Exposed rafter tail",Vector3.new(1.2,.35,.45),Vector3.new(side*16.8,9.7,z),wood)
 end
end
for _,x in ipairs({-5,-3,3,5}) do
 decoration("Upper crockery shelf",Vector3.new(1.6,.18,.85),Vector3.new(x,7,-12.1),dark)
 for _,dx in ipairs({-.4,.4}) do
  local pot=decoration("Glazed crock",Vector3.new(.55,.48,.48),Vector3.new(x+dx,7.365,-12.1),Color3.fromRGB(145,91,61),Enum.Material.SmoothPlastic)
  pot.Shape=Enum.PartType.Cylinder pot.CFrame=CFrame.new(pot.Position)*CFrame.Angles(0,0,math.pi/2)
 end
end
for _,x in ipairs({-30,30}) do
 for _,z in ipairs({-32,-18,2,22,36}) do
  for _,dx in ipairs({-2.8,2.8}) do
   local leaf=decoration("Oak layered foliage",Vector3.new(5,5,6),Vector3.new(x+dx,9,z+1),grass:Lerp(moss,.55),Enum.Material.Grass)
   leaf.Shape=Enum.PartType.Ball
  end
 end
end
-- Window crossbars and counter panels use the existing non-interactive helper.
for _,x in ipairs({-16,16}) do
 for _,z in ipairs({-9,-3,3,9}) do
  decoration("Window crossbar",Vector3.new(1.15,.16,3.6),Vector3.new(x,5.5,z),dark)
 end
end
for _,x in ipairs({-4,0,4}) do
 decoration("Counter inset panel",Vector3.new(3.4,1.8,.08),Vector3.new(x,1.5,-7.45),dark)
 decoration("Counter inset brass rail",Vector3.new(3.1,.12,.1),Vector3.new(x,2.2,-7.35),brass,Enum.Material.Metal)
end
-- Round 5: a restrained copper-and-burgundy architectural identity.
for _,x in ipairs({-3.8,3.8}) do
 decoration("Sign side border",Vector3.new(.18,2.25,.12),Vector3.new(x*.9,8.5,14.06),brass,Enum.Material.Metal)
end
for _,y in ipairs({7.48,9.52}) do
 decoration("Sign horizontal border",Vector3.new(7,.16,.12),Vector3.new(0,y,14.06),brass,Enum.Material.Metal)
end
for _,side in ipairs({-1,1}) do
 local a=Vector3.new(side*5,5.5,13.8)
 local b=Vector3.new(side*3.6,7,13.8)
 local brace=decoration("Carved doorway corbel",Vector3.new(.42,(b-a).Magnitude,.42),(a+b)/2,dark)
 brace.CFrame=CFrame.lookAt(origin+(a+b)/2,origin+b)*CFrame.Angles(math.pi/2,0,0)
end
-- Handcrafted mug handles and copper-colored rims; no changes to table anchors.
for _,x in ipairs({-9,9}) do
 for _,z in ipairs({-2,6}) do
  local rim=decoration("Mug copper rim",Vector3.new(.08,.69,.69),Vector3.new(x,3.35,z),copper,Enum.Material.Metal)
  rim.Shape=Enum.PartType.Cylinder rim.CFrame=CFrame.new(rim.Position)*CFrame.Angles(0,0,math.pi/2)
  for _,y in ipairs({2.85,3.15}) do
   decoration("Mug handle arm",Vector3.new(.23,.09,.12),Vector3.new(x+.39,y,z),iron,Enum.Material.Metal)
  end
  decoration("Mug handle grip",Vector3.new(.09,.3,.12),Vector3.new(x+.5,3,z),iron,Enum.Material.Metal)
 end
end
-- Irregular stone clusters beyond the fence and clear of the patio footprint.
local landscapeRng=Random.new(505)
for _,x in ipairs({-34,34}) do
 for _,z in ipairs({-24,12,39}) do
  for i=1,3 do
   local rock=decoration("Weathered meadow rock",Vector3.new(landscapeRng:NextNumber(1,2.3),landscapeRng:NextNumber(.7,1.4),1.5),Vector3.new(x+landscapeRng:NextNumber(-1.6,1.6),-.95,z+landscapeRng:NextNumber(-1.6,1.6)),stone:Lerp(moss,.25),Enum.Material.Slate)
   rock.Shape=Enum.PartType.Ball
  end
 end
end
-- Existing Economy purchase creates Fine bench back parts. Observe that established
-- event locally rather than introducing a new shared API or changing purchase logic.
local furnished=false
local function furnishVisuals(child)
 if furnished or not child:IsA("BasePart") or child.Name~="Fine bench back" then return end
 furnished=true
 for _,x in ipairs({-9,9}) do
  for _,z in ipairs({-2,6}) do
   decoration("Fine seat cushion",Vector3.new(3.8,.14,1.35),Vector3.new(x,1.745,z+3),burgundy,Enum.Material.Fabric)
   decoration("Fine table cloth",Vector3.new(3.8,.035,3.8),Vector3.new(x,2.6975,z),burgundy,Enum.Material.Fabric)
   for _,dx in ipairs({-1.85,1.85}) do
    decoration("Fine table gold border",Vector3.new(.08,.025,3.7),Vector3.new(x+dx,2.7275,z),brass,Enum.Material.Fabric)
   end
  end
 end
 for _,x in ipairs({-9,9}) do
  decoration("Fine bench back upholstery",Vector3.new(3.7,1.1,.09),Vector3.new(x,2.3,9.805),burgundy,Enum.Material.Fabric)
  decoration("Fine bench crest",Vector3.new(3.8,.14,.36),Vector3.new(x,3.1,10),brass,Enum.Material.Metal)
 end
end
root.ChildAdded:Connect(furnishVisuals)
-- A single restrained swinging sign, animated by the engine.
local swing=decoration("Hanging welcome medallion",Vector3.new(.8,.8,.14),Vector3.new(5.5,5.8,14.4),copper,Enum.Material.Metal)
local swingStart=swing.CFrame
swing.CFrame=swingStart*CFrame.Angles(0,0,-.07)
local signMotion=TweenService:Create(swing,TweenInfo.new(2.8,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),{CFrame=swingStart*CFrame.Angles(0,0,.07)})
signMotion:Play()
root.Destroying:Connect(function() signMotion:Cancel() end)
-- Kitchen props match Economy station coordinates; decorative only.
local function kitchenDisc(name,x,y,z,h,d,color,material)
 local p=decoration(name,Vector3.new(h,d,d),Vector3.new(x,y,z),color,material)
 p.Shape=Enum.PartType.Cylinder
 p.CFrame=CFrame.new(p.Position)*CFrame.Angles(0,0,math.pi/2)
 return p
end
-- Ale counter: keep the cashbox at x=4 clear.
for _,x in ipairs({-4,-2}) do
 kitchenDisc("Ale tankard",x,3.62,-9,.68,.58,iron,Enum.Material.Metal)
 kitchenDisc("Ale tankard rim",x,3.97,-9,.06,.63,brass,Enum.Material.Metal)
end
-- Bread board top is y=2.5.
decoration("Bread cutting slab",Vector3.new(2.4,.12,1.5),Vector3.new(-6,2.56,-5),linen,Enum.Material.Wood)
for _,x in ipairs({-6.65,-5.55}) do
 local loaf=decoration("Display bread loaf",Vector3.new(.85,.48,.65),Vector3.new(x,2.86,-5),Color3.fromRGB(184,121,54),Enum.Material.SmoothPlastic)
 loaf.Shape=Enum.PartType.Ball
end
-- Stew stove top is y=2.5.
kitchenDisc("Stew pot",6,2.92,-5,.84,1.45,iron,Enum.Material.Metal)
kitchenDisc("Stew pot lid",6,3.37,-5,.09,1.55,copper,Enum.Material.Metal)
decoration("Stew lid grip",Vector3.new(.35,.18,.18),Vector3.new(6,3.5,-5),dark)
for _,x in ipairs({5.15,6.85}) do
 decoration("Stew pot handle",Vector3.new(.35,.14,.3),Vector3.new(x,3.12,-5),iron,Enum.Material.Metal)
end
-- Roast grill top is y=2; no new fire or collision.
for i=-2,2 do
 decoration("Roast grate rail",Vector3.new(2.5,.08,.12),Vector3.new(10,2.04,-2+i*.32),dark,Enum.Material.Metal)
end
local roastDisplay=decoration("Display roast",Vector3.new(1.3,.65,.8),Vector3.new(10,2.405,-2),Color3.fromRGB(133,72,38),Enum.Material.SmoothPlastic)
roastDisplay.Shape=Enum.PartType.Ball
-- Supply crate top is y=2. These props do not represent live stock.
for _,x in ipairs({11.55,12.45}) do
 local sack=decoration("Ingredient sack",Vector3.new(.7,.85,.75),Vector3.new(x,2.425,-4),parchment,Enum.Material.Fabric)
 sack.Shape=Enum.PartType.Ball
end
-- Static wayfinding, using verified service anchors; no prompt or collision changes.
local function waySign(name,words,pos,width,height,yaw)
 local board=decoration("Wayfinding "..name,Vector3.new(width,height,.16),pos,dark)
 board.CastShadow=false
 board.CFrame=CFrame.new(board.Position)*CFrame.Angles(0,yaw or 0,0)
 for _,side in ipairs({Enum.NormalId.Front,Enum.NormalId.Back}) do
  local face=Instance.new("SurfaceGui")
  face.Face=side face.SizingMode=Enum.SurfaceGuiSizingMode.PixelsPerStud
  face.PixelsPerStud=48 face.LightInfluence=.2 face.MaxDistance=45 face.Parent=board
  local label=Instance.new("TextLabel")
  label.Size=UDim2.new(1,-12,1,-8) label.Position=UDim2.fromOffset(6,4)
  label.BackgroundTransparency=1 label.Text=words label.TextScaled=true
  label.Font=Enum.Font.Garamond label.TextColor3=parchment label.Parent=face
 end
end
-- Counter labels sit above the work surface, away from the cashbox and tankards.
waySign("Ale","ALE",Vector3.new(-2,4.65,-10.8),2.4,.65)
waySign("Cashbox","CASHBOX",Vector3.new(4,4.9,-10.8),2.6,.65)
-- Low plaques face the dining approach; cookware and prompts remain unobstructed.
waySign("Bread","BREAD",Vector3.new(-6,1.75,-3.9),2.5,.55)
waySign("Stew","STEW",Vector3.new(6,1.75,-3.9),2.5,.55)
waySign("Roast","ROAST",Vector3.new(10,1.4,-.9),2.5,.55)
waySign("Supplies","SUPPLIES",Vector3.new(12,1.35,-2.9),1.9,.55)
waySign("Orders","ORDERS",Vector3.new(-3,1.55,-4.4),1.9,.55)
waySign("Return tray","RETURN FOOD",Vector3.new(-4,.7,-3.9),1.9,.45)
waySign("Furniture","FURNITURE",Vector3.new(-12,1.5,11.1),1.9,.55)
waySign("Expansion","PATIO UPGRADE",Vector3.new(5,1.5,17.1),1.9,.55)
waySign("Level","TAVERN LEVEL",Vector3.new(10,2.1,-7.4),2.8,.65)
waySign("Exit","RETURN",Vector3.new(0,.85,18.6),2.8,.45)
-- Courtyard access is outside the front wall, not through a solid side wall.
decoration("Courtyard signpost",Vector3.new(.22,4,.22),Vector3.new(-18,2,15),dark)
waySign("Courtyard","STAFF COURTYARD",Vector3.new(-18,4.1,15),4.5,.9)
for i,role in ipairs({"Cook","Server","Bard","Quartermaster","Manager"}) do
 waySign(role, string.upper(role),Vector3.new(-18,1.45,-10+i*4+.85),1.45,.5)
end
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
 -- Visual additions appear only after the existing patio upgrade.
 for _,x in ipairs({-14,14}) do
  for _,z in ipairs({23,33}) do
   decoration("Patio post collar",Vector3.new(.95,.25,.95),Vector3.new(x,6.5,z),brass,Enum.Material.Metal)
  end
 end
 for _,z in ipairs({22,34}) do
  for x=-14,14,2 do
   decoration("Canopy valance",Vector3.new(1.85,.65,.12),Vector3.new(x,6.65,z),x%4==0 and burgundy or linen,Enum.Material.Fabric)
  end
 end
 for _,x in ipairs({-9,9}) do
  decoration("Patio table linen",Vector3.new(1.2,.04,3.5),Vector3.new(x,2.53,27),linen,Enum.Material.Fabric)
  local lantern=decoration("Patio candle",Vector3.new(.3,.45,.3),Vector3.new(x,2.725,26),Color3.fromRGB(255,185,80),Enum.Material.Neon)
  local light=Instance.new("PointLight") light.Color=lantern.Color light.Range=7 light.Brightness=.35 light.Parent=lantern
 end
 -- Expansion-only hospitality details, outside the central walkway.
 for _,x in ipairs({-13,13}) do
  for _,z in ipairs({22,34}) do
   decoration("Patio planter",Vector3.new(1.4,.9,1.4),Vector3.new(x,.45,z),copper,Enum.Material.SmoothPlastic)
   local leaves=decoration("Patio planter foliage",Vector3.new(1.5,1.2,1.5),Vector3.new(x,1.25,z),moss,Enum.Material.Grass)
   leaves.Shape=Enum.PartType.Ball
  end
 end
 for _,x in ipairs({-9,9}) do
  decoration("Patio bench cushion",Vector3.new(3.8,.12,1.35),Vector3.new(x,1.56,30),burgundy,Enum.Material.Fabric)
 end
 local plaque=decoration("Patio welcome plaque",Vector3.new(5,.9,.16),Vector3.new(0,6.1,21.9),dark)
 local face=Instance.new("SurfaceGui") face.Face=Enum.NormalId.Front face.Parent=plaque
 local label=Instance.new("TextLabel") label.Size=UDim2.fromScale(1,1) label.BackgroundTransparency=1
 label.Text="THE COPPER MUG TERRACE" label.TextScaled=true label.Font=Enum.Font.Garamond label.TextColor3=parchment label.Parent=face
end
return {part=part,root=root,origin=origin,seats=seats,rng=rng,wood=wood,stone=stone,dark=dark,iron=iron,counter=counter,addPatio=addPatio}
end
return M
