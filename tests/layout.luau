-- Jalankan: lune run tests/layout
local KosLayout = require("../src/server/KosLayout")
local Plots = require("../src/shared/Config/Plots")

local passed, failed = 0, 0
local function check(name: string, actual: any, expected: any)
	if actual == expected then
		passed += 1
	else
		failed += 1
		print(`GAGAL {name}: dapat {actual}, harusnya {expected}`)
	end
end

local function hasTag(part, tag: string): boolean
	return table.find(part.tags, tag) ~= nil
end

local function tagged(parts, tag: string)
	local found = {}
	for _, part in parts do
		if hasTag(part, tag) then
			table.insert(found, part)
		end
	end
	return found
end

local function overlaps(a, size, pos): boolean
	for i = 1, 3 do
		if math.abs(a.pos[i] - pos[i]) * 2 >= a.size[i] + size[i] - 0.001 then
			return false
		end
	end
	return true
end

for floors = 1, 4 do
	local parts = KosLayout.build(floors)
	check(`{floors} lantai: hitbox`, #tagged(parts, "RoomHitbox"), 4 * floors)
	check(`{floors} lantai: tint`, #tagged(parts, "RoomTint"), 4 * floors)
	check(`{floors} lantai: tag lantai atas`, #tagged(parts, `Floor_{floors}`) > 0, true)
end

local parts = KosLayout.build(1)
check("ada atap", #tagged(parts, "Roof"), 1)
check("atap di atas lantai 1", tagged(parts, "Roof")[1].pos[2] > 14, true)
check("dinding luar bisa dipotong", #tagged(parts, "CutawayWall") >= 4, true)

local hitboxes = tagged(parts, "RoomHitbox")
local seen = {}
for _, box in hitboxes do
	seen[box.roomId] = true
	check(`{box.roomId} lebar`, box.size[1], 18)
	check(`{box.roomId} dalam`, box.size[3], 16)
	check(
		`{box.roomId} di dalam tapak`,
		math.abs(box.pos[1]) + 9 <= 24 and math.abs(box.pos[3]) + 8 <= 20,
		true
	)
	check(`{box.roomId} tidak menghalangi`, box.collide, false)
	for _, other in hitboxes do
		if other ~= box then
			check(`{box.roomId} vs {other.roomId}`, overlaps(box, other.size, other.pos), false)
		end
	end
end
for n = 1, 4 do
	check(`ada kamar 1-{n}`, seen[`1-{n}`], true)
end

-- Karakter (2×4×2, di atas anak tangga 1 stud) bisa jalan dari halaman ke tiap kamar
local function blocked(from, to): string?
	for step = 0, 100 do
		local t = step / 100
		local pos = { from[1] + (to[1] - from[1]) * t, 4, from[2] + (to[2] - from[2]) * t }
		for _, part in parts do
			if part.collide and overlaps(part, { 2, 4, 2 }, pos) then
				return part.name
			end
		end
	end
	return nil
end

check("halaman ke lorong", blocked({ 0, 62 }, { 0, -4 }), nil)
for _, box in hitboxes do
	check(`masuk {box.roomId}`, blocked({ 0, box.pos[3] }, { box.pos[1], box.pos[3] }), nil)
end

-- Bertingkat: tangga, lubang di atasnya, dan kamar lantai atas
local tall = KosLayout.build(4)
local function solidAt(x: number, y: number, z: number, sx: number, sy: number, sz: number): string?
	for _, part in tall do
		if part.collide and overlaps(part, { sx, sy, sz }, { x, y, z }) then
			return part.name
		end
	end
	return nil
end

local steps = {}
for _, part in tall do
	if part.name == "AnakTangga" and hasTag(part, "Floor_1") then
		table.insert(steps, part)
	end
end
table.sort(steps, function(a, b)
	return a.pos[2] < b.pos[2]
end)
check("ada 14 anak tangga per lantai", #steps, 14)
local top = 1.4 -- permukaan lantai 1
for index, part in steps do
	local surface = part.pos[2] + part.size[2] / 2
	check(`anak tangga {index} naik ≤ 1`, surface - top <= 1.001, true)
	top = surface
	-- ruang kepala karakter di atas tiap anak tangga
	check(
		`anak tangga {index} tidak terbentur`,
		solidAt(part.pos[1], surface + 3, part.pos[3], 1, 5, 2),
		nil
	)
end
check("ujung tangga = lantai 2", math.abs(top - 15.4) < 0.001, true)
for floor = 2, 4 do
	local surface = 1.4 + (floor - 1) * 14
	local y = surface + 2.1
	-- dari puncak tangga ke lorong
	for x = 22, 0, -1 do
		check(`L{floor} jalur belakang x={x}`, solidAt(x, y, -14, 2, 4, 2), nil)
	end
	check(`L{floor} ada pijakan di puncak`, solidAt(22, surface - 0.5, -17.25, 1, 0.5, 1), "Lantai")
	check(`L{floor} ada pijakan di lorong`, solidAt(0, surface - 0.5, 0, 1, 0.5, 1), "Lantai")
	check(`L{floor} depan tertutup`, solidAt(0, y, 19.5, 2, 4, 1) ~= nil, true)
	for _, x in { -15, 15 } do
		for _, z in { 12, -4 } do
			for step = 0, 20 do
				check(`L{floor} masuk kamar`, solidAt(x * step / 20, y, z, 2, 4, 2), nil)
			end
		end
	end
end
check("lantai teratas tanpa tangga", solidAt(11, 1.4 + 3 * 14 + 7, -17.25, 1, 1, 1), nil)

-- Petak usaha: 6 petak 24x24, tidak menabrak gedung, gerbang, atau satu sama lain
local plots = {}
for slot = 1, 6 do
	local pad
	for _, part in KosLayout.land(slot, "angkringan", 1, true) do
		check(`petak {slot} di dalam plot`, math.abs(part.pos[1]) + part.size[1] / 2 <= 64, true)
		check(`petak {slot} di dalam plot z`, math.abs(part.pos[3]) + part.size[3] / 2 <= 64, true)
		check(`petak {slot} di luar gedung`, math.abs(part.pos[1]) - part.size[1] / 2 >= 26, true)
		if part.name == "Petak" then
			pad = part
		end
	end
	check(`petak {slot} 24x24`, pad.size[1] == 24 and pad.size[3] == 24, true)
	for _, other in plots do
		check(`petak {slot} tidak bertumpuk`, overlaps(pad, other.size, other.pos), false)
	end
	table.insert(plots, pad)
end
local function countNamed(list, name)
	local n = 0
	for _, part in list do
		if part.name == name then
			n += 1
		end
	end
	return n
end
check("lahan kosong hanya petak", #KosLayout.land(1), 1)
check(
	"sedang dibangun ada perancah",
	countNamed(KosLayout.land(1, "parkir", 1, false), "Perancah"),
	4
)
check("jadi: ada papan", countNamed(KosLayout.land(1, "parkir", 1, true), "PapanUsaha"), 1)
check("jadi: tanpa perancah", countNamed(KosLayout.land(1, "parkir", 1, true), "Perancah"), 0)

-- Perabot (penghuni digambar klien sebagai NPC, lihat tests/npc)
local full = { kasur = 5, lemari = 5, meja = 5, ac = 5, kamarMandi = 5 }
check("kamar kosong tanpa isi", #KosLayout.furnish("1-1", {}), 0)
check("tiap fasilitas muncul", #KosLayout.furnish("1-1", full), 5)
check("penghuni bukan lagi kotak", #(KosLayout.furnish :: any)("1-1", {}, true), 0)
local one = KosLayout.furnish("1-1", { kasur = 1 })[1]
local five = KosLayout.furnish("1-1", { kasur = 5 })[1]
check("level mengubah warna", one.color ~= five.color, true)
check("level mengubah tinggi", five.size[2] > one.size[2], true)

for _, box in hitboxes do
	local items = KosLayout.furnish(box.roomId, full)
	for _, item in items do
		local inside = math.abs(item.pos[1] - box.pos[1]) + item.size[1] / 2 <= 9
			and math.abs(item.pos[3] - box.pos[3]) + item.size[3] / 2 <= 8
		check(`{box.roomId} {item.name} di dalam kamar`, inside, true)
		table.insert(parts, item)
	end
end
for _, box in hitboxes do
	check(
		`masuk {box.roomId} setelah diisi`,
		blocked({ 0, box.pos[3] }, { box.pos[1], box.pos[3] }),
		nil
	)
end

-- Plot: di dalam peta dan berjarak ≥ 40 stud (PRD)
for _, a in Plots do
	check(`{a.id} dalam peta`, math.abs(a.x) + 64 <= 1024 and math.abs(a.z) + 64 <= 1024, true)
	for _, b in Plots do
		if a ~= b then
			check(
				`jarak {a.id}-{b.id}`,
				math.max(math.abs(a.x - b.x), math.abs(a.z - b.z)) >= 128 + 40,
				true
			)
		end
	end
end

print(`{passed} lulus, {failed} gagal`)
assert(failed == 0, "test gagal")
