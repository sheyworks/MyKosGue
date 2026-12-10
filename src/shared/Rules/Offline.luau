--!strict
-- Progres offline (GDD Mekanik): dihitung sekali saat join, maks 8 jam, efisiensi 50%, tanpa event.
-- Sengaja ramah: selama pemain pergi tidak ada tutup buku, cicilan, hutang, penghuni pindah,
-- atau penyitaan. Hasilnya tidak masuk totalEarned supaya limit pinjaman bank tidak melonjak.

local Config = require("../Config/Economy")
local Tenants = require("../Config/Tenants")
local Formulas = require("../Formulas")
local Business = require("./Business")
local Level = require("./Level")
local Staff = require("./Staff")

local Offline = {}

-- `now` = os.time(). Mengembalikan ringkasan, atau nil kalau tidak ada yang perlu dihitung.
-- shortcut: musim saat pemain kembali dipakai untuk seluruh masa pergi.
function Offline.settle(
	data: any,
	now: number,
	month: number
): { away: number, income: number, cost: number, earned: number }?
	local last = data.lastOnline
	data.lastOnline = now
	if not data.district or last <= 0 or now - last < Config.offlineMinSeconds then
		return nil
	end

	local away = now - last
	local days = math.floor(math.min(away, Config.offlineMaxHours * 3600) / Config.secondsPerDay)
	local season = Formulas.rentSeasonMultiplier(data.district, month)
	local rent, occupied, ac = 0, 0, 0
	for _, building in data.buildings do
		for _, room in building.rooms do
			local tenant = room.tenantId and data.tenants[room.tenantId]
			if tenant then
				occupied += 1
				if (room.facilities.ac or 0) > 0 then
					ac += 1
				end
				if tenant.mood >= Tenants.lateMood then
					local price = Formulas.roomMarketPrice(room.facilities, data.district)
					rent += Formulas.dailyRent(price, season)
				end
			end
		end
	end

	local monthly = Formulas.utilityCost(occupied, ac)
		+ Formulas.maintenanceCost(Level.buildingValue(data), Business.upkeep(data), data.district)
		+ Staff.salaries(data)
	local income = (rent + Business.dailyIncome(data, month)) * days
	local cost = math.floor(monthly * days / Config.daysPerMonth + 0.5)
	local earned = math.floor(math.max(income - cost, 0) * Config.offlineEfficiency)

	data.cash += earned
	-- Pembangunan usaha dan brosur ikut berjalan
	data.daysPlayed += days
	data.adDays = math.max(data.adDays - days, 0)
	return { away = away, income = income, cost = cost, earned = earned }
end

return Offline
