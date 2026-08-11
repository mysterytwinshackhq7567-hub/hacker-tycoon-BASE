--!strict
-- Format - compact number formatting for big idle-game values (K/M/B/T/...).

local Format = {}

local SUFFIXES = { "", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc" }

function Format.Short(n: number): string
	n = math.floor(n)
	if n < 1000 then
		return tostring(n)
	end
	local idx = 1
	local v = n :: number
	while v >= 1000 and idx < #SUFFIXES do
		v = v / 1000
		idx += 1
	end
	local s = string.format("%.2f", v)
	s = (s:gsub("%.?0+$", "")) -- trim trailing zeros / dot: 1.50 -> 1.5, 1.00 -> 1
	return s .. SUFFIXES[idx]
end

return Format
