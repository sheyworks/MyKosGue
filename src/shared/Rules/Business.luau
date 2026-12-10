--!strict
-- Lahan & usaha. data.businesses = { { id, level, readyDay } }, satu usaha per jenis.

local Config = require("../Config/Businesses")
local Calendar = require("../Config/Calendar")
local Districts = require("../Config/Districts")
local Economy = require("../Config/Economy")
local Formulas = require("../Formulas")
local Level = require("./Level")

local Business = {}

function Business.find(data: any, id: string): any?
	for _, business in data.businesses do
		if business.id == id then
			return business
		end
	end
	return nil
end

function Business.ready(data: any, business: any): boolean
	return data.daysPlayed >= business.readyDay
end

-- `discount` dipakai event makelar tanah (0,8 = diskon 20%).
function Business.landPrice(data: any, discount: number?): number
	local rate = (Districts :: any)[data.district].land
	return math.floor(Economy.landPerSlot * rate * (discount or 1) + 0.5)
end

-- "ok" | "level" | "max" | "money"
function Business.buyLand(data: any, discount: number?): string
	if data.level < Config.unlock then
		return "level"
	end
	if data.landSlots >= Economy.businessSlots then
		return "max"
	end
	local cost = Business.landPrice(data, discount)
	if data.cash < cost then
		return "money"
	end
	data.cash -= cost
	data.landSlots += 1
	Level.addXp(data, Formulas.constructionXp(cost))
	return "ok"
end

-- "ok" | "level" | "owned" | "land" (tidak ada petak kosong) | "money" | "invalid"
function Business.build(data: any, id: string): string
	local info = (Config.list :: any)[id]
	if not info then
		return "invalid"
	end
	if data.level < Config.unlock then
		return "level"
	end
	if Business.find(data, id) then
		return "owned"
	end
	if #data.businesses >= data.landSlots then
		return "land"
	end
	if data.cash < info.capital then
		return "money"
	end
	data.cash -= info.capital
	table.insert(
		data.businesses,
		{ id = id, level = 1, readyDay = data.daysPlayed + info.buildDays }
	)
	Level.addXp(data, Formulas.constructionXp(info.capital))
	return "ok"
end

-- "ok" | "building" | "max" | "money" | "invalid"
function Business.upgrade(data: any, id: string): string
	local business = Business.find(data, id)
	if not business then
		return "invalid"
	end
	if not Business.ready(data, business) then
		return "building"
	end
	if business.level >= Config.maxLevel then
		return "max"
	end
	local cost = Formulas.businessUpgradeCost(id, business.level)
	if data.cash < cost then
		return "money"
	end
	data.cash -= cost
	business.level += 1
	Level.addXp(data, Formulas.constructionXp(cost))
	return "ok"
end

local function occupancy(data: any): number
	local filled, total = 0, 0
	for _, building in data.buildings do
		for _, room in building.rooms do
			total += 1
			if room.tenantId then
				filled += 1
			end
		end
	end
	return if total > 0 then filled / total else 0
end

-- Perkiraan pemasukan satu usaha per bulan.
function Business.monthlyIncome(data: any, business: any, month: number, day: number?): number
	-- Galungan: sebagian orang pulang kampung
	local home = Formulas.holiday(month, day) == "galungan"
	return Formulas.businessIncome(
		business.id,
		business.level,
		occupancy(data) * (if home then Calendar.galunganOccupancy else 1),
		data.reputation,
		Formulas.businessSeason(business.id, month, day),
		data.district
	)
end

function Business.dailyIncome(data: any, month: number, day: number?): number
	local total = 0
	for _, business in data.businesses do
		if Business.ready(data, business) then
			total += math.floor(
				Business.monthlyIncome(data, business, month, day) / Economy.daysPerMonth + 0.5
			)
		end
	end
	return total
end

function Business.upkeep(data: any): number
	local total = 0
	for _, business in data.businesses do
		if Business.ready(data, business) then
			total += (Config.list :: any)[business.id].upkeep
		end
	end
	return total
end

return Business
