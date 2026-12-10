--!strict
-- Fungsi murni. Urutan pengali: dasar × okupansi × reputasi × musim × kawasan.

local Businesses = require("./Config/Businesses")
local Calendar = require("./Config/Calendar")
local Districts = require("./Config/Districts")
local Economy = require("./Config/Economy")
local Facilities = require("./Config/Facilities")
local Levels = require("./Config/Levels")

local Formulas = {}

local function round(value: number): number
	return math.floor(value + 0.5)
end

function Formulas.formatRupiah(amount: number): string
	local sign = if amount < 0 then "-" else ""
	local value = math.abs(round(amount))
	if value < 1000 then
		return `{sign}Rp{value}`
	end

	local units = { { 1e3, "rb" }, { 1e6, " jt" }, { 1e9, " M" } }
	local index = if value >= 1e9 then 3 elseif value >= 1e6 then 2 else 1
	-- 999.999 dibulatkan jadi 1.000rb, jadi naikkan satuannya.
	if index < 3 and round(value / (units[index][1] :: number) * 100) >= 100_000 then
		index += 1
	end

	local scaled = string.format("%.2f", value / (units[index][1] :: number))
	scaled = scaled:gsub("0+$", ""):gsub("%.$", "")
	local whole, fraction = scaled:match("^(%d+)%.?(%d*)$")
	local grouped = (whole :: string):reverse():gsub("(%d%d%d)", "%1."):reverse():gsub("^%.", "")
	local decimals = if fraction ~= "" then `,{fraction}` else ""
	return `{sign}Rp{grouped}{decimals}{units[index][2]}`
end

function Formulas.xpToNext(level: number): number
	if level >= Levels.maxLevel then
		return 0
	end
	return round(Levels.xpBase * level ^ Levels.xpExponent)
end

function Formulas.constructionXp(cost: number): number
	local xp = math.floor(cost / 1_000_000) * Levels.xp.constructionPerMillion
	return math.min(xp, Levels.xp.constructionMax)
end

-- Biaya upgrade ke `level`.
function Formulas.facilityCost(facility: string, level: number): number
	local data = (Facilities :: any)[facility]
	return round(data.cost * Economy.facilityCostGrowth ^ (level - 1))
end

-- `floor` = nomor lantai yang akan dibangun.
function Formulas.floorCost(floor: number): number
	return round(Economy.floorBaseCost * Economy.floorCostGrowth ^ (floor - 1))
end

function Formulas.roomMarketPrice(
	facilities: { [string]: number },
	district: string,
	buildingMultiplier: number?
): number
	local price = Economy.roomBasePrice
	for facility, level in facilities do
		price += (Facilities :: any)[facility].rent * level
	end
	return round(
		price * (buildingMultiplier or Economy.kosMultiplier) * (Districts :: any)[district].rent
	)
end

function Formulas.rentSeasonMultiplier(district: string, month: number): number
	local districts = Calendar.touristRentDistricts :: any
	local months = Calendar.touristMonths :: any
	return if districts[district] and months[month] then Calendar.touristRent else 1
end

function Formulas.dailyRent(marketPrice: number, seasonMultiplier: number): number
	return round(marketPrice * seasonMultiplier / Economy.daysPerMonth)
end

-- occupancy 0–1, reputation 0–100. Hasil per bulan.
function Formulas.businessIncome(
	business: string,
	level: number,
	occupancy: number,
	reputation: number,
	seasonMultiplier: number,
	district: string
): number
	local base = (Businesses.list :: any)[business].income
		* (1 + Businesses.incomePerLevel * (level - 1))
	local bonus = if (Districts :: any)[district].bonus[business]
		then Businesses.districtBonus
		else 1
	return round(
		base * (0.7 + 0.6 * occupancy) * (0.8 + 0.4 * reputation / 100) * seasonMultiplier * bonus
	)
end

function Formulas.businessUpgradeCost(business: string, currentLevel: number): number
	local capital = (Businesses.list :: any)[business].capital
	return round(capital * Businesses.upgradeCostRate * currentLevel)
end

-- "nyepi" | "pengerupukan" | "galungan" | nil
function Formulas.holiday(month: number, day: number?): string?
	if not day then
		return nil
	elseif month == Calendar.nyepiMonth and day == Calendar.nyepiDay then
		return "nyepi"
	elseif month == Calendar.nyepiMonth and day == Calendar.nyepiDay - 1 then
		return "pengerupukan"
	elseif month == Calendar.galunganMonth and day <= Calendar.galunganDays then
		return "galungan"
	end
	return nil
end

function Formulas.businessSeason(business: string, month: number, day: number?): number
	if business == "laundry" and (Calendar.rainyMonths :: any)[month] then
		return Calendar.rainyLaundryIncome
	end
	local feast = Formulas.holiday(month, day) == "pengerupukan"
	return if feast and (Calendar.foodBusinesses :: any)[business]
		then Calendar.pengerupukanFoodIncome
		else 1
end

-- Pengali kedatangan calon penghuni.
function Formulas.demand(district: string, month: number, day: number?): number
	local quiet = district == "canggu" and not (Calendar.touristMonths :: any)[month]
	local home = Formulas.holiday(month, day) == "galungan"
	return (if quiet then Calendar.cangguOffSeasonOccupancy else 1)
		* (if home then Calendar.galunganOccupancy else 1)
end

-- Modal + semua upgrade satu usaha.
function Formulas.businessWorth(id: string, level: number): number
	local value = (Businesses.list :: any)[id].capital
	for current = 1, level - 1 do
		value += Formulas.businessUpgradeCost(id, current)
	end
	return value
end

-- Uang yang tertanam di lahan & usaha (untuk total aset).
function Formulas.businessValue(data: any): number
	local value = 0
	if data.district then
		value = data.landSlots * Economy.landPerSlot * (Districts :: any)[data.district].land
	end
	for _, business in data.businesses do
		value += Formulas.businessWorth(business.id, business.level)
	end
	return round(value)
end

function Formulas.utilityCost(occupiedRooms: number, acCount: number): number
	return occupiedRooms * (Economy.electricityPerRoom + Economy.waterPerRoom)
		+ acCount * Economy.electricityPerAc
end

function Formulas.maintenanceCost(
	buildingValue: number,
	businessUpkeep: number,
	district: string
): number
	local base = buildingValue * Economy.maintenanceRate + businessUpkeep
	return round(base * (Districts :: any)[district].maintenance)
end

-- `now` = detik Unix. Hari & bulan mulai dari 1.
function Formulas.gameDate(now: number)
	local total = math.floor(now / Economy.secondsPerDay)
	local day = total % Economy.daysPerMonth + 1
	local month = math.floor(total / Economy.daysPerMonth) % 12 + 1
	return {
		day = day,
		month = month,
		rainy = (Calendar.rainyMonths :: any)[month] == true,
		tourist = (Calendar.touristMonths :: any)[month] == true,
		nyepi = month == Calendar.nyepiMonth and day == Calendar.nyepiDay,
	}
end

-- Status overlay Mode Denah: telat 1–7 hari kuning, lebih dari itu merah (PRD).
function Formulas.roomStatus(tenant: { debt: number, lateDays: number }?): string
	if not tenant then
		return "Kosong"
	elseif tenant.debt <= 0 then
		return "Lancar"
	end
	return if tenant.lateDays <= 7 then "Telat" else "Nunggak"
end

return table.freeze(Formulas)
