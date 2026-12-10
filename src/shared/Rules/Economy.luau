--!strict
-- Sewa harian, kotak sewa, dan tutup buku.

local Config = require("../Config/Economy")
local Levels = require("../Config/Levels")
local Tenants = require("../Config/Tenants")
local Formulas = require("../Formulas")
local Level = require("./Level")

local Economy = {}

local function eachOccupied(data: any, visit: (room: any, tenant: any) -> ())
	for _, building in data.buildings do
		for _, room in building.rooms do
			if room.tenantId then
				visit(room, data.tenants[room.tenantId])
			end
		end
	end
end

local function leave(data: any, room: any)
	data.tenants[room.tenantId] = nil
	room.tenantId = nil
end

function Economy.tickDay(data: any, month: number, rng: () -> number)
	local season = Formulas.rentSeasonMultiplier(data.district, month)
	local paid, daily = 0, 0
	eachOccupied(data, function(room, tenant)
		if tenant.mood < Tenants.leaveMood then
			leave(data, room)
			return
		end
		local rent =
			Formulas.dailyRent(Formulas.roomMarketPrice(room.facilities, data.district), season)
		daily += rent
		local late = tenant.mood < Tenants.lateMood
			or (tenant.trait == "Pelupa" and rng() < Tenants.forgetfulLateChance)
		if late then
			tenant.debt += rent
		else
			paid += rent
		end
		if tenant.debt > 0 then
			tenant.lateDays += 1
		end
	end)

	-- Kotak sewa penuh: kelebihan sewa hangus
	local capacity = math.max(daily * Config.rentBoxDays, data.rentBox)
	data.rentBox = math.min(data.rentBox + paid, capacity)
	data.daysPlayed += 1
	data.daysSinceClose += 1
	Level.addXp(data, Levels.xp.day)
end

function Economy.collectBox(data: any): number
	local amount = data.rentBox
	data.rentBox = 0
	data.cash += amount
	data.monthIncome += amount
	data.stats.totalEarned += amount
	return amount
end

function Economy.daysUntilClose(data: any): number
	local length = if data.closes == 0 then Config.firstMonthDays else Config.daysPerMonth
	return math.max(length - data.daysSinceClose, 0)
end

function Economy.closeDue(data: any): boolean
	return Economy.daysUntilClose(data) == 0
end

function Economy.close(data: any)
	local occupied, ac = 0, 0
	eachOccupied(data, function(room)
		occupied += 1
		if (room.facilities.ac or 0) > 0 then
			ac += 1
		end
	end)
	local utility = Formulas.utilityCost(occupied, ac)
	local maintenance = Formulas.maintenanceCost(Level.buildingValue(data), 0, data.district)
	local total = utility + maintenance
	local income = data.monthIncome

	data.cash -= total
	data.negativeMonths = if data.cash < 0 then data.negativeMonths + 1 else 0
	if income > total then
		Level.addXp(data, Levels.xp.profitableClose)
	end

	-- Sewa ikut harga pasar; yang tidak sanggup pindah
	eachOccupied(data, function(room, tenant)
		if Formulas.roomMarketPrice(room.facilities, data.district) > tenant.budget then
			leave(data, room)
		end
	end)

	data.closes += 1
	data.daysSinceClose = 0
	data.monthIncome = 0
	return {
		income = income,
		utility = utility,
		maintenance = maintenance,
		total = total,
		profit = income - total,
		cash = data.cash,
	}
end

return Economy
