-- LeaderboardService - live server (per-server) top-Bits board.
--
-- SERVER ONLY. Every few seconds, sorts the online players by their
-- authoritative Bits balance and writes the formatted list onto the
-- Leaderboard Spire's label (built by MapBuilder). No persistence needed -
-- this is the current server's ranking. Global (cross-server) board is S6+.

local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local modules = ServerScriptService:WaitForChild("HackerTycoon")
local PlayerEconomy = require(modules:WaitForChild("PlayerEconomy"))
local MapBuilder = require(modules:WaitForChild("MapBuilder"))
local Format = require(ReplicatedStorage:WaitForChild("HackerTycoon"):WaitForChild("Format"))

local LeaderboardService = {}

local TICK = 3
local started = false

local function update()
	local label = MapBuilder.GetLeaderboardLabel()
	if not label then
		return
	end

	local list = {}
	for _, p in ipairs(Players:GetPlayers()) do
		list[#list + 1] = { name = p.Name, bits = PlayerEconomy.GetBits(p) }
	end
	table.sort(list, function(a, b)
		return a.bits > b.bits
	end)

	local lines = { "> top --bits", "" }
	if #list == 0 then
		lines[#lines + 1] = "(no operators online)"
	else
		for i = 1, math.min(10, #list) do
			lines[#lines + 1] = string.format("%d. %s  %s", i, list[i].name, Format.Short(list[i].bits))
		end
	end
	label.Text = table.concat(lines, string.char(10))
end

function LeaderboardService.Start()
	if started then
		return
	end
	started = true
	task.spawn(function()
		while true do
			update()
			task.wait(TICK)
		end
	end)
end

return LeaderboardService
