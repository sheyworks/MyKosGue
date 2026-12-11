-- Jalankan: lune run tests/server
local Formulas = require("../src/shared/Formulas")
local Net = require("../src/shared/Net")
local Plots = require("../src/shared/Config/Plots")
local PlotAssign = require("../src/server/PlotAssign")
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

-- Profil baru
local Economy = require("../src/shared/Config/Economy")
local a, b = Schema.template(Economy), Schema.template(Economy)
check("kas awal", a.cash, 20_000_000)
check("reputasi awal", a.reputation, 50)
check("4 kamar", #a.buildings[1].rooms, 4)
check("id kamar", a.buildings[1].rooms[4].id, "1-4")
check("belum pilih kawasan", a.district, nil)
a.buildings[1].rooms[1].facilities.kasur = 1
check("template tidak berbagi tabel", b.buildings[1].rooms[1].facilities.kasur, nil)

-- Migrasi
local steps = {
	[1] = function(data)
		data.baru = data.lama
		data.lama = nil
	end,
}
local old = { version = 1, lama = 7 }
local new = Schema.migrate(old, steps, 2)
check("versi naik", new and new.version, 2)
check("field pindah", new and new.baru, 7)
check("data asli utuh", old.lama, 7)
check("versi sama", (Schema.migrate({ version = 2 }, {}, 2) :: any).version, 2)
check("versi lebih baru ditolak", Schema.migrate({ version = 99 }), nil)
check("migrasi hilang ditolak", Schema.migrate({ version = 1 }, {}, 2), nil)
local v5 = Schema.template(Economy) :: any
v5.version, v5.musicOff, v5.board = 5, nil, nil
local v6 = Schema.migrate(v5) :: any
check("v5 naik: musik menyala", v6.musicOff, false)
check("v5 naik: acuan leaderboard kosong", type(v6.board), "table")
check(
	"migrasi error ditolak",
	Schema.migrate(old, {
		[1] = function(data)
			data.lama = nil
			error("rusak")
		end,
	}, 2),
	nil
)
check("data asli utuh setelah error", old.lama, 7)

-- Plot
check("plot pertama", PlotAssign.pick(Plots, {}, "kuta", false), "kuta_1")
check("plot kedua", PlotAssign.pick(Plots, { kuta_1 = true }, "kuta", false), "kuta_2")
local full = { kuta_1 = true, kuta_2 = true }
check("kawasan penuh", PlotAssign.pick(Plots, full, "kuta", false), nil)
local fallback = PlotAssign.pick(Plots, full, "kuta", true)
check("cadangan diberikan", fallback ~= nil and not (full :: any)[fallback], true)

-- Validasi argumen remote
local spec = { "string", "boolean" }
check("argumen benar", Net.validate(spec, "kuta", false), true)
check("tipe salah", Net.validate(spec, 5, false), false)
check("kurang argumen", Net.validate(spec, "kuta"), false)
check("kelebihan argumen", Net.validate(spec, "kuta", false, 1), false)
check("NaN ditolak", Net.validate({ "number" }, 0 / 0), false)
check("inf ditolak", Net.validate({ "number" }, math.huge), false)
check("string raksasa ditolak", Net.validate({ "string" }, string.rep("a", 1000)), false)

-- Rate limit 10/detik
local bucket = {}
local allowed = 0
for _ = 1, 25 do
	if Net.allow(bucket, 100) then
		allowed += 1
	end
end
check("burst dibatasi", allowed, 10)
check("pulih setelah 0,5 detik", Net.allow(bucket, 100.5), true)

-- Kalender bersama: 1 hari = 30 detik, 1 bulan = 30 hari
local start = Formulas.gameDate(0)
check("hari 1", start.day, 1)
check("bulan 1", start.month, 1)
check("hari 2", Formulas.gameDate(30).day, 2)
check("bulan 2", Formulas.gameDate(30 * 30).month, 2)
check("tahun berputar", Formulas.gameDate(30 * 30 * 12).month, 1)
check("bulan 1 hujan", start.rainy, true)
check("bulan 5 kering", Formulas.gameDate(30 * 30 * 4).rainy, false)
check("nyepi", Formulas.gameDate((2 * 30 + 14) * 30).nyepi, true)
check("bukan nyepi", Formulas.gameDate(2 * 30 * 30).nyepi, false)

print(`{passed} lulus, {failed} gagal`)
assert(failed == 0, "test gagal")
