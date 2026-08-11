--!strict
-- WorldLayout - single source of truth for world coordinates (SHARED).
-- Both MapBuilder (static world) and PlotBuilder (per-player plots) consult this
-- so the hub, the Core, and the plot ring never disagree. Pure math, no instances.

local WorldLayout = {}

WorldLayout.PLOT_COUNT = 24        -- plots evenly spaced around the ring
WorldLayout.RING_RADIUS = 160      -- plot-center distance from the Core (origin)
WorldLayout.HUB_RADIUS = 80        -- central plaza radius
WorldLayout.TERMINAL_RADIUS = 100  -- district-kiosk ring (used in M2/M3)
WorldLayout.CORE_ORIGIN = Vector3.new(0, 0, 0)
WorldLayout.HUB_SPAWN_POS = Vector3.new(0, 0, 30) -- ground-level hub spawn / return target

-- Radian angle of a slot around the ring (also used to place matching hub pads).
function WorldLayout.GetSlotAngle(slot: number): number
	return (slot / WorldLayout.PLOT_COUNT) * math.pi * 2
end

-- Ground-level CFrame for plot `slot`: on the ring, rotated to face the Core.
-- (PlotBuilder pivots the locally-built plot onto this, lifting it by the floor
-- half-thickness.)
function WorldLayout.GetPlotCFrame(slot: number): CFrame
	local angle = WorldLayout.GetSlotAngle(slot)
	local pos = Vector3.new(
		math.sin(angle) * WorldLayout.RING_RADIUS,
		0,
		math.cos(angle) * WorldLayout.RING_RADIUS
	)
	return CFrame.lookAt(pos, WorldLayout.CORE_ORIGIN)
end

return WorldLayout
