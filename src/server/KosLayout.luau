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
				if outer then { tag, "CutawayWall" } else { tag }
			)
		end

		add("Lantai", { 48, 1, 40 }, { 0, base + 0.5, 0 }, "BatuParas", "Slate", { tag })
		wall(1, 40, -23.5, 0, true)
		wall(1, 40, 23.5, 0, true)
		wall(46, 1, 0, -19.5, true)
		wall(17, 1, -14.5, 19.5, true)
		wall(17, 1, 14.5, 19.5, true)

		-- Kamar 1-1 depan kiri, 1-2 depan kanan, 1-3 belakang kiri, 1-4 belakang kanan.
		-- shortcut: tanpa tangga, tambahkan saat lantai 2 bisa dibangun (tahap 6).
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

return KosLayout
