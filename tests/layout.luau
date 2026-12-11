-- Jalankan: lune run tests/layout
local KosLayout = require("../src/server/KosLayout")
local Plots = require("../src/shared/Config/Plots")
local Travel = require("../src/shared/Rules/Travel")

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
check("ada atap", #tagged(parts, "Roof") > 0, true)
for _, part in tagged(parts, "Roof") do
	check("atap di atas lantai 1", part.pos[2] - part.size[2] / 2 >= 14, true)
	check("atap maksimal 12 stud", part.pos[2] + part.size[2] / 2 <= 14.4 + 12, true)
end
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
		check(
			`petak {slot} di dalam plot z`,
			part.pos[3] - part.size[3] / 2 >= -64 + KosLayout.shiftZ
				and part.pos[3] + part.size[3] / 2 <= 64 + KosLayout.shiftZ,
			true
		)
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

-- Lahan belum dibeli tetap kelihatan: tanah, patok, dan papan dijual
for slot = 1, 6 do
	local empty = KosLayout.vacant(slot)
	check(`petak {slot} dijual punya papan`, countNamed(empty, "PapanDijual"), 1)
	check(`petak {slot} dijual berpatok`, countNamed(empty, "Patok"), 4)
	local pad = KosLayout.land(slot)[1]
	for _, part in empty do
		check(
			`{part.name} dijual {slot} di dalam petaknya`,
			math.abs(part.pos[1] - pad.pos[1]) + part.size[1] / 2 <= pad.size[1] / 2 + 0.01
				and math.abs(part.pos[3] - pad.pos[3]) + part.size[3] / 2
					<= pad.size[3] / 2 + 0.01,
			true
		)
	end
end

-- Parkiran: motor terparkir di halaman depan tanpa menabrak apa pun
local lotParts = KosLayout.parking()
check("tiga motor", countNamed(lotParts, "BodiMotor"), 3)
check("enam ban", countNamed(lotParts, "Ban"), 6)
for _, part in lotParts do
	for _, other in KosLayout.build(4) do
		if other.name ~= "Tanah" and part.name ~= "LantaiParkir" then
			check(
				`parkiran {part.name} tidak menabrak {other.name}`,
				overlaps(part, other.size, other.pos),
				false
			)
		end
	end
	for slot = 1, 6 do
		local pad = KosLayout.land(slot)[1]
		check(`parkiran {part.name} di luar petak {slot}`, overlaps(part, pad.size, pad.pos), false)
	end
end

-- Perabot per level (GDD Visual); penghuni digambar klien sebagai NPC, lihat tests/npc
local KEYS = { "kasur", "lemari", "meja", "ac", "kamarMandi" }
local function names(list): { [string]: number }
	local set = {}
	for _, part in list do
		set[part.name] = (set[part.name] or 0) + 1
	end
	return set
end
local function shape(list): string
	local out = {}
	for _, part in list do
		table.insert(out, `{part.name}:{part.color}:{table.concat(part.size, ",")}`)
	end
	table.sort(out)
	return table.concat(out, ";")
end
local empty = names(KosLayout.furnish("1-1", {}))
check("Lv0 punya tikar", empty.Tikar, 1)
check("Lv0 punya gantungan baju", empty.Gantungan ~= nil, true)
check("Lv0 punya kipas angin", empty.Kipas ~= nil, true)
check("penghuni bukan lagi kotak", empty.Penghuni, nil)
for _, key in KEYS do
	local seenShape = {}
	for _, level in { 0, 1, 3, 5 } do
		local list = KosLayout.furnish("1-1", { [key] = level })
		check(`{key} Lv{level} beda tampilan`, seenShape[shape(list)], nil)
		seenShape[shape(list)] = true
	end
end
check("meja Lv3 ada kursi", names(KosLayout.furnish("1-1", { meja = 3 })).Kursi ~= nil, true)

for level = 0, 5 do
	local full = {}
	for _, key in KEYS do
		full[key] = level
	end
	for _, box in hitboxes do
		for _, item in KosLayout.furnish(box.roomId, full) do
			local inside = math.abs(item.pos[1] - box.pos[1]) + item.size[1] / 2 <= 9
				and math.abs(item.pos[3] - box.pos[3]) + item.size[3] / 2 <= 8
			check(`{box.roomId} Lv{level} {item.name} di dalam kamar`, inside, true)
			check(`{item.name} ikut lantai`, hasTag(item, "Floor_1"), true)
			if level == 5 then
				table.insert(parts, item)
			end
		end
	end
end
for _, box in hitboxes do
	check(
		`masuk {box.roomId} setelah diisi`,
		blocked({ 0, box.pos[3] }, { box.pos[1], box.pos[3] }),
		nil
	)
end

-- Pagar keliling plot, hanya terbuka di gerbang depan
local ground = KosLayout.build(1)
local function fenced(x: number, z: number): boolean
	for _, part in ground do
		if part.collide and part.size[2] >= 3 and overlaps(part, { 0.2, 1, 0.2 }, { x, 2, z }) then
			return true
		end
	end
	return false
end
local holes = 0
for x = -30, 30 do
	for _, z in { -36, 63 } do
		if not (z == 63 and math.abs(x) < 12) and not fenced(x, z) then
			holes += 1
		end
	end
end
for z = -36, 63 do
	for _, x in { -30, 30 } do
		if not fenced(x, z) then
			holes += 1
		end
	end
end
check("pagar tidak bolong", holes, 0)
for _, part in ground do
	if part.name == "Pagar" then
		check("pagar menciut", math.abs(part.pos[1]) <= 31 and part.pos[3] >= -37, true)
	end
end
check("ada area jemur", countNamed(ground, "LantaiJemur"), 1)
for _, part in ground do
	if part.name == "Jemuran" or part.name == "Cucian" or part.name == "LantaiJemur" then
		check("jemuran di belakang, di dalam pagar", part.pos[3] < -23 and part.pos[3] > -36, true)
	end
end

-- Pemukiman di luar pagar: 6 tanah dijual + 4 rumah, diacak per kos
local function insideFence(part): boolean
	return math.abs(part.pos[1]) - part.size[1] / 2 < 30.6
		and part.pos[3] + part.size[3] / 2 > -36.6
		and part.pos[3] - part.size[3] / 2 < 63.6
end
local arrangements = {}
for _, plot in Plots do
	local seed = KosLayout.seed(plot.id)
	local pads = {}
	local key = {}
	for slot = 1, 6 do
		local pad = KosLayout.land(slot, nil, nil, nil, seed)[1]
		table.insert(pads, pad)
		table.insert(key, `{pad.pos[1]},{pad.pos[3]}`)
		check(`{plot.id} petak {slot} di luar pagar`, insideFence(pad), false)
		for _, part in KosLayout.vacant(slot, seed) do
			check(`{plot.id} {part.name} di luar pagar`, insideFence(part), false)
		end
		for _, other in pads do
			if other ~= pad then
				check(
					`{plot.id} petak {slot} tidak bertumpuk`,
					overlaps(pad, other.size, other.pos),
					false
				)
			end
		end
	end
	arrangements[table.concat(key, " ")] = true
	local houses = KosLayout.houses(seed)
	check(`{plot.id} ada 4 rumah`, countNamed(houses, "RumahDinding"), 4)
	for _, part in houses do
		check(
			`{plot.id} {part.name} di dalam plot`,
			math.abs(part.pos[1]) + part.size[1] / 2 <= 64
				and part.pos[3] - part.size[3] / 2 >= -64 + KosLayout.shiftZ
				and part.pos[3] + part.size[3] / 2 <= 64 + KosLayout.shiftZ,
			true
		)
		check(`{plot.id} {part.name} di luar pagar`, insideFence(part), false)
		for slot, pad in pads do
			check(
				`{plot.id} {part.name} tidak di petak {slot}`,
				overlaps(part, { pad.size[1], 60, pad.size[3] }, { pad.pos[1], 30, pad.pos[3] }),
				false
			)
		end
		check(
			`{plot.id} warna {part.color}`,
			require("@lune/fs")
				.readFile("src/shared/Palette.luau")
				:find(`{part.color} = hex`, 1, true) ~= nil,
			true
		)
	end
end
-- Jalan: gang mengelilingi pagar, nyambung ke jalan raya, dan tiap rumah punya jalan masuk
local lanes = {}
for _, part in ground do
	if part.name == "Gang" then
		table.insert(lanes, part)
	end
end
check("gang masuk dan dua gang samping", #lanes, 3)
check("kos mundur 26 stud", KosLayout.shiftZ, 26)
local function onLane(x: number, z: number): boolean
	for _, lane in lanes do
		if
			math.abs(x - lane.pos[1]) <= lane.size[1] / 2 + 0.01
			and math.abs(z - lane.pos[3]) <= lane.size[3] / 2 + 0.01
		then
			return true
		end
	end
	return false
end
-- Jalan raya mulai 4 stud di luar tepi plot: z = 64 + SHIFT + 4 = 94 di kerangka kos
check("gang masuk menyentuh jalan raya", onLane(0, 94.2), true)
check("gang masuk sampai depan gerbang", onLane(0, 64.5), true)
check("gang kiri menyentuh jalan raya", onLane(-32.5, 94.2), true)
check("gang kanan menyentuh jalan raya", onLane(32.5, 94.2), true)
check("gang sisi memanjang di sepanjang pagar", onLane(32.5, 63) and onLane(32.5, -30), true)
for _, plot in Plots do
	local seed = KosLayout.seed(plot.id)
	local houses = KosLayout.houses(seed)
	check(`{plot.id} tiap rumah berjalan masuk`, countNamed(houses, "JalanRumah"), 4)
	for _, path in houses do
		if path.name == "JalanRumah" then
			-- ujung luar jalan rumah menempel gang
			local reach = false
			for _, step in { -1, 1 } do
				local x = path.pos[1] + step * (path.size[1] / 2 + 0.3)
				local z = path.pos[3] + step * (path.size[3] / 2 + 0.3)
				reach = reach or onLane(x, path.pos[3]) or onLane(path.pos[1], z)
			end
			check(
				`{plot.id} jalan rumah ({path.pos[1]},{path.pos[3]}) menyambung gang`,
				reach,
				true
			)
		end
	end
	for slot = 1, 6 do
		local pad = KosLayout.land(slot, nil, nil, nil, seed)[1]
		for _, lane in lanes do
			check(
				`{plot.id} gang tidak menimpa petak {slot}`,
				overlaps(lane, pad.size, pad.pos),
				false
			)
		end
	end
end
local variety = 0
for _ in arrangements do
	variety += 1
end
check("susunan tiap kos beragam", variety >= 5, true)
check("gerbang terbuka", fenced(0, 63), false)
for _, plot in Plots do
	for _, part in ground do
		if part.name == "Pagar" then
			for _, road in Travel.roadRects() do
				local hit = math.abs(plot.x + part.pos[1] - road.x) * 2 < part.size[1] + road.w
					and math.abs(plot.z + part.pos[3] - road.z) * 2 < part.size[3] + road.d
				if hit then
					check(`pagar {plot.id} tidak memotong jalan`, true, false)
				end
			end
		end
	end
end

-- Halaman tidak menabrak petak usaha
for slot = 1, 6 do
	local pad = KosLayout.land(slot)[1]
	for _, part in ground do
		if part.name ~= "Tanah" and part.name ~= "Pagar" then
			check(
				`{part.name} di luar petak {slot}`,
				overlaps(part, { pad.size[1], 40, pad.size[3] }, { pad.pos[1], 20, pad.pos[3] }),
				false
			)
		end
	end
end

-- Pintu, jendela, tangga
for floors = 1, 4 do
	local built = KosLayout.build(floors)
	local count = names(built)
	check(`{floors} lantai: pintu kamar`, count.PintuKamar, 4 * floors)
	check(`{floors} lantai: pintu depan`, count.PintuDepan, 2)
	check(`{floors} lantai: jendela`, count.Jendela >= 8 * floors, true)
	check(`{floors} lantai: pegangan tangga`, count.Pegangan ~= nil, floors > 1)
	for _, part in built do
		if part.name == "Jendela" then
			check("jendela ikut dipotong di Denah", hasTag(part, "CutawayDetail"), true)
		end
	end
end

-- Atap datar (Kuta)
local flat, pitched = 0, 0
for _, part in tagged(KosLayout.build(1, true), "Roof") do
	flat = math.max(flat, part.pos[2])
end
for _, part in tagged(KosLayout.build(1), "Roof") do
	pitched = math.max(pitched, part.pos[2])
end
check("atap datar lebih rendah", flat < pitched, true)

-- Warna dari Palette, material sesuai AGENTS-visual
local palette = require("@lune/fs").readFile("src/shared/Palette.luau")
local MATERIALS =
	{ SmoothPlastic = true, Wood = true, Brick = true, Slate = true, Sand = true, Grass = true }
local everything = KosLayout.build(8)
for floor = 1, 8 do
	for room = 1, 4 do
		for _, part in
			KosLayout.furnish(
				`{floor}-{room}`,
				{ kasur = 5, lemari = 5, meja = 5, ac = 5, kamarMandi = 5 }
			)
		do
			table.insert(everything, part)
		end
	end
end
for _, part in KosLayout.parking() do
	table.insert(everything, part)
end
for _, part in KosLayout.vacant(1) do
	table.insert(everything, part)
end
for slot = 1, 6 do
	for _, part in KosLayout.land(slot, "angkringan", 5, true) do
		table.insert(everything, part)
	end
end
for _, part in everything do
	check(`warna {part.color}`, palette:find(`{part.color} = hex`, 1, true) ~= nil, true)
	check(`material {part.material}`, MATERIALS[part.material], true)
end
check("anggaran part 8 lantai (<= 6000)", #everything <= 6000, true)
print(`part plot penuh 8 lantai: {#everything}`)

-- Atap terbaca beda dari dinding di tiap kawasan
local Styles = require("../src/shared/Config/Styles")
for district, style in Styles do
	check(`{district}: warna atap beda dari dinding`, style.Atap[1] ~= style.DindingLuar[1], true)
end

-- Kanopi teras tidak ditembus apa pun
local single = KosLayout.build(1)
local canopy
for _, part in single do
	if part.name == "Atap" and hasTag(part, "CutawayDetail") then
		canopy = part
	end
end
for _, part in single do
	if part ~= canopy and part.name ~= "RoomHitbox" then
		check(`{part.name} tidak menembus kanopi`, overlaps(part, canopy.size, canopy.pos), false)
	end
end

-- Barang dinding tinggi diturunkan saat Mode Denah
for level = 1, 5 do
	for _, part in KosLayout.furnish("1-1", { ac = level }) do
		if part.pos[2] - part.size[2] / 2 >= 1.4 + 7 then
			check(`AC Lv{level} {part.name} menempel dinding`, hasTag(part, "WallMount"), true)
		end
	end
end

-- Sekat dalam tidak menembus tembok depan, dan tidak ada celah di atas tangga
for _, part in KosLayout.build(1) do
	if part.name == "DindingDalam" then
		check("sekat berhenti di tembok depan", part.pos[3] + part.size[3] / 2 <= 19.001, true)
	end
end
for floor = 2, 4 do
	local y = 0.4 + (floor - 1) * 14 + 0.5
	for x = 3, 19, 2 do
		check(
			`L{floor} tembok belakang di atas tangga x={x}`,
			solidAt(x, y, -19.5, 0.4, 0.4, 0.4) ~= nil,
			true
		)
	end
end
-- Tiap kamar punya lampu plafon
local lamps = 0
for _, part in KosLayout.build(2) do
	if part.name == "LampuPlafon" then
		lamps += 1
	end
end
check("lampu per kamar", lamps, 8)

-- Hanya AC yang menempel dinding; mahkota lemari tidak boleh ikut turun
for _, part in KosLayout.furnish("1-1", { lemari = 5, meja = 5, kasur = 5 }) do
	if part.name ~= "AC" and part.name ~= "Kipas" and part.name ~= "Ventilasi" then
		check(`{part.name} bukan barang dinding`, hasTag(part, "WallMount"), false)
	end
end

-- Mesh kit menempati ruang yang sama dengan part-nya (kalau data berubah, mesh harus dibangun ulang)
local Meshes = require("../src/shared/Config/Meshes")
local KosMesh = require("../src/server/KosMesh")
local function bounds(list: { any }): { number }
	local box = { math.huge, math.huge, math.huge, -math.huge, -math.huge, -math.huge }
	for _, part in list do
		for axis = 1, 3 do
			box[axis] = math.min(box[axis], part.pos[axis] - part.size[axis] / 2)
			box[axis + 3] = math.max(box[axis + 3], part.pos[axis] + part.size[axis] / 2)
		end
	end
	return box
end
for _, roomId in { "1-1", "1-2", "2-3", "3-4" } do
	for level = 0, 5 do
		local facilities =
			{ kasur = level, lemari = level, meja = level, ac = level, kamarMandi = level }
		local parts = KosLayout.furnish(roomId, facilities)
		local meshed = KosMesh(Meshes, roomId, facilities, parts)
		local meshes, colliders, solid = {}, 0, 0
		for _, part in meshed do
			if part.mesh then
				table.insert(meshes, part)
				check(`{part.name} mesh tidak bertabrakan`, part.collide, false)
				check(`{part.name} Floor`, hasTag(part, "Floor_" .. roomId:sub(1, 1)), true)
			else
				colliders += 1
				check(`{part.name} balok tabrakan tak terlihat`, part.invisible, true)
			end
		end
		for _, part in parts do
			solid += if part.collide then 1 else 0
		end
		check(`{roomId} Lv{level} balok tabrakan utuh`, colliders, solid)
		local expected, actual = bounds(parts), bounds(meshes)
		for axis = 1, 6 do
			check(
				`{roomId} Lv{level} batas {axis} mesh = part`,
				math.abs(expected[axis] - actual[axis]) < 0.25,
				true
			)
		end
	end
end
local missing = KosMesh(
	Meshes,
	"1-1",
	{ kasur = 5 },
	KosLayout.furnish("1-1", { kasur = 5 }),
	function()
		return false
	end
)
check("mesh belum dimuat: tetap pakai part", missing[1].mesh, nil)

-- Loket di depan kos: spawn, ambil sewa, ganti nama
local lot = KosLayout.build(1)
local count = names(lot)
check("satu kotak sewa", count.KotakSewa, 1)
check("satu buku ganti nama", count.BukuNama, 1)
check("satu papan nama loket", count.PapanLoket, 1)
local spawnAt = KosLayout.spawn
local floorPos
for _, part in lot do
	if part.name == "LantaiPos" then
		floorPos = part
	end
	if part.name == "PapanLoket" then
		check("papan nama di atas jendela", part.pos[2] - part.size[2] / 2 >= 7, true)
	end
end
check(
	"spawn di dalam loket",
	math.abs(spawnAt[1] - floorPos.pos[1]) < floorPos.size[1] / 2
		and math.abs(spawnAt[3] - floorPos.pos[3]) < floorPos.size[3] / 2,
	true
)
local function standing(x: number, z: number): string?
	for _, part in lot do
		if part.collide and overlaps(part, { 2, 5, 2 }, { x, 3.35, z }) then
			return part.name
		end
	end
	return nil
end
check("spawn tidak di dalam benda", standing(spawnAt[1], spawnAt[3]), nil)
for z = spawnAt[3], 40, -1 do
	check(`keluar loket lewat belakang z={z}`, standing(spawnAt[1], z), nil)
end
for _, part in lot do
	local inside = math.abs(part.pos[1] - floorPos.pos[1]) < 7
		and math.abs(part.pos[3] - floorPos.pos[3]) < 6
	if inside and part.pos[2] + part.size[2] / 2 > 4.5 then
		check(`{part.name} loket tidak menjepit kamera`, part.collide, false)
	end
end

-- Pintu kamar bisa ditutup: daun tertutup disiapkan tak terlihat di ambang
for floors = 1, 4 do
	local built = KosLayout.build(floors)
	check(`{floors} lantai: daun tertutup`, names(built).PintuTertutup, 4 * floors)
	for _, part in built do
		if part.name == "PintuTertutup" then
			check("daun tertutup awalnya tak terlihat", part.invisible, true)
			check("daun tertutup awalnya tidak menghalangi", part.collide, false)
			check("daun tertutup di ambang", math.abs(math.abs(part.pos[1]) - 6.25) < 0.01, true)
			check("daun tertutup selebar ambang", part.size[3] >= 4.8, true)
			check("daun tertutup ikut Denah", hasTag(part, "CutawayWall"), true)
		end
	end
end

-- Aset diperhalus
local fine = names(KosLayout.build(1))
check("lentera taman berkaca", (fine.KacaLampu or 0) >= 4, true)
check("kamboja berkelopak", (fine.Kamboja or 0) >= 16, true)
check("tanaman berdaun", (fine.Daun or 0) >= 30, true)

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
