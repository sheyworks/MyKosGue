--!strict
-- XP, level, dan syarat naik level.

local Levels = require("../Config/Levels")
local Formulas = require("../Formulas")
local Loan = require("./Loan")

local Level = {}

-- Nilai bangunan = total harga semua lantainya (GDD belum mendefinisikan).
function Level.buildingValue(data: any): number
	local value = 0
	for _, building in data.buildings do
		for floor = 1, building.floors do
			value += Formulas.floorCost(floor)
		end
	end
	return value
end

-- Total aset: kas + bangunan - sisa pinjaman (supaya syarat level tidak bisa dipenuhi dengan berutang).
function Level.assets(data: any): number
	return data.cash
		+ Level.buildingValue(data)
		+ Formulas.businessValue(data)
		- Loan.outstanding(data)
end

local function meets(data: any, level: number): boolean
	local need = (Levels.requirements :: any)[level]
	return not need
		or (data.buildings[1].floors >= need.floors and Level.assets(data) >= need.assets)
end

-- XP tetap menumpuk saat syarat belum terpenuhi.
function Level.addXp(data: any, amount: number)
	data.xp += amount
	while data.level < Levels.maxLevel do
		local needed = Formulas.xpToNext(data.level)
		if data.xp < needed or not meets(data, data.level + 1) then
			break
		end
		data.xp -= needed
		data.level += 1
	end
end

return Level
