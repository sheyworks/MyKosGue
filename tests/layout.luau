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

-- Perabot & penghuni
local full = { kasur = 5, lemari = 5, meja = 5, ac = 5, kamarMandi = 5 }
check("kamar kosong tanpa isi", #KosLayout.furnish("1-1", {}, false), 0)
check("penghuni punya badan & kepala", #KosLayout.furnish("1-1", {}, true), 2)
check("tiap fasilitas muncul", #KosLayout.furnish("1-1", full, false), 5)
local one = KosLayout.furnish("1-1", { kasur = 1 }, false)[1]
local five = KosLayout.furnish("1-1", { kasur = 5 }, false)[1]
check("level mengubah warna", one.color ~= five.color, true)
check("level mengubah tinggi", five.size[2] > one.size[2], true)

for _, box in hitboxes do
	local items = KosLayout.furnish(box.roomId, full, true)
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
