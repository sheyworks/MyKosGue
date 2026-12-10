--!strict
-- Sewa harian, kotak sewa, dan tutup buku.

local Businesses = require("../Config/Businesses")
local Calendar = require("../Config/Calendar")
local Config = require("../Config/Economy")
local Levels = require("../Config/Levels")
local Tenants = require("../Config/Tenants")
local Formulas = require("../Formulas")
local Business = require("./Business")
local Level = require("./Level")
local Loan = require("./Loan")
local Staff = require("./Staff")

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

function Economy.collectBox(data: any): number
	local amount = data.rentBox
	data.rentBox = 0
	data.cash += amount
	data.monthIncome += amount
	data.stats.totalEarned += amount
	return amount
end

function Economy.tickDay(data: any, month: number, rng: () -> number, day: number?)
	-- Mood hari raya diberikan sekali: awal Galungan, dan malam pengerupukan
	local holiday = Formulas.holiday(month, day)
	local bonus = if holiday == "galungan" and day == 1
		then Calendar.galunganMood
		elseif holiday == "pengerupukan" then Calendar.pengerupukanMood
		else 0
	if bonus > 0 then
		eachOccupied(data, function(_, tenant)
			tenant.mood = math.min(tenant.mood + bonus, 100)
		end)
	end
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
			tenant.missed = (tenant.missed or 0) + 1
		else
			paid += rent
		end
		if tenant.debt > 0 then
			tenant.lateDays += 1
		end
	end)

	local business = Business.dailyIncome(data, month, day)
	paid += business
	daily += business

	-- Kotak sewa penuh: kelebihan sewa hangus
	local capacity = math.max(daily * Config.rentBoxDays, data.rentBox)
	data.rentBox = math.min(data.rentBox + paid, capacity)
	if data.staff.penjaga then
		Economy.collectBox(data)
	end
	data.adDays = math.max(data.adDays - 1, 0)
	data.daysPlayed += 1
	data.daysSinceClose += 1
	Level.addXp(data, Levels.xp.day)
end

function Economy.daysUntilClose(data: any): number
	local length = if data.closes == 0 then Config.firstMonthDays else Config.daysPerMonth
	return math.max(length - data.daysSinceClose, 0)
end

function Economy.closeDue(data: any): boolean
	return Economy.daysUntilClose(data) == 0
end

-- Bank menyita aset termurah: satu usaha atau lantai teratas. Lantai 1 tidak pernah hilang.
-- Nilainya dipakai menutup minus, tanpa kembalian.
local function seize(data: any): string?
	local building = data.buildings[1]
	local name: string?, value, index = nil, math.huge, nil
	for position, business in data.businesses do
		local worth = Formulas.businessWorth(business.id, business.level)
		if worth < value then
			name, value, index = (Businesses.list :: any)[business.id].name, worth, position
		end
	end
	if building.floors > 1 and Formulas.floorCost(building.floors) < value then
		name, value, index = `Lantai {building.floors}`, Formulas.floorCost(building.floors), nil
	end
	if not name then
		return nil
	end

	if index then
		table.remove(data.businesses, index)
	else
		for position = #building.rooms, 1, -1 do
			local room = building.rooms[position]
			if tonumber(room.id:match("^(%d+)-")) == building.floors then
				if room.tenantId then
					leave(data, room)
				end
				table.remove(building.rooms, position)
			end
		end
		building.floors -= 1
	end
	data.cash = math.min(data.cash + value, 0)
	return name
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
	local maintenance =
		Formulas.maintenanceCost(Level.buildingValue(data), Business.upkeep(data), data.district)
	local salaries = Staff.salaries(data)
	local installments, online = Loan.payMonth(data)
	local total = utility + maintenance + salaries + installments
	local income = data.monthIncome

	data.cash -= total
	local terror = online and data.cash < 0
	if terror then
		data.reputation = math.max(data.reputation + Config.loans.pinjol.lateReputation, 0)
	end
	data.negativeMonths = if data.cash < 0 then data.negativeMonths + 1 else 0
	if income > total then
		Level.addXp(data, Levels.xp.profitableClose)
	end

	local seized: string? = nil
	if data.negativeMonths >= Config.seizeAfterNegativeMonths then
		seized = seize(data)
		data.negativeMonths = 0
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
		salaries = salaries,
		installments = installments,
		terror = terror,
		seized = seized,
		total = total,
		profit = income - total,
		cash = data.cash,
	}
end

return Economy
