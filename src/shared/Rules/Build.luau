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

return Build
