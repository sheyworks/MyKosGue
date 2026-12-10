-- Jalankan: lune run tests/balance
-- Gaya main (argumen): "royal" (default, selalu opsi event pertama), "hemat" (opsi gratis dulu),
-- "tanpa-event". Contoh: lune run tests/balance hemat
-- Simulasi 12 bulan per kawasan dengan pemain tiruan yang rajin. Laporan balancing:
-- gagal hanya kalau ada error/NaN; selisih antar-kawasan dicetak untuk dinilai manusia.
local process = require("@lune/process")
local Build = require("../src/shared/Rules/Build")
local Business = require("../src/shared/Rules/Business")
local Economy = require("../src/shared/Rules/Economy")
local EconomyConfig = require("../src/shared/Config/Economy")
local Event = require("../src/shared/Rules/Event")
local Calendar = require("../src/shared/Config/Calendar")
local Formulas = require("../src/shared/Formulas")
local Level = require("../src/shared/Rules/Level")
local Tenant = require("../src/shared/Rules/Tenant")
local Schema = require("../src/server/Schema")

local DISTRICTS = { "denpasar", "kuta", "canggu", "ubud", "jimbaran" }
local RUNS = 40
local STYLE = process.args[1] or "royal"
local RESERVE = 5_000_000
-- usaha diurutkan dari balik modal tercepat
local BUSINESSES = { "fotokopi", "angkringan", "rental_ps", "parkir", "laundry", "futsal" }

local function manage(data)
	if
		data.buildings[1].floors < 4
		and data.cash > RESERVE + Formulas.floorCost(data.buildings[1].floors + 1)
	then
		Build.addFloor(data)
	end
	for _, id in BUSINESSES do
		if not Business.find(data, id) and data.cash > RESERVE + 40_000_000 then
			if #data.businesses >= data.landSlots then
				Business.buyLand(data)
			end
			Business.build(data, id)
		end
	end
	-- Upgrade fasilitas yang balik modal <= 12 bulan dan penghuninya masih sanggup
	for _, room in data.buildings[1].rooms do
		for _, facility in { "kasur", "lemari", "meja" } do
			local tenant = room.tenantId and data.tenants[room.tenantId]
			local limit = if tenant then tenant.budget else 700_000
			local after = table.clone(room.facilities)
			after[facility] = (after[facility] or 0) + 1
			if
				after[facility] <= 5
				and Formulas.facilityCost(facility, after[facility]) <= 12 * (Formulas.roomMarketPrice(
					after,
					data.district
				) - Formulas.roomMarketPrice(room.facilities, data.district))
				and Formulas.roomMarketPrice(after, data.district) <= limit
				and data.cash > RESERVE
			then
				Build.upgrade(data, room.id, facility)
			end
		end
	end
end

local function simulate(district: string, seed: number)
	local random = Random and Random.new(seed)
	math.randomseed(seed)
	local rng = if random
		then function()
			return random:NextNumber()
		end
		else math.random
	local data = Schema.template(EconomyConfig)
	data.district = district
	local candidates, wait, cooldowns = { Tenant.roll(data, rng) }, nil, {}
	local lv5, lv10
	local eventCash, rentCash = 0, 0

	for day = 0, 359 do
		local month, date = math.floor(day / 30) % 12 + 1, day % 30 + 1
		local nyepi = month == Calendar.nyepiMonth and date == Calendar.nyepiDay

		for index = #candidates, 1, -1 do
			for _, room in data.buildings[1].rooms do
				if
					not room.tenantId
					and Tenant.accept(data, candidates[index], room.id) == "ok"
				then
					table.remove(candidates, index)
					break
				end
			end
		end
		if #candidates >= 3 then
			table.remove(candidates, 1) -- tolak yang paling lama
		end

		Economy.tickDay(data, month, rng)
		rentCash += Economy.collectBox(data)
		for _, room in data.buildings[1].rooms do
			Tenant.collectDebt(data, room.id, "tegas", rng())
		end
		if not nyepi then
			local arrived
			wait, arrived = Tenant.arrive(data, wait, #candidates, month, rng)
			if arrived then
				table.insert(candidates, arrived)
			end
			local pending = STYLE ~= "tanpa-event"
				and rng() < EconomyConfig.eventChancePerDay
				and Event.roll(data, month, cooldowns, rng)
			if pending then
				cooldowns[pending.id] = data.daysPlayed + Event.get(pending.id).cooldownDays
				local order = { 1, 2, 3 }
				if STYLE == "hemat" then
					local choices = Event.get(pending.id).choices
					table.sort(order, function(a, b)
						local ca = choices[a] and choices[a].effects.cash or 0
						local cb = choices[b] and choices[b].effects.cash or 0
						return ca > cb or (ca == cb and a < b)
					end)
				end
				for _, choice in order do
					local before = data.cash
					if Event.resolve(data, pending, choice, rng) == "ok" then
						eventCash += data.cash - before
						break
					end
				end
			end
		end
		manage(data)
		if Economy.closeDue(data) then
			Economy.close(data)
		end
		assert(data.cash == data.cash and data.reputation == data.reputation, `NaN di {district}`)
		lv5 = lv5 or (data.level >= 5 and day + 1 or nil)
		lv10 = lv10 or (data.level >= 10 and day + 1 or nil)
	end

	local filled = 0
	for _ in data.tenants do
		filled += 1
	end
	return Level.assets(data),
		data.level,
		lv5,
		lv10,
		filled / #data.buildings[1].rooms,
		data.buildings[1].floors,
		rentCash / 12,
		eventCash / 12
end

local function minutes(days: number, count: number): string
	return if count == 0
		then "tidak pernah"
		else `{math.floor(days / count * EconomyConfig.secondsPerDay / 60)} mnt ({count}/{RUNS})`
end

local best, worst = -math.huge, math.huge
for _, district in DISTRICTS do
	local assets, level, filled, floors = 0, 0, 0, 0
	local lv5, lv5n, lv10, lv10n = 0, 0, 0, 0
	local rent, events = 0, 0
	for seed = 1, RUNS do
		local a, l, five, ten, occupancy, f, r, e = simulate(district, seed)
		rent += r / RUNS
		events += e / RUNS
		assets += a / RUNS
		level += l / RUNS
		filled += occupancy / RUNS
		floors += f / RUNS
		if five then
			lv5, lv5n = lv5 + five, lv5n + 1
		end
		if ten then
			lv10, lv10n = lv10 + ten, lv10n + 1
		end
	end
	best, worst = math.max(best, assets), math.min(worst, assets)
	print(
		"  per bulan: sewa+usaha "
			.. Formulas.formatRupiah(rent)
			.. ", kartu kejadian "
			.. Formulas.formatRupiah(events)
	)
	print(
		string.format(
			"%-9s aset %-11s level %.1f  lantai %.1f  terisi %d%%  Lv5 %s  Lv10 %s",
			district,
			Formulas.formatRupiah(assets),
			level,
			floors,
			math.floor(filled * 100),
			minutes(lv5, lv5n),
			minutes(lv10, lv10n)
		)
	)
end
local spread = (best - worst) / worst * 100
print(
	string.format(
		"selisih aset antar-kawasan: %.1f%% (target <= 15%%) %s",
		spread,
		if spread <= 15 then "LULUS" else "BELUM"
	)
)
