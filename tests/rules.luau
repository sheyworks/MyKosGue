-- Jalankan: lune run tests/rules
local Build = require("../src/shared/Rules/Build")
local Business = require("../src/shared/Rules/Business")
local Economy = require("../src/shared/Rules/Economy")
local EconomyConfig = require("../src/shared/Config/Economy")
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

print(`{passed} lulus, {failed} gagal`)
assert(failed == 0, "test gagal")
