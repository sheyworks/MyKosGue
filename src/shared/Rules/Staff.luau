--!strict
-- Staf, fasilitas bersama, dan brosur. data.staff[id] = true selama disewa.

local Config = require("../Config/Economy")

local Staff = {}

local function shiftMood(data: any, amount: number)
	for _, tenant in data.tenants do
		tenant.mood = math.clamp(tenant.mood + amount, 0, 100)
	end
end

-- "ok" | "owned" | "level" | "money" | "invalid"
function Staff.hire(data: any, id: string): string
	local info = (Config.staff :: any)[id]
	if not info then
		return "invalid"
	end
	if data.staff[id] then
		return "owned"
	end
	if data.level < info.unlock then
		return "level"
	end
	if data.cash < info.price then
		return "money"
	end
	data.cash -= info.price
	data.staff[id] = true
	shiftMood(data, info.mood)
	return "ok"
end

-- Biaya pasang tidak dikembalikan.
function Staff.fire(data: any, id: string): string
	if not data.staff[id] then
		return "invalid"
	end
	data.staff[id] = nil
	shiftMood(data, -(Config.staff :: any)[id].mood)
	return "ok"
end

function Staff.moodBonus(data: any): number
	local total = 0
	for id in data.staff do
		total += (Config.staff :: any)[id].mood
	end
	return total
end

function Staff.salaries(data: any): number
	local total = 0
	for id in data.staff do
		total += (Config.staff :: any)[id].monthly
	end
	return total
end

-- "ok" | "owned" (masih aktif) | "money"
function Staff.buyAd(data: any): string
	if data.adDays > 0 then
		return "owned"
	end
	if data.cash < Config.ads.brosur then
		return "money"
	end
	data.cash -= Config.ads.brosur
	data.adDays = Config.ads.days
	return "ok"
end

return Staff
