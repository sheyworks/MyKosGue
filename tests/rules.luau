-- Jalankan: lune run tests/rules
local Build = require("../src/shared/Rules/Build")
local Economy = require("../src/shared/Rules/Economy")
local EconomyConfig = require("../src/shared/Config/Economy")
local Formulas = require("../src/shared/Formulas")
local Level = require("../src/shared/Rules/Level")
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
check("migrasi ke 2", v2.version, 2)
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

print(`{passed} lulus, {failed} gagal`)
assert(failed == 0, "test gagal")
