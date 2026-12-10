--!strict
-- Paspor Dewata: stempel sekali per landmark, plus stempel panen di sawah.

local Calendar = require("../Config/Calendar")
local Landmarks = require("../Config/Landmarks")
local Levels = require("../Config/Levels")
local Level = require("./Level")

local COMPLETE = 10 -- papan nama edisi Bali

local Passport = {}

-- Jarak diukur dari tepi tapak, supaya pura bertembok bisa distempel dari luar.
local function near(landmark: Landmarks.Landmark, x: number, z: number): boolean
	local dx = math.max(math.abs(x - landmark.x) - landmark.w / 2, 0)
	local dz = math.max(math.abs(z - landmark.z) - landmark.d / 2, 0)
	return dx * dx + dz * dz <= Landmarks.stampRadius ^ 2
end

-- Mengembalikan id stempel yang baru didapat.
function Passport.visit(data: any, x: number, z: number, month: number): { string }
	local new: { string } = {}
	local function stamp(id: string)
		if not data.passportStamps[id] then
			data.passportStamps[id] = true
			data.cash += Landmarks.stampCash
			Level.addXp(data, Levels.xp.stamp)
			table.insert(new, id)
		end
	end
	for id, landmark in Landmarks.list do
		if near(landmark, x, z) then
			stamp(id)
			if id == "sawah_subak" and (Calendar.harvestMonths :: any)[month] then
				stamp("panen")
			end
		end
	end
	return new
end

function Passport.count(data: any): number
	local count = 0
	for _ in data.passportStamps do
		count += 1
	end
	return count
end

function Passport.complete(data: any): boolean
	return Passport.count(data) >= COMPLETE
end

return Passport
