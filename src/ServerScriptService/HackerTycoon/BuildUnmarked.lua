-- BuildUnmarked - the hidden "UNMARKED" building interior (Session 5A InteriorWorld).
--
-- SERVER ONLY. Self-contained ModuleScript; reads ALL coordinates/colors/sizes from
-- the shared InteriorConfig (single source of truth) and touches no other system.
-- Mirrors PlotBuilder/MapBuilder runtime-neon style (no --!strict; instance-heavy).
--
-- The UNMARKED building has NO exterior sign and its door faces AWAY from the plaza
-- (config `hidden`), so it is easy to miss. Inside: a dim, eerie, near-empty room.
-- The ONLY furniture is one EMPTY desk at UNMARKED_DESK_LOCAL. The space above the
-- desk is left clear - OrbService drops the 1,000,000-Bit orb there later. This module
-- also drops an invisible NPC placeholder marker for the GLITCHREALITY63 avatar.
--
-- Interface: M.Build(parent) -> Model (named "UNMARKED_Building"). Prints nothing.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local InteriorConfig = require(ReplicatedStorage:WaitForChild("HackerTycoon"):WaitForChild("InteriorConfig"))

local M = {}

local function newPart(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	local any = p :: any
	for k, v in pairs(props) do
		any[k] = v
	end
	return p
end

function M.Build(parent)
	local entry = InteriorConfig.GetBuilding("UNMARKED")
	local base = InteriorConfig.BuildingBaseCFrame("UNMARKED")
	if not entry or not base then
		return nil
	end
	local size = entry.size
	local accent = entry.color

	-- base sits at floor level (world y=1); local y=0 is the floor top.
	local function L(x, y, z)
		return base * CFrame.new(x, y, z)
	end

	local model = Instance.new("Model")
	model.Name = "UNMARKED_Building"

	local halfX = size.X / 2
	local halfZ = size.Z / 2
	local wallH = size.Y
	local wallT = 2

	----------------------------------------------------------------------
	-- SHELL: floor, four walls (front wall is a doorway), roof.
	----------------------------------------------------------------------
	-- Floor slab: top at world y=1 => its centre is 0.5 below the floor line.
	local floor = newPart({
		Name = "Floor",
		Size = Vector3.new(size.X, 1, size.Z),
		CFrame = L(0, -0.5, 0),
		Material = Enum.Material.Slate,
		Color = InteriorConfig.DARK,
	})
	floor.Parent = model
	model.PrimaryPart = floor

	-- Roof slab: bottom sits at the top of the walls.
	local roof = newPart({
		Name = "Roof",
		Size = Vector3.new(size.X, 1, size.Z),
		CFrame = L(0, wallH + 0.5, 0),
		Material = Enum.Material.Slate,
		Color = InteriorConfig.DARK,
	})
	roof.Parent = model

	-- Back wall (local +Z, deep into the building).
	local backWall = newPart({
		Name = "BackWall",
		Size = Vector3.new(size.X, wallH, wallT),
		CFrame = L(0, wallH / 2, halfZ - wallT / 2),
		Material = Enum.Material.Concrete,
		Color = InteriorConfig.DARK,
	})
	backWall.Parent = model

	-- Side walls (local +/-X).
	local rightWall = newPart({
		Name = "RightWall",
		Size = Vector3.new(wallT, wallH, size.Z),
		CFrame = L(halfX - wallT / 2, wallH / 2, 0),
		Material = Enum.Material.Concrete,
		Color = InteriorConfig.DARK,
	})
	rightWall.Parent = model

	local leftWall = newPart({
		Name = "LeftWall",
		Size = Vector3.new(wallT, wallH, size.Z),
		CFrame = L(-(halfX - wallT / 2), wallH / 2, 0),
		Material = Enum.Material.Concrete,
		Color = InteriorConfig.DARK,
	})
	leftWall.Parent = model

	----------------------------------------------------------------------
	-- FRONT WALL (local -Z, the door wall): build as two pillars + a lintel so
	-- there is a ~12 wide x 14 tall opening to walk through. The door faces away
	-- from the plaza (config), so this is the obscure back-side entrance.
	----------------------------------------------------------------------
	local doorW = 12
	local doorH = 14
	local frontZ = -(halfZ - wallT / 2)
	local sidePillarW = (size.X - doorW) / 2

	local frontLeft = newPart({
		Name = "FrontPillarLeft",
		Size = Vector3.new(sidePillarW, wallH, wallT),
		CFrame = L(-(doorW / 2 + sidePillarW / 2), wallH / 2, frontZ),
		Material = Enum.Material.Concrete,
		Color = InteriorConfig.DARK,
	})
	frontLeft.Parent = model

	local frontRight = newPart({
		Name = "FrontPillarRight",
		Size = Vector3.new(sidePillarW, wallH, wallT),
		CFrame = L(doorW / 2 + sidePillarW / 2, wallH / 2, frontZ),
		Material = Enum.Material.Concrete,
		Color = InteriorConfig.DARK,
	})
	frontRight.Parent = model

	-- Lintel above the doorway opening.
	local lintelH = wallH - doorH
	if lintelH > 0 then
		local lintel = newPart({
			Name = "DoorLintel",
			Size = Vector3.new(doorW, lintelH, wallT),
			CFrame = L(0, doorH + lintelH / 2, frontZ),
			Material = Enum.Material.Concrete,
			Color = InteriorConfig.DARK,
		})
		lintel.Parent = model
	end

	----------------------------------------------------------------------
	-- Neon edge trim (sparse - this room is deliberately dim and grim).
	-- A faint frame around the doorway plus a dim back-wall seam.
	----------------------------------------------------------------------
	local trim = entry.color
	local doorFrameTop = newPart({
		Name = "DoorTrim",
		Size = Vector3.new(doorW + 1, 0.4, 0.4),
		CFrame = L(0, doorH, frontZ - wallT / 2 - 0.2),
		Material = Enum.Material.Neon,
		Color = trim,
	})
	doorFrameTop.Parent = model

	local backSeam = newPart({
		Name = "BackSeam",
		Size = Vector3.new(size.X - 4, 0.3, 0.3),
		CFrame = L(0, 1.2, halfZ - wallT - 0.2),
		Material = Enum.Material.Neon,
		Color = trim,
	})
	backSeam.Parent = model

	----------------------------------------------------------------------
	-- Lighting: keep it eerie and low. A couple of dim, low-range PointLights.
	----------------------------------------------------------------------
	local glowA = newPart({
		Name = "GlowAnchorFront",
		Size = Vector3.new(0.5, 0.5, 0.5),
		CFrame = L(0, doorH - 1, frontZ + 2),
		Transparency = 1,
		CanCollide = false,
	})
	glowA.Parent = model
	local lightA = Instance.new("PointLight")
	lightA.Color = trim
	lightA.Brightness = 0.6
	lightA.Range = 16
	lightA.Shadows = false
	lightA.Parent = glowA

	local glowB = newPart({
		Name = "GlowAnchorBack",
		Size = Vector3.new(0.5, 0.5, 0.5),
		CFrame = L(0, wallH - 3, halfZ - 6),
		Transparency = 1,
		CanCollide = false,
	})
	glowB.Parent = model
	local lightB = Instance.new("PointLight")
	lightB.Color = trim
	lightB.Brightness = 0.5
	lightB.Range = 18
	lightB.Shadows = false
	lightB.Parent = glowB

	----------------------------------------------------------------------
	-- NO exterior sign: entry.sign is the empty string for UNMARKED. We add only a
	-- tiny dim doorway light on the outside so the door is barely findable.
	----------------------------------------------------------------------
	local extLightAnchor = newPart({
		Name = "ExtDoorLightAnchor",
		Size = Vector3.new(0.5, 0.5, 0.5),
		CFrame = L(0, doorH - 2, frontZ - wallT - 1),
		Transparency = 1,
		CanCollide = false,
	})
	extLightAnchor.Parent = model
	local extLight = Instance.new("PointLight")
	extLight.Color = trim
	extLight.Brightness = 0.3
	extLight.Range = 8
	extLight.Shadows = false
	extLight.Parent = extLightAnchor

	----------------------------------------------------------------------
	-- The ONLY furniture: one empty dark desk at UNMARKED_DESK_LOCAL (top ~3 high).
	-- Do NOT build the orb - OrbService adds it above the desk (UNMARKED_ORB_LOCAL).
	-- Leave the space above the desk clear.
	----------------------------------------------------------------------
	local deskLocal = InteriorConfig.UNMARKED_DESK_LOCAL
	local deskTopH = 3
	local deskThick = 0.5

	local deskTop = newPart({
		Name = "DeskTop",
		Size = Vector3.new(7, deskThick, 4),
		CFrame = L(deskLocal.X, deskLocal.Y + deskTopH - deskThick / 2, deskLocal.Z),
		Material = Enum.Material.Metal,
		Color = InteriorConfig.DARK,
		CanCollide = true,
	})
	deskTop.Parent = model

	-- Four simple legs.
	local legSize = Vector3.new(0.5, deskTopH - deskThick, 0.5)
	local legY = deskLocal.Y + (deskTopH - deskThick) / 2
	local legOffsets = {
		Vector3.new(3, 0, 1.5),
		Vector3.new(-3, 0, 1.5),
		Vector3.new(3, 0, -1.5),
		Vector3.new(-3, 0, -1.5),
	}
	for i, off in ipairs(legOffsets) do
		local leg = newPart({
			Name = "DeskLeg" .. i,
			Size = legSize,
			CFrame = L(deskLocal.X + off.X, legY, deskLocal.Z + off.Z),
			Material = Enum.Material.Metal,
			Color = InteriorConfig.DARK,
			CanCollide = true,
		})
		leg.Parent = model
	end

	----------------------------------------------------------------------
	-- REQUIRED placeholder: invisible marker for the GLITCHREALITY63 NPC, beside
	-- the desk at about local (3, 0, 10). The user drops their avatar at this spot.
	----------------------------------------------------------------------
	-- GLITCHREALITY63 NPC GOES HERE
	local npcPlaceholder = newPart({
		Name = "NPC_Placeholder_GLITCHREALITY63",
		Size = Vector3.new(1, 1, 1),
		CFrame = L(3, 0, 10),
		Transparency = 1,
		CanCollide = false,
	})
	npcPlaceholder.Parent = model

	model.Parent = parent
	return model
end

return M
