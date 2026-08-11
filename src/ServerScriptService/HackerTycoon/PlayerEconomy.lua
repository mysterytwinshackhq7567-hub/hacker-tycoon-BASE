--!strict
-- PlayerEconomy - single source of truth for every player's Bits balance.
--
-- SERVER ONLY. The client never sets, sends, or computes a balance. It only
-- sees the replicated leaderstats.Bits StringValue - a formatted (K/M/B/...) mirror
-- of the authoritative number held in `state` below. All mutations go through
-- AddBits / TrySpend so there is exactly one code path that can change money.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Format = require(ReplicatedStorage:WaitForChild("HackerTycoon"):WaitForChild("Format"))

local PlayerEconomy = {}

-- userId -> { bits = number, stat = StringValue }
local state: { [number]: { bits: number, stat: StringValue } } = {}

-- Create leaderstats + Bits and initialise the balance to 0.
-- Call once on PlayerAdded.
function PlayerEconomy.Setup(player: Player)
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"

	local bits = Instance.new("StringValue")
	bits.Name = "Bits"
	bits.Value = Format.Short(0)
	bits.Parent = leaderstats

	leaderstats.Parent = player

	state[player.UserId] = { bits = 0, stat = bits }
end

-- Drop a player's state so it can be garbage collected.
-- Call once on PlayerRemoving.
function PlayerEconomy.Cleanup(player: Player)
	state[player.UserId] = nil
end

-- Authoritative balance read (server side).
function PlayerEconomy.GetBits(player: Player): number
	local s = state[player.UserId]
	return s and s.bits or 0
end

-- Overwrite the balance (used when loading a save). Server only.
function PlayerEconomy.SetBits(player: Player, amount: number)
	local s = state[player.UserId]
	if not s then
		return
	end
	s.bits = amount
	s.stat.Value = Format.Short(s.bits)
end

-- Add Bits and sync the replicated (formatted) display.
function PlayerEconomy.AddBits(player: Player, amount: number)
	local s = state[player.UserId]
	if not s then
		return
	end
	s.bits += amount
	s.stat.Value = Format.Short(s.bits)
end

-- Atomic spend. Returns true and deducts the cost if the player can afford it,
-- otherwise returns false and changes nothing. This is the only purchase gate.
function PlayerEconomy.TrySpend(player: Player, amount: number): boolean
	local s = state[player.UserId]
	if not s then
		return false
	end
	if amount < 0 then
		return false
	end
	if s.bits < amount then
		return false
	end
	s.bits -= amount
	s.stat.Value = Format.Short(s.bits)
	return true
end

return PlayerEconomy
