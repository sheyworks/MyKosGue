-- Jalankan: lune run tests/formulas
local Formulas = require("../src/shared/Formulas")

local passed, failed = 0, 0
local function check(name: string, actual: any, expected: any)
	if actual == expected then
		passed += 1
	else
		failed += 1
		print(`GAGAL {name}: dapat {actual}, harusnya {expected}`)
	end
end

-- Format uang (contoh dari AGENTS-visual.md)
check("rupiah nol", Formulas.formatRupiah(0), "Rp0")
check("rupiah ribuan", Formulas.formatRupiah(400_000), "Rp400rb")
check("rupiah juta desimal", Formulas.formatRupiah(1_500_000), "Rp1,5 jt")
check("rupiah juta bulat", Formulas.formatRupiah(230_000_000), "Rp230 jt")
check("rupiah miliar", Formulas.formatRupiah(1_150_000_000), "Rp1,15 M")
check("rupiah negatif", Formulas.formatRupiah(-2_000_000), "-Rp2 jt")
check("rupiah naik satuan", Formulas.formatRupiah(999_999), "Rp1 jt")
check("rupiah naik ke miliar", Formulas.formatRupiah(999_999_999), "Rp1 M")

-- XP = 80 × n^1,5
check("xp level 1", Formulas.xpToNext(1), 80)
check("xp level 4", Formulas.xpToNext(4), 640)
check("xp level maks", Formulas.xpToNext(60), 0)
check("xp konstruksi", Formulas.constructionXp(4_500_000), 40)
check("xp konstruksi maks", Formulas.constructionXp(75_000_000), 100)

-- Fasilitas: biaya = dasar × 1,8^(n−1)
check("upgrade kasur 1", Formulas.facilityCost("kasur", 1), 300_000)
check("upgrade kasur 3", Formulas.facilityCost("kasur", 3), 972_000)

-- Lantai: Rp15 jt × 1,5^(lantai−1)
check("lantai 2", Formulas.floorCost(2), 22_500_000)

-- Harga pasar kamar dan pengali kawasan
check("kamar kosong denpasar", Formulas.roomMarketPrice({}, "denpasar"), 400_000)
check("kamar kasur 2 + ac 1", Formulas.roomMarketPrice({ kasur = 2, ac = 1 }, "denpasar"), 600_000)
check("kawasan kuta", Formulas.roomMarketPrice({}, "kuta"), 460_000)
check("kawasan canggu", Formulas.roomMarketPrice({}, "canggu"), 520_000)
check("kawasan ubud", Formulas.roomMarketPrice({}, "ubud"), 440_000)
check("kawasan jimbaran", Formulas.roomMarketPrice({}, "jimbaran"), 380_000)

-- Musim turis: sewa Kuta & Canggu +20% di bulan 6–8 dan 12
check("turis kuta", Formulas.rentSeasonMultiplier("kuta", 7), 1.2)
check("turis canggu desember", Formulas.rentSeasonMultiplier("canggu", 12), 1.2)
check("luar musim kuta", Formulas.rentSeasonMultiplier("kuta", 5), 1)
check("turis denpasar", Formulas.rentSeasonMultiplier("denpasar", 7), 1)

check("sewa harian", Formulas.dailyRent(600_000, 1), 20_000)
check("sewa harian musim", Formulas.dailyRent(600_000, 1.2), 24_000)

-- Usaha: dasar × (0,7 + 0,6 okupansi) × (0,8 + 0,4 reputasi/100) × musim × kawasan
check("usaha netral", Formulas.businessIncome("angkringan", 1, 0.5, 50, 1, "denpasar"), 1_900_000)
check(
	"usaha bonus kawasan",
	Formulas.businessIncome("angkringan", 1, 0.5, 50, 1, "jimbaran"),
	2_375_000
)
check("usaha level 3", Formulas.businessIncome("angkringan", 3, 0.5, 50, 1, "denpasar"), 3_230_000)
check("usaha penuh", Formulas.businessIncome("angkringan", 1, 1, 100, 2, "denpasar"), 5_928_000)
check("upgrade usaha", Formulas.businessUpgradeCost("angkringan", 2), 14_400_000)

-- Biaya tutup buku
check("listrik air", Formulas.utilityCost(3, 1), 350_000)
check("perawatan", Formulas.maintenanceCost(100_000_000, 500_000, "denpasar"), 1_500_000)
check("perawatan jimbaran", Formulas.maintenanceCost(100_000_000, 500_000, "jimbaran"), 1_650_000)

-- Status kamar untuk overlay Mode Denah (PRD)
check("status kosong", Formulas.roomStatus(nil), "Kosong")
check("status lancar", Formulas.roomStatus({ debt = 0, lateDays = 0 }), "Lancar")
check("status telat", Formulas.roomStatus({ debt = 1, lateDays = 7 }), "Telat")
check("status nunggak", Formulas.roomStatus({ debt = 1, lateDays = 8 }), "Nunggak")

print(`{passed} lulus, {failed} gagal`)
assert(failed == 0, "test gagal")
