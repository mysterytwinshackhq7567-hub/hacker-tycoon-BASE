-- IncomeService - the server income loop.
--
-- SERVER ONLY. Once per second, grants every player BASE_RATE plus the sum of
-- their owned Core rates (BuyService.GetTotalRate), via PlayerEconomy.AddBits.
-- The BASE_RATE trickle bootstraps brand-new players (0 Cores) so they can
-- afford their first Core. Single, server-authoritative income source.

local ServerScriptService = game:GetService("ServerScriptService")
local Players = game:GetService("Players")

local modules = ServerScriptService:WaitForChild("HackerTycoon")
local PlayerEconomy = require(modules:WaitForChild("PlayerEconomy"))
local BuyService = require(modules:WaitForChild("BuyService"))
local CacheService = require(modules:WaitForChild("CacheService"))

local IncomeService = {}

local TICK = 1
local BASE_RATE = 1 -- idle trickle so a fresh player (no Cores) can buy their first
local started = false

function IncomeService.Start()
	if started then
		return
	end
	started = true
	task.spawn(function()
		while true do
			task.wait(TICK)
			for _, player in ipairs(Players:GetPlayers()) do
				-- Income accrues into the player's UNCOLLECTED Cache; they bank it at the
				-- Collect pad on their plot (CacheService). The spendable balance is
				-- unchanged here - only the destination of income moved.
				CacheService.AddToCache(player, BASE_RATE + BuyService.GetTotalRate(player))
			end
		end
	end)
end

return IncomeService
