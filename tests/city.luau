-- Jalankan: lune run tests/city
local City = require("../src/shared/Config/City")
local Landmarks = require("../src/shared/Config/Landmarks")
local Plots = require("../src/shared/Config/Plots")
local Travel = require("../src/shared/Rules/Travel")
local CityLayout = require("../src/server/CityLayout")

local passed, failed = 0, 0
local function check(name: string, actual: any, expected: any)
	if actual == expected then
		passed += 1
	else
		failed += 1
		print(`GAGAL {name}: dapat {actual}, harusnya {expected}`)
	end
end

local function overlap(a, b): boolean
	return math.abs(a.x - b.x) * 2 < a.w + b.w and math.abs(a.z - b.z) * 2 < a.d + b.d
end

local roads = Travel.roadRects()
local plots = {}
for _, plot in Plots do
	local rect = { x = plot.x, z = plot.z, w = 128, d = 128 }
	table.insert(plots, rect)
	for index, road in roads do
		check(`{plot.id} tidak ditabrak jalan {index}`, overlap(rect, road), false)
	end
	check(`{plot.id} ada jalan di depannya`, Travel.onRoad(plot.x, plot.z + 80), true)
end

-- Landmark: lengkap, di dalam peta, tidak menimpa plot / jalan / landmark lain
local footprints = {}
for id, landmark in Landmarks.list do
	local rect = { x = landmark.x, z = landmark.z, w = landmark.w, d = landmark.d }
	check(`{id} di dalam peta x`, math.abs(rect.x) + rect.w / 2 <= 1024, true)
	check(`{id} di dalam peta z`, math.abs(rect.z) + rect.d / 2 <= 1024, true)
	for _, plot in plots do
		check(`{id} di luar plot`, overlap(rect, plot), false)
	end
	for _, road in roads do
		check(`{id} di luar jalan`, overlap(rect, road), false)
	end
	for other, otherRect in footprints do
		check(`{id} tidak menimpa {other}`, overlap(rect, otherRect), false)
	end
	footprints[id] = rect
end

-- Skuter antar-kawasan bertetangga <= 25 detik
for _, link in City.links do
	local length = 0
	for index = 2, #link.points do
		local a, b = link.points[index - 1], link.points[index]
		check(`{link.from}-{link.to} lurus`, a[1] == b[1] or a[2] == b[2], true)
		length += math.abs(b[1] - a[1]) + math.abs(b[2] - a[2])
	end
	check(`{link.from}-{link.to} <= 25 detik`, length / City.scooterSpeed <= 25, true)
end

-- Halte: 5 kawasan + bandara + monumen, di tepi jalan tapi tidak di aspal
check("7 halte", #City.stops, 7)
for _, stop in City.stops do
	check(`halte {stop.id} di luar aspal`, Travel.onRoad(stop.x, stop.z), false)
	check(`halte {stop.id} dekat jalan`, Travel.onRoad(stop.x, stop.z, 24), true)
	check(`halte {stop.id} terdeteksi`, Travel.nearStop(stop.x + 5, stop.z), stop.id)
	for _, plot in plots do
		check(
			`halte {stop.id} di luar plot`,
			overlap({ x = stop.x, z = stop.z, w = 8, d = 8 }, plot),
			false
		)
	end
end
check("jauh dari halte", Travel.nearStop(500, 100), nil)

-- Skuter
check("di jalan boleh", Travel.canRide(0, -300, false), "ok")
check("di luar jalan", Travel.canRide(400, 100, false), "road")
check("Nyepi tidak boleh", Travel.canRide(0, -300, true), "nyepi")
local pura = Landmarks.list.pura_karang
check("area pura", Travel.inSacred(pura.x, pura.z), true)
check("halaman luar pura", Travel.inSacred(pura.x, pura.z + pura.d / 2 + 20), true)
check("pantai bukan area pura", Travel.inSacred(Landmarks.list.pantai_kuta.x, 630), false)

-- Greybox
local groups = CityLayout.build(City.stops, Landmarks.list, Travel.roadRects())
local parts, byLandmark = 0, {}
for _, group in groups do
	parts += #group.parts
	if group.landmark then
		byLandmark[group.landmark] = group
	end
end
check("hemat part", parts < 2500, true)
for id, landmark in Landmarks.list do
	local group = byLandmark[id]
	check(`{id} punya model`, group ~= nil, true)
	if group then
		check(`{id} NoBuild kalau sakral/sawah`, group.noBuild == true, landmark.noBuild == true)
		for _, part in group.parts do
			check(
				`{id}: {part.name} di dalam tapak`,
				math.abs(part.pos[1] - landmark.x) + part.size[1] / 2 <= landmark.w / 2 + 0.01
					and math.abs(part.pos[3] - landmark.z) + part.size[3] / 2
						<= landmark.d / 2 + 0.01,
				true
			)
		end
	end
end
check("monumen selalu tampak", byLandmark.monumen.persistent, true)
check("garuda selalu tampak", byLandmark.garuda_bukit.persistent, true)

-- Pura tertutup rapat: dari luar tidak ada celah di dinding keliling
for _, id in { "pura_karang", "pura_danau" } do
	local landmark = Landmarks.list[id]
	local walls = {}
	for _, part in byLandmark[id].parts do
		if part.name == "TembokPura" then
			table.insert(walls, part)
			check(`{id} tembok tidak bisa dilompati`, part.size[2] >= 10, true)
		end
	end
	local function solid(x, z): boolean
		for _, part in walls do
			if
				math.abs(part.pos[1] - x) <= part.size[1] / 2
				and math.abs(part.pos[3] - z) <= part.size[3] / 2
			then
				return true
			end
		end
		return false
	end
	local half = landmark.w / 2 - 4
	for offset = -half, half, 2 do
		check(
			`{id} tembok utara-selatan`,
			solid(landmark.x + offset, landmark.z - half)
				and solid(landmark.x + offset, landmark.z + half),
			true
		)
		check(
			`{id} tembok barat-timur`,
			solid(landmark.x - half, landmark.z + offset)
				and solid(landmark.x + half, landmark.z + offset),
			true
		)
	end
end

local penjor = CityLayout.penjor(roads, Plots, Landmarks.list)
check("penjor cukup banyak", #penjor.parts > 60, true)
for _, piece in penjor.parts do
	if piece.name == "Bambu" then
		local x, z = piece.pos[1], piece.pos[3]
		check("penjor tidak di tengah jalan", Travel.onRoad(x, z), false)
		for _, plot in plots do
			check(
				"penjor tidak di dalam plot",
				overlap(plot, { x = x, z = z, w = 1, d = 1 }),
				false
			)
		end
		check("penjor tidak di area pura", Travel.inSacred(x, z), false)
	end
end

-- Landmark berisi, tapi tetap ringan
for id, group in byLandmark do
	check(`{id} tidak polos`, #group.parts >= 35, true)
	check(`{id} hemat`, #group.parts <= 300, true)
	for _, part in group.parts do
		check(
			`{id} bentuk dikenal`,
			part.shape == nil or part.shape == "Ball" or part.shape == "Cylinder",
			true
		)
	end
end
local function count(id: string, name: string): number
	local total = 0
	for _, part in byLandmark[id].parts do
		if part.name == name then
			total += 1
		end
	end
	return total
end
check("meru pura berundak ganjil", count("pura_karang", "Ijuk") % 2, 1)
check("meru pura danau ganjil", count("pura_danau", "Ijuk") % 2, 1)
check("sawah punya padi", count("sawah_subak", "Padi") >= 20, true)

-- Pasar & bandara bisa dimasuki: lorong dari depan tidak terhalang
local function blockedAt(id: string, x: number, z: number): boolean
	for _, part in byLandmark[id].parts do
		local bottom, top = part.pos[2] - part.size[2] / 2, part.pos[2] + part.size[2] / 2
		if
			part.collide
			and math.abs(x - part.pos[1]) < part.size[1] / 2
			and math.abs(z - part.pos[3]) < part.size[3] / 2
			and bottom < 7
			and top > 2.5
		then
			return true
		end
	end
	return false
end
local pasar, bandara = Landmarks.list.pasar, Landmarks.list.bandara
for z = pasar.z, pasar.z + pasar.d / 2 do
	check("pintu pasar terbuka", blockedAt("pasar", pasar.x, z), false)
end
for z = bandara.z - 24, bandara.z + 6 do
	check("pintu terminal terbuka", blockedAt("bandara", bandara.x - 40, z), false)
end

-- Bale banjar & candi bentar: satu per kawasan, tidak menghalangi apa pun
local dressing = CityLayout.dressing(City.banjar, City.gates)
local function named(name: string): number
	local total = 0
	for _, piece in dressing.parts do
		if piece.name == name then
			total += 1
		end
	end
	return total
end
check("5 bale banjar", named("LantaiBanjar"), 5)
check("5 candi bentar", named("AlasGapura"), 10)
for _, piece in dressing.parts do
	local rect = { x = piece.pos[1], z = piece.pos[3], w = piece.size[1], d = piece.size[3] }
	for _, road in roads do
		check(`{piece.name} tidak menutup jalan`, overlap(rect, road), false)
	end
	for _, plot in plots do
		check(`{piece.name} tidak di dalam plot`, overlap(rect, plot), false)
	end
	for id, landmark in Landmarks.list do
		check(`{piece.name} tidak menimpa {id}`, overlap(rect, landmark), false)
	end
end

-- Mode Kota: area kawasan dan pin landmark tidak saling menimpa
local MapLayout = require("../src/shared/Rules/MapLayout")
local zones = MapLayout.zones(Plots)
check("5 kawasan di peta", #zones, 5)
local pins = MapLayout.pins(Landmarks.list)
check("10 pin landmark", #pins, 10)
check("pin dinomori dari utara", pins[1].id, "pura_danau")
local marks = {}
for _, zone in zones do
	table.insert(marks, { name = zone.district, x = zone.x, z = zone.z, w = zone.w, d = zone.d })
end
for _, pin in pins do
	local size = MapLayout.pinRadius * 2
	table.insert(marks, { name = pin.id, x = pin.x, z = pin.z, w = size, d = size })
end
for i, a in marks do
	for j = i + 1, #marks do
		check(`peta: {a.name} tidak menimpa {marks[j].name}`, overlap(a, marks[j]), false)
	end
end
for _, plot in Plots do
	for _, zone in zones do
		if zone.district == plot.district then
			check(
				`{plot.id} di dalam area kawasannya`,
				math.abs(plot.x - zone.x) < zone.w / 2,
				true
			)
		end
	end
end
print(`{passed} lulus, {failed} gagal`)
assert(failed == 0, "test gagal")
