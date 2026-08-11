--!strict
-- GeneratorConfig - data-driven tier definitions for Hacker Tycoon "Cores".
-- Public tuning data (costs / rates / cosmetics). This is NOT a security
-- boundary: balances and purchase validation live entirely on the server
-- (see PlayerEconomy). Tweak numbers here to retune the whole economy.

local GeneratorConfig = {}

-- Ordered tiers 1..12. MK1-5 are the hand-authored originals; MK6-12 continue
-- the curve (cost x5 per tier, rate ~x4.35 per tier).
--   cost  = Bits required to buy the Core
--   rate  = Bits per second produced while the Core is owned
--   color = neon tint for the spawned Core part
GeneratorConfig.Tiers = {
	[1]  = { name = "Core MK1",  cost = 50,         rate = 1,       color = Color3.fromRGB(  0, 255, 120) },
	[2]  = { name = "Core MK2",  cost = 250,        rate = 5,       color = Color3.fromRGB(  0, 200, 255) },
	[3]  = { name = "Core MK3",  cost = 1000,       rate = 18,      color = Color3.fromRGB(180,  90, 255) },
	[4]  = { name = "Core MK4",  cost = 5000,       rate = 75,      color = Color3.fromRGB(255, 160,   0) },
	[5]  = { name = "Core MK5",  cost = 25000,      rate = 300,     color = Color3.fromRGB(255,  40,  90) },
	[6]  = { name = "Core MK6",  cost = 125000,     rate = 1300,    color = Color3.fromRGB(255,   0, 200) },
	[7]  = { name = "Core MK7",  cost = 625000,     rate = 5700,    color = Color3.fromRGB(150,   0, 255) },
	[8]  = { name = "Core MK8",  cost = 3125000,    rate = 24800,   color = Color3.fromRGB( 40,  80, 255) },
	[9]  = { name = "Core MK9",  cost = 15625000,   rate = 108000,  color = Color3.fromRGB(  0, 255, 200) },
	[10] = { name = "Core MK10", cost = 78125000,   rate = 470000,  color = Color3.fromRGB(170, 255,   0) },
	[11] = { name = "Core MK11", cost = 390625000,  rate = 2043000, color = Color3.fromRGB(255, 215,   0) },
	[12] = { name = "Core MK12", cost = 1953125000, rate = 8887000, color = Color3.fromRGB(255, 255, 255) },
}

GeneratorConfig.MaxTier = 12

function GeneratorConfig.Get(tier: number)
	return GeneratorConfig.Tiers[tier]
end

return GeneratorConfig
