--!strict
-- XP, level, dan syarat naik level.

local Economy = require("../Config/Economy")
local Levels = require("../Config/Levels")
local Formulas = require("../Formulas")

local Level = {}

-- shortcut: nilai bangunan = Rp15 jt per lantai; GDD belum mendefinisikannya.
function Level.buildingValue(data: any): number
	local floors = 0
	for _, building in data.buildings do
		floors += building.floors
	end
	return floors * Economy.floorBaseCost
end

local function meets(data: any, level: number): boolean
	local need = (Levels.requirements :: any)[level]
	return not need
		or (
			data.buildings[1].floors >= need.floors
			and data.cash + Level.buildingValue(data) >= need.assets
		)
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
