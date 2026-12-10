--!strict
-- Denah greybox satu plot sebagai data (ukuran: AGENTS-visual.md, "Ukuran kit").
-- Koordinat relatif ke pusat plot di tanah; depan gedung = +Z. Warna = nama di Palette.

export type Part = {
	name: string,
	size: { number },
	pos: { number },
	color: string,
	material: string,
	collide: boolean,
	tags: { string },
	roomId: string?,
	invisible: boolean?,
}

local GROUND = 0.4
local FLOOR_HEIGHT = 14
local WALL_HEIGHT = 13 -- di atas pelat lantai setebal 1
local DOOR = 5
local STEPS, STEP_RUN, STAIR_X = 14, 1.3, 2 -- naik 1 stud per anak tangga
local STAIR_END = STAIR_X + STEPS * STEP_RUN

local KosLayout = {}

function KosLayout.build(floors: number): { Part }
	local parts: { Part } = {}

	local function add(
		name: string,
		size: { number },
		pos: { number },
		color: string,
		material: string,
		tags: { string }?
	): Part
		local part: Part = {
			name = name,
			size = size,
			pos = pos,
			color = color,
			material = material,
			collide = true,
			tags = tags or {},
		}
		table.insert(parts, part)
		return part
	end

	add("Tanah", { 128, GROUND, 128 }, { 0, GROUND / 2, 0 }, "HijauSawah", "Grass")
	for _, x in { -10, 10 } do
		add("Gerbang", { 4, 12, 4 }, { x, GROUND + 6, 62 }, "BataMerah", "Brick")
	end
	add("KotakSewa", { 3, 4, 3 }, { 12, GROUND + 2, 48 }, "KayuJati", "Wood")
	add("PapanNama", { 12, 5, 1 }, { -20, GROUND + 4, 56 }, "KayuJati", "Wood")

	for floor = 1, floors do
		local tag = `Floor_{floor}`
		local base = GROUND + (floor - 1) * FLOOR_HEIGHT
		local wallY = base + 1 + WALL_HEIGHT / 2

		local function wall(sizeX: number, sizeZ: number, x: number, z: number, outer: boolean?)
			add(
				if outer then "DindingLuar" else "DindingDalam",
				{ sizeX, WALL_HEIGHT, sizeZ },
				{ x, wallY, z },
				"PutihKapur",
				"SmoothPlastic",
				{ tag, "CutawayWall" }
			)
		end

		local function slab(sizeX: number, sizeZ: number, x: number, z: number)
			add("Lantai", { sizeX, 1, sizeZ }, { x, base + 0.5, z }, "BatuParas", "Slate", { tag })
		end
		if floor == 1 then
			slab(48, 40, 0, 0)
		else
			-- Berlubang di atas tangga lantai bawah (jalur belakang z -20..-15,5)
			slab(48, 35.5, 0, 2.25)
			slab(24 + STAIR_X, 4.5, (STAIR_X - 24) / 2, -17.75)
			slab(24 - STAIR_END, 4.5, (STAIR_END + 24) / 2, -17.75)
			wall(12, 1, 0, 19.5, true) -- tanpa pintu depan di lantai atas
		end
		if floor < floors then
			for step = 1, STEPS do
				add(
					"AnakTangga",
					{ STEP_RUN, 1, 3.5 },
					{ STAIR_X + (step - 0.5) * STEP_RUN, base + 1 + step - 0.5, -17.25 },
					"KayuJati",
					"Wood",
					{ tag }
				)
			end
		end
		wall(1, 40, -23.5, 0, true)
		wall(1, 40, 23.5, 0, true)
		wall(46, 1, 0, -19.5, true)
		wall(17, 1, -14.5, 19.5, true)
		wall(17, 1, 14.5, 19.5, true)

		-- Kamar 1-1 depan kiri, 1-2 depan kanan, 1-3 belakang kiri, 1-4 belakang kanan.

		local n = 0
		for _, z in { 12, -4 } do
			for _, side in { -1, 1 } do
				n += 1
				local roomId = `{floor}-{n}`
				local segment = (16 - DOOR) / 2
				for _, dz in { -1, 1 } do
					wall(0.5, segment, side * 6.25, z + dz * (DOOR + segment) / 2)
				end

				local hitbox = add(
					"RoomHitbox",
					{ 18, WALL_HEIGHT, 16 },
					{ side * 15, wallY, z },
					"PutihKapur",
					"SmoothPlastic",
					{ tag, "RoomHitbox" }
				)
				hitbox.collide = false
				hitbox.invisible = true
				hitbox.roomId = roomId

				local tint = add(
					"RoomTint",
					{ 17, 0.1, 15 },
					{ side * 15, base + 1.05, z },
					"PutihKapur",
					"SmoothPlastic",
					{ tag, "RoomTint" }
				)
				tint.collide = false
				tint.invisible = true
				tint.roomId = roomId
			end
		end
		for _, side in { -1, 1 } do
			wall(17, 0.5, side * 14.5, 4)
			wall(17, 0.5, side * 14.5, -12)
		end
	end

	add(
		"Atap",
		{ 50, 1, 42 },
		{ 0, GROUND + floors * FLOOR_HEIGHT + 0.5, 0 },
		"BataMerah",
		"Brick",
		{ "Roof" }
	)

	return parts
end

-- Posisi 6 petak usaha, kiri-kanan gedung
local SLOTS = {
	{ -44, 16 },
	{ 44, 16 },
	{ -44, -12 },
	{ 44, -12 },
	{ -44, -40 },
	{ 44, -40 },
}
local ROOF_COLORS = { "AlangAlang", "KayuJati", "BiruLaut", "BataMerah", "EmasPrada" }

-- Isi satu petak: kosong, sedang dibangun (perancah), atau kios jadi.
function KosLayout.land(slot: number, business: string?, level: number?, ready: boolean?): { Part }
	local x, z = SLOTS[slot][1], SLOTS[slot][2]
	local parts: { Part } = {}
	local function add(
		name: string,
		size: { number },
		dx: number,
		y: number,
		dz: number,
		color: string,
		material: string
	)
		table.insert(parts, {
			name = name,
			size = size,
			pos = { x + dx, GROUND + y + size[2] / 2, z + dz },
			color = color,
			material = material,
			collide = true,
			tags = {},
		})
	end

	add("Petak", { 24, 0.2, 24 }, 0, 0, 0, "Pasir", "Sand")
	if not business then
		return parts
	end
	if not ready then
		for _, dx in { -8, 8 } do
			for _, dz in { -8, 8 } do
				add("Perancah", { 1, 8, 1 }, dx, 0.2, dz, "KayuJati", "Wood")
			end
		end
		return parts
	end
	-- Kios terbuka menghadap gedung
	local back = if x < 0 then -1 else 1
	add("Meja", { 3, 3, 14 }, 0, 0.2, 0, "KayuJati", "Wood")
	add("DindingKios", { 1, 9, 18 }, back * 8, 0.2, 0, "PutihKapur", "SmoothPlastic")
	for _, dz in { -8.5, 8.5 } do
		add("Tiang", { 1, 9, 1 }, -back * 8, 0.2, dz, "KayuJati", "Wood")
	end
	add("AtapKios", { 18, 1, 20 }, 0, 9.2, 0, ROOF_COLORS[level or 1], "Wood")
	add("PapanUsaha", { 1, 3, 10 }, -back * 9.5, 8, 0, "OranyeSenja", "SmoothPlastic")
	return parts
end

-- Warna perabot per level 1–5
local LEVEL_COLORS = { "KayuJati", "AlangAlang", "BiruLaut", "BataMerah", "EmasPrada" }

-- Isi satu kamar: perabot yang sudah dibeli dan penghuninya. Jalur pintu ke tengah dibiarkan kosong.
function KosLayout.furnish(
	roomId: string,
	facilities: { [string]: number },
	occupied: boolean
): { Part }
	local floorText, indexText = roomId:match("^(%d+)-(%d+)$")
	local floor, index = tonumber(floorText) :: number, tonumber(indexText) :: number
	local side = if index % 2 == 1 then -1 else 1
	local roomZ = if index <= 2 then 12 else -4
	local base = GROUND + (floor - 1) * FLOOR_HEIGHT + 1

	local parts: { Part } = {}
	local function add(
		name: string,
		size: { number },
		x: number,
		y: number,
		z: number,
		color: string,
		collide: boolean
	)
		table.insert(parts, {
			name = name,
			size = size,
			pos = { side * x, base + y + size[2] / 2, roomZ + z },
			color = color,
			material = "SmoothPlastic",
			collide = collide,
			tags = { `Floor_{floor}` },
		})
	end

	local function item(key: string, name: string, size: { number }, x: number, z: number)
		local level = facilities[key] or 0
		if level > 0 then
			add(name, size, x, 0, z, LEVEL_COLORS[level], true)
		end
	end

	item("kasur", "Kasur", { 4, 1 + 0.3 * (facilities.kasur or 0), 8 }, 21, -3.5)
	item("lemari", "Lemari", { 3, 7, 4 }, 21.5, 5)
	item("meja", "Meja", { 4, 2.5, 3 }, 15, 6)
	item("ac", "AC", { 2, 4, 2 }, 22, 2)
	item("kamarMandi", "KamarMandi", { 5, 3, 5 }, 10, -5)

	if occupied then
		add("Penghuni", { 2, 3, 1.5 }, 13, 0, 3, "OranyeSenja", false)
		add("KepalaPenghuni", { 1.6, 1.6, 1.6 }, 13, 3, 3, "Pasir", false)
	end
	return parts
end

return KosLayout
