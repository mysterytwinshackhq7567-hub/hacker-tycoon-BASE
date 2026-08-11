-- BuildingService - coordinator for Session 5A "InteriorWorld".
--
-- SERVER ONLY. Idempotent. Mirrors MapBuilder's runtime-neon style.
-- On Start():
--   * find-or-create workspace.Buildings (Folder).
--   * require the 8 sibling building modules and call each one's Build(folder)
--     inside its own pcall so one failing builder cannot stop the others.
--   * print a one-line summary of how many of the 8 buildings came online.
-- Does NOT touch any existing gameplay system or instances; the only cross-module
-- dependency is read-only use of InteriorConfig (via the building modules).

local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local modules = ServerScriptService:WaitForChild("HackerTycoon")
local InteriorConfig = require(ReplicatedStorage:WaitForChild("HackerTycoon"):WaitForChild("InteriorConfig"))

local BuildingService = {}

-- District neon-trim palette (wall-visibility pass). Each building's edges get thin
-- neon Parts so the dark rooms read as enclosed; one color per district.
local TRIM_COLORS = {
	EXCHANGE = Color3.fromRGB(255, 215, 0),    -- gold
	BREACH = Color3.fromRGB(255, 40, 45),      -- red
	ROOT = Color3.fromRGB(0, 255, 120),        -- green
	ARENA = Color3.fromRGB(255, 255, 255),     -- white
	COLLECTIVE = Color3.fromRGB(255, 0, 200),  -- magenta
	TRADING = Color3.fromRGB(0, 200, 255),     -- cyan
	VOID = Color3.fromRGB(150, 60, 255),       -- purple
	UNMARKED = Color3.fromRGB(120, 120, 135),  -- dim white (kept subtle: hidden building)
}

local started = false

-- The 8 building builders, in plaza-arc order then the two unsigned outliers.
local BUILDERS = {
	"BuildExchange",
	"BuildRoot",
	"BuildBreach",
	"BuildCollective",
	"BuildArena",
	"BuildTrading",
	"BuildVoid",
	"BuildUnmarked",
}

local function getBuildings()
	local f = workspace:FindFirstChild("Buildings")
	if not f then
		f = Instance.new("Folder")
		f.Name = "Buildings"
		f.Parent = workspace
	end
	return f
end

-- Outline a built building's shell with thin neon Parts in its district color:
-- floor border, roof line, wall corners, and a doorframe. Read from InteriorConfig
-- (same source the builders use) so the trim lines up exactly with each shell. The
-- parts are parented INTO the building model, so they group + clean up with it.
local function addEdgeTrim(model, key)
	local entry = InteriorConfig.GetBuilding(key)
	if not entry then
		return
	end
	local base = InteriorConfig.BuildingBaseCFrame(key)
	if not base then
		return
	end
	local size = entry.size
	local color = TRIM_COLORS[key] or Color3.fromRGB(200, 200, 210)
	local dim = (key == "UNMARKED")
	local wallH = size.Y
	-- Sit the trim just OUTSIDE the walls so the glowing wireframe reads from across
	-- the map (exterior orientation); keep the Parts thin (0.15) per spec.
	local ext = 1.2
	local hx, hz = size.X / 2 + ext, size.Z / 2 + ext
	local fullX, fullZ = size.X + ext * 2, size.Z + ext * 2

	local function L(x, y, z)
		return base * CFrame.new(x, y, z)
	end
	local function trim(name, sx, sy, sz, x, y, z, lit)
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanCollide = false
		p.CastShadow = false
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Material = Enum.Material.Neon
		p.Color = color
		p.Transparency = dim and 0.35 or 0
		p.Size = Vector3.new(sx, sy, sz)
		p.CFrame = L(x, y, z)
		p.Parent = model
		if lit then
			local pl = Instance.new("PointLight")
			pl.Color = color
			pl.Brightness = dim and 0.5 or 2.5
			pl.Range = dim and 8 or 18
			pl.Shadows = false
			pl.Parent = p
		end
		return p
	end

	local t = 0.15
	-- Floor border (4 thin strips around the base exterior).
	trim("EdgeFloorFront", fullX, t, t, 0, 0.3, -hz)
	trim("EdgeFloorBack", fullX, t, t, 0, 0.3, hz)
	trim("EdgeFloorLeft", t, t, fullZ, -hx, 0.3, 0)
	trim("EdgeFloorRight", t, t, fullZ, hx, 0.3, 0)
	-- Roof line (4 thin strips around the top exterior).
	local ry = wallH
	trim("EdgeRoofFront", fullX, t, t, 0, ry, -hz)
	trim("EdgeRoofBack", fullX, t, t, 0, ry, hz)
	trim("EdgeRoofLeft", t, t, fullZ, -hx, ry, 0)
	trim("EdgeRoofRight", t, t, fullZ, hx, ry, 0)
	-- Wall corners (full-height vertical posts, lit) = long-range orientation beacons.
	for _, cx in ipairs({ -hx, hx }) do
		for _, cz in ipairs({ -hz, hz }) do
			trim("EdgeCorner", t, wallH, t, cx, wallH / 2, cz, true)
		end
	end
	-- Doorframe on the Core-facing exterior (12 wide x 14 tall opening).
	local doorW, doorH = 12, 14
	local dz = -hz
	trim("EdgeDoorJambL", t, doorH, t, -doorW / 2, doorH / 2, dz, true)
	trim("EdgeDoorJambR", t, doorH, t, doorW / 2, doorH / 2, dz, true)
	trim("EdgeDoorHeader", doorW + 1, t, t, 0, doorH, dz, true)
end

function BuildingService.Start()
	if started then
		return
	end
	started = true

	local buildingsFolder = getBuildings()

	local n = 0
	for _, name in ipairs(BUILDERS) do
		local mod = modules:WaitForChild(name)
		local okReq, builder = pcall(require, mod)
		if okReq and type(builder) == "table" and type(builder.Build) == "function" then
			local okBuild, result = pcall(builder.Build, buildingsFolder)
			if okBuild and result ~= nil then
				n += 1
				if typeof(result) == "Instance" then
					local key = (result.Name:gsub("_Building", ""))
					local okTrim, trimErr = pcall(addEdgeTrim, result, key)
					if not okTrim then
						warn("[Interior] edge trim failed for " .. name .. ": " .. tostring(trimErr))
					end
				end
			else
				warn("[Interior] " .. name .. " Build failed: " .. tostring(result))
			end
		else
			warn("[Interior] could not require " .. name .. ": " .. tostring(builder))
		end
	end

	print("[Interior] BuildingService online (" .. n .. "/8 buildings)")
end

return BuildingService
