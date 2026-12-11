-- Jalankan: lune run tests/rules
local Build = require("../src/shared/Rules/Build")
local Business = require("../src/shared/Rules/Business")
local Economy = require("../src/shared/Rules/Economy")
local EconomyConfig = require("../src/shared/Config/Economy")
local Event = require("../src/shared/Rules/Event")
local Formulas = require("../src/shared/Formulas")
local Level = require("../src/shared/Rules/Level")
local Loan = require("../src/shared/Rules/Loan")
local Staff = require("../src/shared/Rules/Staff")
local Tenant = require("../src/shared/Rules/Tenant")
local Schema = require("../src/server/Schema")

local passed, failed = 0, 0
local function check(name: string, actual: any, expected: any)
	if actual == expected then
		passed += 1
	else
		failed += 1
		print(`GAGAL {name}: dapat {actual}, harusnya {expected}`)
	end
end

local function fresh()
	local data = Schema.template(EconomyConfig)
	data.district = "denpasar"
	return data
end
local function always(value: number)
	return function()
		return value
	end
end
local function candidate(data, job: string?, trait: string?)
	local c = Tenant.roll(data, always(0.5))
	c.job = job or "Mahasiswa"
	c.trait = trait or "Ramah"
	c.budget = 600_000
	return c
end

-- Migrasi skema 1 -> 2
local v1 = Schema.template(EconomyConfig)
v1.version, v1.rentBox, v1.monthIncome, v1.daysPlayed, v1.nextTenantId, v1.closes =
	1, nil, nil, nil, nil, nil
v1.cash = 123
local v2 = Schema.migrate(v1)
check("migrasi ke versi terbaru", v2.version, Schema.template(EconomyConfig).version)
check("iklan ditambah", v2.adDays, 0)
check("lahan ditambah", v2.landSlots, 0)
check("kotak sewa ditambah", v2.rentBox, 0)
check("id penghuni ditambah", v2.nextTenantId, 1)
check("kas lama utuh", v2.cash, 123)

-- Calon penghuni
local data = fresh()
local low, high = Tenant.roll(data, always(0)), Tenant.roll(data, always(0.999999))
check("id unik", low.id ~= high.id, true)
check("budget minimum mahasiswa", low.budget, 400_000)
check("budget maksimum", high.budget, 1_800_000)

-- Terima
local first = candidate(data)
check("terima", Tenant.accept(data, first, "1-1"), "ok")
check("kamar terisi", data.buildings[1].rooms[1].tenantId, first.id)
check("mood awal", data.tenants[first.id].mood, 70)
check("xp penghuni baru", data.xp, 10)
check("kamar sudah terisi", Tenant.accept(data, candidate(data), "1-1"), "occupied")
check("kamar tidak ada", Tenant.accept(data, candidate(data), "9-9"), "invalid")
local poor = candidate(data)
poor.budget = 100_000
check("budget kurang", Tenant.accept(data, poor, "1-2"), "budget")

-- Hari berjalan: sewa 400rb / 30
Economy.tickDay(data, 5, always(0.99))
check("sewa masuk kotak", data.rentBox, 13_333)
check("xp harian", data.xp, 13)
check("hitungan tutup buku", data.daysSinceClose, 1)
for _ = 1, 10 do
	Economy.tickDay(data, 5, always(0.99))
end
check("kotak sewa penuh 7 hari", data.rentBox, 13_333 * 7)
check("ambil sewa", Economy.collectBox(data), 13_333 * 7)
check("kas bertambah", data.cash, 20_000_000 + 13_333 * 7)
check("kotak kosong", data.rentBox, 0)
check("pemasukan bulan tercatat", data.monthIncome, 13_333 * 7)

-- Telat bayar & tagih
local late = fresh()
local forgetful = candidate(late, nil, "Pelupa")
Tenant.accept(late, forgetful, "1-1")
Economy.tickDay(late, 5, always(0))
check("pelupa telat", late.tenants[forgetful.id].debt, 13_333)
check("tidak masuk kotak", late.rentBox, 0)
check("lama telat", late.tenants[forgetful.id].lateDays, 1)
local cashBefore = late.cash
check("tagih gagal", Tenant.collectDebt(late, "1-1", "tegas", 0.9), "refused")
check("mood turun walau gagal", late.tenants[forgetful.id].mood, 60)
check("sekali sehari", Tenant.collectDebt(late, "1-1", "tegas", 0), "wait")
late.daysPlayed += 1
check("tagih berhasil", Tenant.collectDebt(late, "1-1", "keras", 0), "paid")
check("hutang lunas", late.tenants[forgetful.id].debt, 0)
check("uang masuk", late.cash, cashBefore + 13_333)
check("reputasi turun", late.reputation, 49)
check("tidak ada hutang", Tenant.collectDebt(late, "1-1", "halus", 0), "invalid")
check("cara palsu", Tenant.collectDebt(late, "1-1", "pukul", 0), "invalid")

-- Mood rendah: telat, lalu pindah
late.tenants[forgetful.id].mood = 5
Economy.tickDay(late, 5, always(0.99))
check("pindah keluar", late.buildings[1].rooms[1].tenantId, nil)
check("data penghuni dihapus", next(late.tenants), nil)

-- Upgrade fasilitas
local build = fresh()
local guest = candidate(build)
Tenant.accept(build, guest, "1-1")
check("upgrade kasur", Build.upgrade(build, "1-1", "kasur"), "ok")
check("biaya dipotong", build.cash, 19_700_000)
check("mood naik", build.tenants[guest.id].mood, 72)
check("xp fasilitas", build.xp, 35)
check("AC belum terbuka", Build.upgrade(build, "1-1", "ac"), "level")
check("fasilitas palsu", Build.upgrade(build, "1-1", "kolam"), "invalid")
build.cash = 0
check("uang kurang", Build.upgrade(build, "1-1", "meja"), "money")
build.cash = 100_000_000
build.buildings[1].rooms[1].facilities.kasur = 5
check("level maksimum", Build.upgrade(build, "1-1", "kasur"), "max")

-- Bangun lantai
local tower = fresh()
tower.cash = 500_000_000
check("lantai 2 butuh Lv5", Build.addFloor(tower), "level")
tower.level = 5
check("bangun lantai 2", Build.addFloor(tower), "ok")
check("biaya lantai 2", tower.cash, 500_000_000 - 22_500_000)
check("jumlah lantai", tower.buildings[1].floors, 2)
check("kamar jadi 8", #tower.buildings[1].rooms, 8)
check("id kamar lantai 2", tower.buildings[1].rooms[5].id, "2-1")
check("xp lantai baru", tower.xp + Formulas.xpToNext(5) * (tower.level - 5), 150)
check("lantai 3 butuh Lv8", Build.addFloor(tower), "level")
tower.level = 12
tower.cash = 0
check("uang kurang", Build.addFloor(tower), "money")
tower.cash = 500_000_000
Build.addFloor(tower)
check("bangun lantai 4", Build.addFloor(tower), "ok")
check("maksimal 4 lantai", Build.addFloor(tower), "max")
check("kamar jadi 16", #tower.buildings[1].rooms, 16)
check("nilai bangunan = total biaya lantai", Level.buildingValue(tower), 121_875_000)
check("penghuni bisa di lantai 4", Tenant.accept(tower, candidate(tower), "4-4"), "ok")

-- Level
local up = fresh()
Level.addXp(up, 80)
check("naik level", up.level, 2)
check("xp sisa", up.xp, 0)
up.level, up.xp = 7, 0
Level.addXp(up, 100_000)
check("tertahan syarat lantai", up.level, 7)

-- Tutup buku: pertama di hari ke-20, berikutnya 30 hari
local close = fresh()
Tenant.accept(close, candidate(close), "1-1")
close.daysSinceClose = 19
check("belum waktunya", Economy.closeDue(close), false)
close.daysSinceClose = 20
check("tutup buku pertama", Economy.closeDue(close), true)
close.monthIncome = 400_000
local report = Economy.close(close)
check("listrik & air", report.utility, 90_000)
check("perawatan", report.maintenance, 150_000)
check("total", report.total, 240_000)
check("laba", report.profit, 160_000)
check("kas dipotong", close.cash, 20_000_000 - 240_000)
check("reset hitungan", close.daysSinceClose, 0)
check("reset pemasukan", close.monthIncome, 0)
close.daysSinceClose = 20
check("bulan kedua 30 hari", Economy.closeDue(close), false)
close.cash, close.daysSinceClose = 0, 30
Economy.close(close)
check("bulan minus dihitung", close.negativeMonths, 1)

-- Sewa naik melewati budget: pindah saat tutup buku
local pricey = fresh()
local tight = candidate(pricey)
tight.budget = 400_000
Tenant.accept(pricey, tight, "1-1")
Build.upgrade(pricey, "1-1", "kasur")
Economy.close(pricey)
check("tidak sanggup, pindah", pricey.buildings[1].rooms[1].tenantId, nil)

-- Satu bulan penuh dengan angka acak: tanpa error / NaN
local sim = fresh()
math.randomseed(7)
for n = 1, 4 do
	Tenant.accept(sim, candidate(sim), `1-{n}`)
end
for _ = 1, 360 do
	Economy.tickDay(sim, 5, math.random)
	Economy.collectBox(sim)
	if Economy.closeDue(sim) then
		Economy.close(sim)
	end
end
check("kas bukan NaN", sim.cash == sim.cash, true)
check("level naik dalam setahun", sim.level > 3, true)

-- Staf
local crew = fresh()
local resident = candidate(crew)
Tenant.accept(crew, resident, "1-1")
check("wifi butuh Lv2", Staff.hire(crew, "wifi"), "level")
crew.level = 9
check("sewa wifi", Staff.hire(crew, "wifi"), "ok")
check("biaya pasang wifi", crew.cash, 18_000_000)
check("wifi menaikkan mood", crew.tenants[resident.id].mood, 80)
check("tidak dobel", Staff.hire(crew, "wifi"), "owned")
check("staf palsu", Staff.hire(crew, "dukun"), "invalid")
check("satpam tanpa biaya pasang", Staff.hire(crew, "satpam"), "ok")
check("penghuni baru dapat bonus", Staff.moodBonus(crew), 15)
local newcomer = candidate(crew)
Tenant.accept(crew, newcomer, "1-2")
check("mood awal + bonus", crew.tenants[newcomer.id].mood, 85)
check("gaji per bulan", Staff.salaries(crew), 3_300_000)
check("berhentikan satpam", Staff.fire(crew, "satpam"), "ok")
check("mood turun lagi", crew.tenants[newcomer.id].mood, 80)
check("tidak punya", Staff.fire(crew, "satpam"), "invalid")
local salaryReport = Economy.close(crew)
check("gaji dipotong saat tutup buku", salaryReport.salaries, 300_000)
check(
	"total termasuk gaji",
	salaryReport.total,
	salaryReport.utility + salaryReport.maintenance + 300_000
)

-- Penjaga kos: sewa ditagih otomatis
local guarded = fresh()
Tenant.accept(guarded, candidate(guarded), "1-1")
guarded.level = 7
Staff.hire(guarded, "penjaga")
Economy.tickDay(guarded, 5, always(0.99))
check("kotak langsung kosong", guarded.rentBox, 0)
check("uang masuk kas", guarded.cash, 20_000_000 + 13_333)

-- Brosur
local ad = fresh()
check("pasang brosur", Staff.buyAd(ad), "ok")
check("biaya brosur", ad.cash, 19_800_000)
check("aktif 7 hari", ad.adDays, 7)
check("masih aktif", Staff.buyAd(ad), "owned")
Economy.tickDay(ad, 5, always(0.99))
check("berkurang tiap hari", ad.adDays, 6)

-- Pinjaman bank: plafon 6x pemasukan bulanan rata-rata
local bank = fresh()
check("belum ada riwayat", Loan.take(bank, "bank"), "limit")
bank.closes, bank.stats.totalEarned, bank.monthIncome = 2, 4_500_000, 500_000
check("plafon", Loan.bankLimit(bank), 12_000_000)
check("pinjam bank", Loan.take(bank, "bank"), "ok")
check("uang cair", bank.cash, 32_000_000)
check("satu pinjaman per jenis", Loan.take(bank, "bank"), "active")
check("cicilan pokok + bunga 2%", Loan.installment(bank.loans[1]), 1_240_000)
check("utang mengurangi aset", Level.assets(bank), 20_000_000 + 15_000_000)
check("jenis palsu", Loan.take(bank, "rentenir"), "invalid")
local loanReport = Economy.close(bank)
check("cicilan dipotong", loanReport.installments, 1_240_000)
check("sisa tenor", bank.loans[1].monthsLeft, 11)
for _ = 1, 11 do
	Economy.close(bank)
end
check("lunas setelah 12 bulan", #bank.loans, 0)

-- Pinjol: cair instan, telat bayar = teror (reputasi turun)
local online = fresh()
check("pinjol tanpa riwayat", Loan.take(online, "pinjol"), "ok")
check("pinjol cair", online.cash, 25_000_000)
check("cicilan pinjol 8%", Loan.installment(online.loans[1]), 2_066_667)
local safe = Economy.close(online)
check("bayar lancar tanpa teror", safe.terror, false)
online.cash = 0
local scary = Economy.close(online)
check("telat = teror", scary.terror, true)
check("reputasi -5", online.reputation, 45)

-- Lahan & usaha
local land = fresh()
land.cash = 200_000_000
check("lahan butuh Lv10", Business.buyLand(land), "level")
check("usaha butuh Lv10", Business.build(land, "angkringan"), "level")
land.level = 10
check("belum punya lahan", Business.build(land, "angkringan"), "land")
check("beli lahan", Business.buyLand(land), "ok")
check("harga lahan", land.cash, 190_000_000)
check("bangun angkringan", Business.build(land, "angkringan"), "ok")
check("modal dipotong", land.cash, 178_000_000)
check("satu per jenis", Business.build(land, "angkringan"), "owned")
check("usaha palsu", Business.build(land, "tambang"), "invalid")
check("petak sudah terpakai", Business.build(land, "parkir"), "land")
check("selesai 11 hari", land.businesses[1].readyDay, 11)
check("belum jadi, belum ada pemasukan", Business.dailyIncome(land, 5), 0)
check("belum bisa upgrade", Business.upgrade(land, "angkringan"), "building")
check("belum ada perawatan", Business.upkeep(land), 0)
land.daysPlayed = 11
check(
	"pemasukan harian",
	Business.dailyIncome(land, 5),
	math.floor(Formulas.businessIncome("angkringan", 1, 0, 50, 1, "denpasar") / 30 + 0.5)
)
check("perawatan setelah jadi", Business.upkeep(land), 250_000)
check(
	"aset = kas + lantai + lahan + modal",
	Level.assets(land),
	178_000_000 + 15_000_000 + 10_000_000 + 12_000_000
)
check("upgrade usaha", Business.upgrade(land, "angkringan"), "ok")
check("biaya upgrade 0,6 x modal x level", land.cash, 178_000_000 - 7_200_000)
check("upgrade masuk aset", Level.assets(land), 215_000_000 - 0)
land.businesses[1].level = 5
check("usaha maksimal", Business.upgrade(land, "angkringan"), "max")
land.cash = 0
check("uang kurang beli lahan", Business.buyLand(land), "money")
land.cash = 500_000_000
for _ = 1, 5 do
	Business.buyLand(land)
end
check("maksimal 6 petak", Business.buyLand(land), "max")
local canggu = fresh()
canggu.district, canggu.level, canggu.cash = "canggu", 10, 100_000_000
Business.buyLand(canggu)
check("lahan Canggu 1,5x", canggu.cash, 85_000_000)

-- Pemasukan usaha masuk kotak, perawatan masuk tutup buku
local shop = fresh()
shop.level, shop.cash = 10, 100_000_000
Business.buyLand(shop)
Business.build(shop, "fotokopi")
shop.daysPlayed = 20
local expected = Business.dailyIncome(shop, 5)
Economy.tickDay(shop, 5, always(0.99))
check("masuk kotak sewa", shop.rentBox, expected)
check("perawatan usaha ditagih", Economy.close(shop).maintenance, 150_000 + 450_000)

-- Musim & permintaan
check("laundry ramai musim hujan", Formulas.businessSeason("laundry", 1), 1.25)
check("laundry biasa", Formulas.businessSeason("laundry", 5), 1)
check("canggu sepi di luar musim turis", Formulas.demand("canggu", 2), 0.7)
check("canggu musim turis", Formulas.demand("canggu", 7), 1)
check("denpasar tetap", Formulas.demand("denpasar", 2), 1)

-- Data event
local ids, random, perDistrict = {}, 0, {}
for _, event in Event.list do
	check(`{event.id}: id unik`, ids[event.id], nil)
	ids[event.id] = true
	check(`{event.id}: 2-3 pilihan`, #event.choices >= 2 and #event.choices <= 3, true)
	local free = false
	for _, choice in event.choices do
		free = free or ((choice.effects.cash or 0) >= 0 and not choice.effects.buyLand)
	end
	check(`{event.id}: ada pilihan tanpa biaya`, free, true)
	local words = string.lower(`{event.title} {event.text}`)
	check(`{event.id}: tidak menyentuh pura`, words:find("%f[%a]pura%f[%A]"), nil)
	if event.weight > 0 then
		random += 1
		if event.requires.district then
			perDistrict[event.requires.district] = true
		end
	end
end
for _, event in Event.list do
	for _, choice in event.choices do
		if choice.followUp then
			check(`{event.id}: lanjutan ada`, ids[choice.followUp.id], true)
		end
	end
end
check("20 event acak", random, 20)
for _, district in { "denpasar", "kuta", "canggu", "ubud", "jimbaran" } do
	check(`event khas {district}`, perDistrict[district], true)
end

-- Syarat muncul
local function has(data, month, id)
	for _, entry in Event.pool(data, month, {}) do
		if entry.event.id == id then
			return true
		end
	end
	return false
end
local town = fresh()
check("tanpa penghuni tidak ada ultah", has(town, 5, "ultah"), false)
local friend = candidate(town)
Tenant.accept(town, friend, "1-1")
check("ada penghuni", has(town, 5, "ultah"), true)
check("monyet hanya Ubud", has(town, 5, "monyet_sandal"), false)
check("banjir hanya musim hujan", has(town, 5, "banjir"), false)
check("banjir di bulan 1", has(town, 1, "banjir"), true)
check("makelar butuh Lv10", has(town, 5, "makelar_tanah"), false)
check("maling tanpa satpam", has(town, 5, "maling_motor"), true)
town.staff.satpam = true
check("satpam mencegah maling", has(town, 5, "maling_motor"), false)
local cooled = Event.pool(town, 5, { ultah = town.daysPlayed + 3 })
check(
	"cooldown",
	(function()
		for _, entry in cooled do
			if entry.event.id == "ultah" then
				return true
			end
		end
		return false
	end)(),
	false
)
local picked = Event.roll(town, 5, {}, always(0))
check("undian menghasilkan kartu", picked ~= nil and ids[picked.id], true)

-- Menjawab
local party = { id = "ultah", roomId = "1-1" }
check("pilihan palsu", Event.resolve(town, party, 9, always(0)), "invalid")
check("pilihan pecahan", Event.resolve(town, party, 1.5, always(0)), "invalid")
check("event palsu", Event.resolve(town, { id = "x" }, 1, always(0)), "invalid")
local before, xpBefore = town.cash, town.xp
check("beli kue", Event.resolve(town, party, 1, always(0)), "ok")
check("biaya kue", town.cash, before - 100_000)
check("keakraban naik", town.tenants[friend.id].closeness, 20)
check("xp event", town.xp, xpBefore + 10)
town.cash = 0
check("uang kurang", Event.resolve(town, party, 1, always(0)), "money")
check("opsi gratis tetap bisa", Event.resolve(town, party, 2, always(0)), "ok")
town.cash = 10_000_000
local _, none = Event.resolve(town, { id = "bocor_atap" }, 2, always(0.99))
check("tanpa lanjutan", none, nil)
local _, worse = Event.resolve(town, { id = "bocor_atap" }, 2, always(0))
check("atap makin parah", worse, "atap_parah")

-- Pungli: menolak bisa menutup usaha 3 hari
local extort = fresh()
extort.level, extort.cash = 10, 100_000_000
Business.buyLand(extort)
Business.build(extort, "parkir")
extort.daysPlayed = 20
Event.resolve(extort, { id = "pungli" }, 2, always(0))
check("usaha tutup 3 hari", extort.businesses[1].readyDay, 23)

-- Makelar: diskon 20%
local broker = fresh()
broker.level, broker.cash = 10, 100_000_000
check("beli lewat makelar", Event.resolve(broker, { id = "makelar_tanah" }, 1, always(0)), "ok")
check("diskon 20%", broker.cash, 92_000_000)
check("dapat petak", broker.landSlots, 1)

-- Chat
local talk = fresh()
local buddy = candidate(talk)
Tenant.accept(talk, buddy, "1-1")
local chatXp = talk.xp
check("ngobrol", Tenant.chat(talk, "1-1"), "ok")
check("keakraban +5", talk.tenants[buddy.id].closeness, 5)
check("xp chat", talk.xp, chatXp + 2)
check("sekali sehari", Tenant.chat(talk, "1-1"), "wait")
check("kamar kosong", Tenant.chat(talk, "1-2"), "invalid")

-- Sita aset: minus 3 bulan berturut-turut
local broke = fresh()
broke.level, broke.cash = 12, 100_000_000
Build.addFloor(broke)
Business.buyLand(broke)
Business.build(broke, "angkringan")
Tenant.accept(broke, candidate(broke), "2-1")
broke.cash = -100_000_000
check("bulan 1 belum disita", Economy.close(broke).seized, nil)
check("bulan 2 belum disita", Economy.close(broke).seized, nil)
local debt = broke.cash
local third = Economy.close(broke)
check("aset termurah disita (angkringan)", third.seized, "Angkringan")
check("usaha hilang", #broke.businesses, 0)
check("hutang berkurang senilai aset", broke.cash, debt - third.total + 12_000_000)
check("hitungan diulang", broke.negativeMonths, 0)
for _ = 1, 3 do
	third = Economy.close(broke)
end
check("lalu lantai teratas", third.seized, "Lantai 2")
check("tinggal 1 lantai", broke.buildings[1].floors, 1)
check("kamar lantai 2 hilang", #broke.buildings[1].rooms, 4)
check("penghuninya pindah", next(broke.tenants), nil)
for _ = 1, 3 do
	third = Economy.close(broke)
end
check("lantai 1 tidak pernah hilang", broke.buildings[1].floors, 1)
check("tidak ada lagi yang disita", third.seized, nil)

-- Kedatangan calon
local door = fresh()
local wait, nobody = Tenant.arrive(door, 3, 0, 5, always(0))
check("hitung mundur", wait, 2)
check("belum datang", nobody, nil)
local nextWait, someone = Tenant.arrive(door, 1, 0, 5, always(0))
check("calon datang", someone ~= nil, true)
check("hitungan baru 1-3 hari", nextWait, 1)
check("daftar penuh", select(2, Tenant.arrive(door, 1, 3, 5, always(0))), nil)
door.adDays = 3
check("brosur 2x lebih cepat", (Tenant.arrive(door, 3, 0, 5, always(0))), 1)
door.adDays, door.district = 0, "canggu"
check("canggu sepi 0,7x", math.abs(Tenant.arrive(door, 3, 0, 2, always(0)) - 2.3) < 0.001, true)

-- Usir: terbuka setelah lebih dari 2 kali nunggak
local rude = fresh()
local slacker = candidate(rude, nil, "Pelupa")
Tenant.accept(rude, slacker, "1-1")
check("belum pernah nunggak", Tenant.evict(rude, "1-1"), "locked")
for day = 1, 2 do
	Economy.tickDay(rude, 5, always(0))
	Tenant.collectDebt(rude, "1-1", "halus", 0)
	check(`nunggak {day} kali tercatat`, rude.tenants[slacker.id].missed, day)
end
check("2 kali masih terkunci", Tenant.evict(rude, "1-1"), "locked")
Economy.tickDay(rude, 5, always(0))
check("hitungan tidak hilang setelah ditagih", rude.tenants[slacker.id].missed, 3)
local reputation, cash = rude.reputation, rude.cash
check("3 kali boleh diusir", Tenant.evict(rude, "1-1"), "ok")
check("kamar kosong", rude.buildings[1].rooms[1].tenantId, nil)
check("data penghuni hilang", next(rude.tenants), nil)
check("reputasi -5", rude.reputation, reputation - 5)
check("hutang hangus", rude.cash, cash)
check("kamar kosong tidak bisa diusir", Tenant.evict(rude, "1-1"), "invalid")
check("kamar palsu", Tenant.evict(rude, "9-9"), "invalid")

-- Paspor Dewata
local Passport = require("../src/shared/Rules/Passport")
local traveler = fresh()
local startCash = traveler.cash
check("jauh dari landmark", #Passport.visit(traveler, 0, 0, 5), 0)
local got = Passport.visit(traveler, 150, -190, 5)
check("stempel monumen", got[1], "monumen")
check("hadiah uang", traveler.cash, startCash + 500_000)
check("hadiah XP", traveler.xp, 15)
check("kunjungan kedua tanpa hadiah", #Passport.visit(traveler, 150, -190, 5), 0)
check("pura distempel dari luar tembok", Passport.visit(traveler, -900, 5, 5)[1], "pura_karang")
check("di luar 30 stud", #Passport.visit(traveler, -900, -700, 5), 0)
check("sawah biasa saja di bulan 5", #Passport.visit(traveler, 280, -650, 5), 1)
check("stempel panen bulan 4", Passport.visit(traveler, 280, -650, 4)[1], "panen")
check("panen sekali saja", #Passport.visit(traveler, 280, -650, 9), 0)
check("jumlah", Passport.count(traveler), 4)
check("belum lengkap", Passport.complete(traveler), false)
for index = 1, 6 do
	traveler.passportStamps[`x{index}`] = true
end
check("10 stempel = papan edisi Bali", Passport.complete(traveler), true)

-- Hari raya
check("galungan 10 hari", Formulas.holiday(7, 10), "galungan")
check("galungan selesai", Formulas.holiday(7, 11), nil)
check("pengerupukan sehari sebelum Nyepi", Formulas.holiday(3, 14), "pengerupukan")
check("nyepi", Formulas.holiday(3, 15), "nyepi")
check("galungan calon 0,85x", Formulas.demand("denpasar", 7, 2), 0.85)
check("pengerupukan warung 1,5x", Formulas.businessSeason("warmindo", 3, 14), 1.5)
check("pengerupukan angkringan 1,5x", Formulas.businessSeason("angkringan", 3, 14), 1.5)
check("pengerupukan bukan makanan", Formulas.businessSeason("parkir", 3, 14), 1)

local feast = fresh()
local guest = candidate(feast)
Tenant.accept(feast, guest, "1-1")
local mood = feast.tenants[guest.id].mood
Economy.tickDay(feast, 7, always(0.99), 1)
check("galungan mood +5 di hari pertama", feast.tenants[guest.id].mood, mood + 5)
Economy.tickDay(feast, 7, always(0.99), 2)
check("hari kedua tidak ditambah lagi", feast.tenants[guest.id].mood, mood + 5)
Economy.tickDay(feast, 3, always(0.99), 14)
check("pengerupukan mood +10", feast.tenants[guest.id].mood, mood + 15)
feast.tenants[guest.id].mood = 99
Economy.tickDay(feast, 3, always(0.99), 14)
check("mood maksimal 100", feast.tenants[guest.id].mood, 100)

local shop = fresh()
Tenant.accept(shop, candidate(shop), "1-1")
shop.businesses = { { id = "angkringan", level = 1, readyDay = 0 } }
local normal = Business.dailyIncome(shop, 5, 2)
check("galungan usaha ikut sepi", Business.dailyIncome(shop, 7, 2) < normal, true)

-- Onboarding
local Onboarding = require("../src/shared/Rules/Onboarding")
check("nama dirapikan", Onboarding.validName("  Kos Melati "), "Kos Melati")
check("nama kependekan", Onboarding.validName("  ab "), nil)
check("nama kepanjangan", Onboarding.validName(string.rep("a", 21)), nil)
check("nama berbaris", Onboarding.validName("Kos\nMelati"), nil)
check("teks rusak", Onboarding.validName("\xff\xff\xff"), nil)
check("belum punya penghuni", Onboarding.step(0, 0, 0, 0), "tenant")
check("sewa menunggu diambil", Onboarding.step(0, 1, 0, 5000), "collect")
check("menunggu tutup buku", Onboarding.step(0, 1, 5000, 0), "close")
check("selesai setelah tutup buku", Onboarding.step(1, 0, 0, 0), nil)
local Plots = require("../src/shared/Config/Plots")
local Landmarks = require("../src/shared/Config/Landmarks")
for _, plot in Plots do
	local id = Onboarding.landmarkFor(plot, Landmarks.list)
	check(`{plot.id} dipandu lewat landmark non-pura`, Landmarks.list[id].sacred, nil)
	check(`{plot.id} bukan lewat bandara`, id ~= "bandara", true)
end

-- Tukar, filter, tutup pendaftaran, tagih semua, teman
local board = fresh()
local queue = { candidate(board), candidate(board) }
local firstId, rep = queue[1].id, board.reputation
check("tukar calon", Tenant.swap(board, queue, 1, always(0.3)), "ok")
check("diganti calon lain", queue[1].id ~= firstId, true)
check("tukar -2 reputasi", board.reputation, rep - 2)
check("tukar nomor palsu", Tenant.swap(board, queue, 9, always(0.3)), "invalid")

check("filter mati", Tenant.passes(board, { budget = 1 }), true)
check("filter ganjil ditolak", Tenant.setFilter(board, 55), "invalid")
check("filter 100%", Tenant.setFilter(board, 100), "ok")
local cheapest = Formulas.roomMarketPrice({}, "denpasar")
check("budget kurang disaring", Tenant.passes(board, { budget = cheapest - 1 }), false)
check("budget cukup lolos", Tenant.passes(board, { budget = cheapest }), true)
board.filter = 50
check("filter 50%", Tenant.passes(board, { budget = cheapest / 2 }), true)
board.filter = 0

board.closed = true
check("pendaftaran tutup = tanpa calon", select(2, Tenant.arrive(board, 1, 0, 5, always(0))), nil)
board.closed = false

local owed = fresh()
for n = 1, 2 do
	local who = candidate(owed)
	Tenant.accept(owed, who, `1-{n}`)
	owed.tenants[who.id].debt = 10_000
end
local wallet = owed.cash
check("tagih semua", Tenant.collectAll(owed, "keras", always(0)), "ok")
check("dua hutang masuk", owed.cash, wallet + 20_000)
check("tidak ada hutang lagi", Tenant.collectAll(owed, "keras", always(0)), "invalid")

local pals = fresh()
local buddy = candidate(pals, "Perawat")
Tenant.accept(pals, buddy, "1-1")
pals.tenants[buddy.id].closeness = 60
check("belum cukup akrab", Tenant.friend(pals, 0, always(0.5)), nil)
pals.tenants[buddy.id].closeness = 65
local pal = Tenant.friend(pals, 0, always(0.5))
check("bawa teman sepekerjaan", pal and pal.job, "Perawat")
check("sekali saja", Tenant.friend(pals, 0, always(0.5)), nil)

local old = Schema.template(EconomyConfig)
old.version, old.filter, old.closed, old.likes = 4, nil, nil, nil
local upgraded = Schema.migrate(old)
check("migrasi v5 filter", upgraded.filter, 0)
check("migrasi v5 pendaftaran", upgraded.closed, false)

-- Gelar, syarat level, maksimalkan, upgrade massal
check("gelar awal", Level.title(1), "Anak Kos Naik Pangkat")
check("gelar antara", Level.title(9), "Juragan Gang")
check("gelar 20+", Level.title(35), "Juragan Kota")
check("syarat berikutnya dari Lv1", Level.nextRequirement(1), 8)
check("syarat setelah Lv8", Level.nextRequirement(8), 12)
check("tidak ada syarat lagi", Level.nextRequirement(20), nil)

local fit = fresh()
local bare = Formulas.facilityCost
local expected = 0
for _, facility in { "kasur", "lemari", "meja" } do
	for level = 1, EconomyConfig.maxFacilityLevel do
		expected += bare(facility, level)
	end
end
check("biaya maksimalkan Lv1", Build.maxCost(fit, "1-1"), expected)
fit.cash = expected - 1
check("uang kurang, tidak ada yang berubah", Build.maximize(fit, "1-1"), "money")
check("kamar tetap kosong", fit.buildings[1].rooms[1].facilities.kasur, nil)
fit.cash, fit.level = expected, 1
check("maksimalkan kamar", Build.maximize(fit, "1-1"), "ok")
check("kasur mentok", fit.buildings[1].rooms[1].facilities.kasur, EconomyConfig.maxFacilityLevel)
check("uang pas habis", fit.cash, 0)
check("kamar palsu", Build.maximize(fit, "9-9"), "invalid")

local many = fresh()
check("biaya massal", Build.massCost(many, "kasur"), 4 * bare("kasur", 1))
check("upgrade massal", Build.massUpgrade(many, "kasur"), "ok")
check("semua kamar naik", many.buildings[1].rooms[4].facilities.kasur, 1)
check("massal fasilitas terkunci", Build.massUpgrade(many, "ac"), "level")
check("massal fasilitas palsu", Build.massUpgrade(many, "kolam"), "invalid")

-- Like kos tetangga
local Social = require("../src/shared/Rules/Social")
local fan, host = fresh(), fresh()
check("like pertama", Social.like(fan, "42", host, 100), "ok")
check("reputasi tuan rumah +1", host.reputation, EconomyConfig.startReputation + 1)
check("reputasi pemberi tetap", fan.reputation, EconomyConfig.startReputation)
check("sekali per hari", Social.like(fan, "42", host, 100), "liked")
check("besok boleh lagi", Social.like(fan, "42", host, 101), "ok")
host.reputation = 100
Social.like(fan, "43", host, 101)
check("reputasi maksimal 100", host.reputation, 100)

-- Gelembung mood
check("senang", Tenant.face(70), "😊")
check("biasa", Tenant.face(30), "😐")
check("kesal", Tenant.face(29), "😠")

-- Progres offline: maks 8 jam, efisiensi 50%, tanpa hukuman
do
	local Offline = require("../src/shared/Rules/Offline")
	local HOUR = 3600
	local now = 1_000_000
	local function rented(away: number, mood: number?)
		local data = fresh()
		check("offline: terima penghuni", Tenant.accept(data, candidate(data), "1-1"), "ok")
		data.tenants[data.buildings[1].rooms[1].tenantId].mood = mood or 70
		data.lastOnline = now - away
		return data
	end

	local newcomer = fresh()
	check("offline: pemain baru tidak dapat apa-apa", Offline.settle(newcomer, now, 1), nil)
	check("offline: waktu terakhir tetap dicatat", newcomer.lastOnline, now)
	local homeless = rented(HOUR)
	homeless.district = nil
	check("offline: belum punya kawasan", Offline.settle(homeless, now, 1), nil)
	check("offline: pergi sebentar diabaikan", Offline.settle(rented(299), now, 1), nil)

	local data = rented(HOUR)
	local cash, played, earnedBefore = data.cash, data.daysPlayed, data.stats.totalEarned
	local box, income, close = data.rentBox, data.monthIncome, data.daysSinceClose
	data.adDays = 500
	local report = Offline.settle(data, now, 1) :: any
	local daily = Formulas.dailyRent(400_000, Formulas.rentSeasonMultiplier("denpasar", 1))
	check("offline: 1 jam = 120 hari sewa", report.income, 120 * daily)
	check("offline: efisiensi 50%", report.earned, math.floor((report.income - report.cost) * 0.5))
	check("offline: ada biaya bulanan", report.cost > 0, true)
	check("offline: uang masuk kas", data.cash, cash + report.earned)
	check("offline: hari bangunan maju", data.daysPlayed, played + 120)
	check("offline: brosur habis berjalan", data.adDays, 380)
	check("offline: kotak sewa tetap", data.rentBox, box)
	check("offline: tutup buku tidak maju", data.daysSinceClose, close)
	-- supaya limit pinjaman bank tidak melonjak
	check("offline: tidak dihitung pemasukan bulanan", data.monthIncome, income)
	check("offline: tidak menaikkan total pendapatan", data.stats.totalEarned, earnedBefore)
	check("offline: tidak dobel", Offline.settle(data, now, 1), nil)

	local long = Offline.settle(rented(8 * HOUR), now, 1) :: any
	local longer = Offline.settle(rented(100 * HOUR), now, 1) :: any
	check("offline: dibatasi 8 jam", longer.earned, long.earned)
	check("offline: lama pergi dilaporkan apa adanya", longer.away, 100 * HOUR)

	local sulking = rented(HOUR, 10)
	local report2 = Offline.settle(sulking, now, 1) :: any
	check("offline: penghuni ngambek tidak bayar", report2.income, 0)
	check(
		"offline: tidak menambah hutang",
		sulking.tenants[sulking.buildings[1].rooms[1].tenantId].debt,
		0
	)
	check("offline: penghuni tidak pergi", next(sulking.tenants) ~= nil, true)

	local broke = fresh()
	broke.staff.satpam = true
	broke.lastOnline = now - 8 * HOUR
	local before = broke.cash
	local report3 = Offline.settle(broke, now, 1) :: any
	check("offline: rugi tidak memotong kas", broke.cash, before)
	check("offline: dapatnya nol", report3.earned, 0)
end
-- Bunyi dipilih dari perubahan State
do
	local Sound = require("../src/shared/Rules/Sound")
	local function state(over: any): any
		local s = {
			cash = 1000,
			rentBox = 500,
			level = 1,
			floors = 1,
			rooms = { { id = "1-1", facilities = {} } },
		}
		for key, value in over or {} do
			s[key] = value
		end
		return s
	end
	local function cues(before: any, after: any): string
		return table.concat(Sound.cues(before, after), ",")
	end
	check("masuk pertama diam", cues(nil, state()), "")
	check("tidak ada perubahan diam", cues(state(), state()), "")
	check("ambil sewa", cues(state(), state({ cash = 1500, rentBox = 0 })), "collect")
	check("bayar", cues(state(), state({ cash = 400 })), "pay")
	check(
		"upgrade menggantikan bunyi bayar",
		cues(state(), state({ cash = 400, rooms = { { id = "1-1", facilities = { kasur = 1 } } } })),
		"upgrade"
	)
	check("lantai baru", cues(state(), state({ cash = 1, floors = 2 })), "upgrade")
	local filled = state({ rooms = { { id = "1-1", facilities = {}, tenant = {} } } })
	check("penghuni masuk", cues(state(), filled), "tenantIn")
	check("penghuni keluar", cues(filled, state()), "tenantOut")
	check("naik level", cues(state(), state({ level = 2 })), "levelUp")
	check("kartu baru", cues(state(), state({ event = { id = "a" } })), "card")
	check(
		"kartu sama diam",
		cues(state({ event = { id = "a" } }), state({ event = { id = "a" } })),
		""
	)
	check("stempel", cues(state(), state({ stamps = { "x" } })), "stamp")
	check(
		"tutup buku untung",
		cues(state(), state({ cash = 10, report = { profit = 5 } })),
		"profit"
	)
	check("tutup buku rugi", cues(state(), state({ cash = 10, report = { profit = -5 } })), "loss")
end

-- Leaderboard menahan lonjakan > 10x dalam 1 jam
do
	local Board = require("../src/shared/Rules/Leaderboard")
	local score, ref = Board.publish(nil, 30_000_000, 0)
	check("skor pertama diterima", score, 30_000_000)
	score = Board.publish(ref, 100_000_000, 60)
	check("naik wajar diterima", score, 100_000_000)
	score, ref = Board.publish(ref, 900_000_000, 60)
	check("lonjakan ditahan", score, 30_000_000)
	score = Board.publish(ref, 900_000_000, 3601)
	check("lewat satu jam diterima", score, 900_000_000)
	score = Board.publish(nil, -5, 0)
	check("aset minus jadi nol", score, 0)
	local _, small = Board.publish(nil, 0, 0)
	check("modal awal bukan lonjakan", (Board.publish(small, 150_000_000, 60)), 150_000_000)
end

print(`{passed} lulus, {failed} gagal`)
assert(failed == 0, "test gagal")
