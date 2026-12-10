--!strict
-- Upgrade fasilitas kamar.

local Config = require("../Config/Economy")
local Facilities = require("../Config/Facilities")
local Levels = require("../Config/Levels")
local Formulas = require("../Formulas")
local Level = require("./Level")
local Tenant = require("./Tenant")

local Build = {}

-- "ok" | "level" | "money" | "max" | "invalid"
function Build.upgrade(data: any, roomId: string, facility: string): string
	local room = Tenant.findRoom(data, roomId)
	local info = (Facilities :: any)[facility]
	if not room or not info then
		return "invalid"
	end
	if data.level < info.unlock then
		return "level"
	end
	local level = (room.facilities[facility] or 0) + 1
	if level > Config.maxFacilityLevel then
		return "max"
	end
	local cost = Formulas.facilityCost(facility, level)
	if data.cash < cost then
		return "money"
	end
	data.cash -= cost
	room.facilities[facility] = level
	local tenant = room.tenantId and data.tenants[room.tenantId]
	if tenant then
		tenant.mood = math.min(tenant.mood + info.comfort, 100)
	end
	Level.addXp(data, Levels.xp.facility)
	return "ok"
end

-- Biaya menaikkan semua fasilitas yang sudah terbuka di satu kamar sampai mentok.
function Build.maxCost(data: any, roomId: string): number
	local room = Tenant.findRoom(data, roomId)
	local total = 0
	if room then
		for facility, info in Facilities :: any do
			if data.level >= info.unlock then
				for level = (room.facilities[facility] or 0) + 1, Config.maxFacilityLevel do
					total += Formulas.facilityCost(facility, level)
				end
			end
		end
	end
	return total
end

-- "ok" | "money" | "max" | "invalid". Semua atau tidak sama sekali.
function Build.maximize(data: any, roomId: string): string
	local room = Tenant.findRoom(data, roomId)
	if not room then
		return "invalid"
	end
	local cost = Build.maxCost(data, roomId)
	if cost == 0 then
		return "max"
	end
	if data.cash < cost then
		return "money"
	end
	local unlocked = {}
	for facility, info in Facilities :: any do
		-- Level dikunci di awal: XP dari upgrade tidak boleh menambah tagihan di tengah jalan
		if data.level >= info.unlock then
			table.insert(unlocked, facility)
		end
	end
	for _, facility in unlocked do
		while (room.facilities[facility] or 0) < Config.maxFacilityLevel do
			Build.upgrade(data, roomId, facility)
		end
	end
	return "ok"
end

-- Biaya menaikkan satu fasilitas 1 level di semua kamar.
function Build.massCost(data: any, facility: string): number
	local total = 0
	for _, building in data.buildings do
		for _, room in building.rooms do
			local level = (room.facilities[facility] or 0) + 1
			if level <= Config.maxFacilityLevel then
				total += Formulas.facilityCost(facility, level)
			end
		end
	end
	return total
end

-- "ok" | "level" | "money" | "max" | "invalid". Semua atau tidak sama sekali.
function Build.massUpgrade(data: any, facility: string): string
	local info = (Facilities :: any)[facility]
	if not info then
		return "invalid"
	end
	if data.level < info.unlock then
		return "level"
	end
	local cost = Build.massCost(data, facility)
	if cost == 0 then
		return "max"
	end
	if data.cash < cost then
		return "money"
	end
	for _, building in data.buildings do
		for _, room in building.rooms do
			Build.upgrade(data, room.id, facility)
		end
	end
	return "ok"
end

-- "ok" | "level" | "money" | "max"
function Build.addFloor(data: any): string
	local building = data.buildings[1]
	local floor = building.floors + 1
	if floor > Config.maxFloors then
		return "max"
	end
	if data.level < (Levels.floorUnlocks :: any)[floor] then
		return "level"
	end
	local cost = Formulas.floorCost(floor)
	if data.cash < cost then
		return "money"
	end
	data.cash -= cost
	building.floors = floor
	for n = 1, Config.roomsPerFloor do
		table.insert(building.rooms, { id = `{floor}-{n}`, facilities = {} })
	end
	Level.addXp(data, Levels.xp.floor)
	return "ok"
end

return Build
