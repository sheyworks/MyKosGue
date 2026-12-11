--!strict
-- Satu plot kos sebagai data (ukuran: AGENTS-visual.md, "Ukuran kit").
-- Koordinat relatif ke pusat plot di tanah; depan gedung = +Z. Warna = nama di Palette.
-- Tag "CutawayWall" dipotong rendah di Mode Denah, "CutawayDetail" disembunyikan.
-- shortcut: part biasa, bukan mesh .rbxm; ganti kalau kit modelnya sudah ada.

local KosFurniture = require("./KosFurniture")
local KosYard = require("./KosYard")
local Shapes = require("./Shapes")

export type Part = Shapes.Part

local GROUND = 0.4
local FLOOR_HEIGHT = 14
local WALL_HEIGHT = 13 -- di atas pelat lantai setebal 1
local DOOR = 5
local DOOR_HEIGHT = 8.6
local STEPS, STEP_RUN, STAIR_X = 14, 1.3, 2 -- naik 1 stud per anak tangga
local STAIR_END = STAIR_X + STEPS * STEP_RUN

local KosLayout = {}

KosLayout.furnish = KosFurniture
-- Titik muncul pemain di dalam loket (relatif ke pusat plot), menghadap +Z
KosLayout.spawn = table.freeze({ 13, 4, 49 })
-- Kos mundur ke belakang supaya ada lahan untuk gang masuk dari jalan raya: pusat plot
-- ada di z = shiftZ pada kerangka kos (Origin kos = pusat plot - shiftZ).
KosLayout.shiftZ = 26 -- harus sama dengan SHIFT_Z di KosYard

local function roof(parts: { Part }, top: number, flat: boolean)
	local function add(piece: Part)
		piece.tags = { "Roof" }
		table.insert(parts, piece)
	end
	local function slab(y: number, sx: number, sy: number, sz: number)
		add(Shapes.block("Atap", 0, top + y, 0, sx, sy, sz, "BataMerah", "Brick"))
	end
	if flat then
		slab(0, 50, 1, 42)
		for _, z in { -20.5, 20.5 } do
			add(Shapes.block("Atap", 0, top + 1, z, 50, 1.6, 1, "BataMerah", "Brick"))
		end
		for _, x in { -24.5, 24.5 } do
			add(Shapes.block("Atap", x, top + 1, 0, 1, 1.6, 40, "BataMerah", "Brick"))
		end
		add(Shapes.tube("Toren", -16, top + 1, -12, 6, 4.5, "BatuParas"))
		return
	end
	-- Limasan bertingkat
	slab(0, 52, 1.2, 44)
	add(Shapes.block("Lisplang", 0, top, 0, 52.4, 0.45, 44.4, "KayuJati", "Wood"))
	slab(1.2, 45, 1.8, 36)
	slab(3, 36, 1.8, 26)
	slab(4.8, 26, 1.8, 16)
	slab(6.6, 16, 1.8, 7)
	add(Shapes.block("Bubungan", 0, top + 8.4, 0, 14, 0.8, 1.4, "KayuJati", "Wood"))
	for _, x in { -7, 7 } do
		add(Shapes.ball("Mahkota", x, top + 8.8, 0, 1.4, "EmasPrada"))
	end
end

function KosLayout.build(floors: number, flatRoof: boolean?): { Part }
	local parts: { Part } = {}
	KosYard(parts)

	for floor = 1, floors do
		local tag = `Floor_{floor}`
		local base = GROUND + (floor - 1) * FLOOR_HEIGHT
		local surface = base + 1

		local function add(piece: Part, ...: string): Part
			piece.tags = { tag, ... }
			table.insert(parts, piece)
			return piece
		end
		local function deco(piece: Part, ...: string): Part
			piece.collide = false
			return add(piece, ...)
		end
		local function box(
			name: string,
			x: number,
			y: number,
			z: number,
			sx: number,
			sy: number,
			sz: number,
			color: string,
			material: string?
		): Part
			return Shapes.block(name, x, y, z, sx, sy, sz, color, material)
		end

		local function wall(sizeX: number, sizeZ: number, x: number, z: number, outer: boolean?)
			add(
				box(
					if outer then "DindingLuar" else "DindingDalam",
					x,
					surface,
					z,
					sizeX,
					WALL_HEIGHT,
					sizeZ,
					"PutihKapur"
				),
				"CutawayWall"
			)
		end
		local function slab(sizeX: number, sizeZ: number, x: number, z: number)
			add(box("Lantai", x, base, z, sizeX, 1, sizeZ, "BatuParas", "Slate"))
		end
		-- Jendela kaca + kusen; `alongZ` = menempel di dinding samping
		local function window(x: number, z: number, width: number, alongZ: boolean)
			local function pane(
				name: string,
				y: number,
				w: number,
				h: number,
				thick: number,
				color: string
			): Part
				return deco(
					box(
						name,
						x,
						surface + y,
						z,
						if alongZ then thick else w,
						h,
						if alongZ then w else thick,
						color,
						if name == "Kusen" then "Wood" else nil
					),
					"CutawayDetail"
				)
			end
			pane("Jendela", 4, width, 4, 1.15, "BiruLaut").alpha = 0.35
			pane("Kusen", 3.65, width + 0.6, 0.35, 1.4, "KayuJati")
			pane("Kusen", 8, width + 0.6, 0.35, 1.4, "KayuJati")
			pane("Kusen", 4, 0.25, 4, 1.25, "KayuJati")
		end

		if floor == 1 then
			slab(48, 40, 0, 0)
		else
			-- Berlubang di atas tangga lantai bawah (jalur belakang z -20..-15,5)
			slab(48, 35.5, 0, 2.25)
			slab(24 + STAIR_X, 4.5, (STAIR_X - 24) / 2, -17.75)
			slab(24 - STAIR_END, 4.5, (STAIR_END + 24) / 2, -17.75)
			-- Balok penutup tembok belakang di sisi lubang tangga
			add(
				box(
					"DindingLuar",
					(STAIR_X + STAIR_END) / 2,
					base,
					-19.5,
					STAIR_END - STAIR_X,
					1,
					1,
					"PutihKapur"
				)
			)
			wall(12, 1, 0, 19.5, true) -- tanpa pintu depan di lantai atas
			window(0, 19.5, 6, false)
			-- Pagar lubang tangga
			deco(
				box("Pegangan", 10, surface + 3, -15.35, 16, 0.3, 0.2, "KayuJati", "Wood"),
				"CutawayDetail"
			)
			for _, x in { 2.2, 10, 17.8 } do
				deco(
					box("Pegangan", x, surface, -15.35, 0.2, 3, 0.2, "KayuJati", "Wood"),
					"CutawayDetail"
				)
			end
			-- Balkon depan
			deco(
				box("Balkon", 0, base + 0.4, 22, 48, 0.6, 4, "BatuParas", "Slate"),
				"CutawayDetail"
			)
			deco(
				box("PagarBalkon", 0, surface + 3, 23.8, 48, 0.3, 0.3, "KayuJati", "Wood"),
				"CutawayDetail"
			)
			for n = -8, 8 do
				deco(
					box("PagarBalkon", n * 2.95, surface, 23.8, 0.25, 3, 0.25, "KayuJati", "Wood"),
					"CutawayDetail"
				)
			end
		end

		if floor < floors then
			for step = 1, STEPS do
				local x = STAIR_X + (step - 0.5) * STEP_RUN
				add(
					box(
						"AnakTangga",
						x,
						surface + step - 1,
						-17.25,
						STEP_RUN,
						1,
						3.5,
						"KayuJati",
						"Wood"
					)
				)
				if step % 2 == 1 then
					deco(
						box("Pegangan", x, surface + step, -15.65, 0.2, 3, 0.2, "KayuJati", "Wood"),
						"CutawayDetail"
					)
					deco(
						box(
							"Pegangan",
							x + STEP_RUN / 2,
							surface + step + 3,
							-15.65,
							STEP_RUN * 2,
							0.3,
							0.3,
							"KayuJati",
							"Wood"
						),
						"CutawayDetail"
					)
				end
			end
		end

		wall(1, 40, -23.5, 0, true)
		wall(1, 40, 23.5, 0, true)
		wall(46, 1, 0, -19.5, true)
		wall(17, 1, -14.5, 19.5, true)
		wall(17, 1, 14.5, 19.5, true)
		for _, x in { -15, 15 } do
			window(x, 19.5, 5, false)
			window(x, -19.5, 5, false)
		end

		-- Kamar 1-1 depan kiri, 1-2 depan kanan, 1-3 belakang kiri, 1-4 belakang kanan.
		local n = 0
		for _, z in { 12, -4 } do
			for _, side in { -1, 1 } do
				n += 1
				local roomId = `{floor}-{n}`
				local segment = (16 - DOOR) / 2
				for _, dz in { -1, 1 } do
					local centre = z + dz * (DOOR + segment) / 2
					-- Berhenti di muka dalam tembok depan (z = 19)
					local from, to = centre - segment / 2, math.min(centre + segment / 2, 19)
					wall(0.5, to - from, side * 6.25, (from + to) / 2)
				end
				window(side * 23.5, z, 5, true)

				-- Ambang & daun pintu (terbuka ke dalam kamar)
				add(
					box(
						"DindingDalam",
						side * 6.25,
						surface + DOOR_HEIGHT,
						z,
						0.5,
						WALL_HEIGHT - DOOR_HEIGHT,
						DOOR,
						"PutihKapur"
					),
					"CutawayDetail"
				)
				deco(
					box(
						"PintuKamar",
						side * 8.8,
						surface,
						z + 2.35,
						4.6,
						DOOR_HEIGHT - 0.2,
						0.3,
						"KayuJati",
						"Wood"
					),
					"CutawayWall"
				)
				local knob =
					Shapes.ball("Gagang", side * 10.4, surface + 3.8, z + 2.05, 0.35, "EmasPrada")
				deco(knob, "CutawayDetail")
				-- Daun & gagang posisi tertutup: disiapkan tak terlihat, server yang menukar
				local closed = deco(
					box(
						"PintuTertutup",
						side * 6.25,
						surface,
						z,
						0.3,
						DOOR_HEIGHT - 0.2,
						4.9,
						"KayuJati",
						"Wood"
					),
					"CutawayWall"
				)
				closed.invisible = true
				closed.roomId = roomId
				local handle = Shapes.ball(
					"GagangTertutup",
					side * 5.95,
					surface + 3.8,
					z - 1.7,
					0.35,
					"EmasPrada"
				)
				handle.invisible = true
				handle.roomId = roomId
				deco(handle, "CutawayDetail")
				for _, dz in { -2.45, 2.45 } do
					deco(
						box(
							"Kusen",
							side * 6.25,
							surface,
							z + dz,
							0.7,
							DOOR_HEIGHT,
							0.18,
							"KayuJati",
							"Wood"
						),
						"CutawayDetail"
					)
				end
				deco(
					box("LampuPlafon", side * 15, surface + 12.6, z, 3, 0.4, 3, "PanelKrem"),
					"CutawayDetail"
				)
				deco(box("Keset", side * 5.2, surface, z, 1.6, 0.06, 3.2, "AlangAlang", "Wood"))
				deco(box("LantaiKamar", side * 15, surface, z, 16.9, 0.04, 15.4, "Pasir", "Wood"))

				local hitbox = add(
					box("RoomHitbox", side * 15, surface, z, 18, WALL_HEIGHT, 16, "PutihKapur"),
					"RoomHitbox"
				)
				hitbox.collide = false
				hitbox.invisible = true
				hitbox.roomId = roomId

				local tint = add(
					box("RoomTint", side * 15, base + 1, z, 17, 0.1, 15, "PutihKapur"),
					"RoomTint"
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

		if floor == 1 then
			-- Pintu utama: kusen + dua daun terbuka
			for _, side in { -1, 1 } do
				add(
					box("Kusen", side * 5, surface, 19.5, 2, DOOR_HEIGHT, 1.2, "KayuJati", "Wood"),
					"CutawayWall"
				)
				deco(
					box(
						"PintuDepan",
						side * 3.85,
						surface,
						17.1,
						0.3,
						DOOR_HEIGHT - 0.2,
						3.8,
						"KayuJati",
						"Wood"
					),
					"CutawayWall"
				)
			end
			add(
				box(
					"DindingLuar",
					0,
					surface + DOOR_HEIGHT,
					19.5,
					12,
					WALL_HEIGHT - DOOR_HEIGHT,
					1,
					"PutihKapur"
				),
				"CutawayDetail"
			)

			for _, x in { -7.4, 7.4 } do
				deco(
					box("LampuDinding", x, surface + 5.6, 20.15, 0.5, 0.18, 0.3, "Aspal"),
					"CutawayDetail"
				)
				local glass = box("KacaLampu", x, surface + 5.78, 20.35, 0.6, 0.8, 0.6, "PanelKrem")
				glass.alpha = 0.15
				deco(glass, "CutawayDetail")
				deco(
					box("LampuDinding", x, surface + 6.58, 20.35, 0.9, 0.18, 0.9, "Aspal"),
					"CutawayDetail"
				)
			end

			-- Teras dengan kursi, meja, dan pot
			add(box("Teras", 0, GROUND, 21.75, 48, 0.5, 3.5, "BatuParas", "Slate"))
			local porch = GROUND + 0.5
			for _, x in { -17, -11 } do
				for _, dx in { -0.65, 0.65 } do
					for _, dz in { -0.5, 0.5 } do
						deco(
							box(
								"Kursi",
								x + dx,
								porch,
								21.9 + dz,
								0.2,
								0.75,
								0.2,
								"KayuJati",
								"Wood"
							)
						)
					end
				end
				deco(box("Kursi", x, porch + 0.75, 21.9, 1.6, 0.2, 1.4, "KayuJati", "Wood"))
				deco(box("Kursi", x, porch + 0.95, 21.2, 1.6, 1.8, 0.2, "KayuJati", "Wood"))
			end
			deco(Shapes.tube("MejaTeras", -14, porch, 22, 0.4, 1.5, "KayuJati", "Wood"))
			deco(Shapes.tube("MejaTeras", -14, porch + 1.5, 22, 2.4, 0.25, "KayuJati", "Wood"))
			for _, x in { 9, 20 } do
				deco(Shapes.tube("Pot", x, porch, 21.8, 1.5, 1.2, "BataMerah", "Brick"))
				deco(Shapes.tube("Pot", x, porch + 1.2, 21.8, 1.8, 0.3, "BataMerah", "Brick"))
				deco(Shapes.tube("Pot", x, porch + 1.5, 21.8, 1.4, 0.08, "Aspal"))
				for leaf = 0, 6 do
					local angle = math.rad(leaf * 360 / 7)
					local lean = if leaf % 2 == 0 then 24 else 12
					deco(
						Shapes.oval(
							"Daun",
							x + math.cos(angle) * 0.45,
							porch + 2.6,
							21.8 - math.sin(angle) * 0.45,
							0.18,
							2.4,
							0.55,
							if leaf % 2 == 0 then "HijauDaun" else "HijauSawah",
							{ 0, math.deg(angle), -lean }
						)
					)
				end
			end
			-- Kanopi teras (lantai 2 ke atas memakai balkon sebagai atapnya)
			if floors == 1 then
				deco(
					box("Atap", 0, GROUND + 11.5, 22.55, 50, 0.6, 5, "BataMerah", "Brick"),
					"CutawayDetail"
				)
			end
			for _, x in { -23.4, 23.4 } do
				local height = if floors == 1 then 11.5 else FLOOR_HEIGHT + 0.4
				add(
					box("Tiang", x, GROUND, 23.6, 0.8, height, 0.8, "KayuJati", "Wood"),
					"CutawayDetail"
				)
			end
		end
	end

	roof(parts, GROUND + floors * FLOOR_HEIGHT, flatRoof == true)
	return parts
end

-- Kavling di luar pagar: kiri, kanan, dan dua di sisi gang masuk. Tiap kos mengacak mana yang
-- dijual (6 pertama) dan mana yang sudah jadi rumah tetangga (sisanya).
local CELLS = {
	{ -46, 66 },
	{ 46, 66 },
	{ -46, 40 },
	{ 46, 40 },
	{ -46, 14 },
	{ 46, 14 },
	{ -46, -12 },
	{ 46, -12 },
	{ -15, 77 },
	{ 15, 77 },
}

function KosLayout.seed(plotId: string): number
	local seed = 7
	for index = 1, #plotId do
		seed = (seed * 131 + plotId:byte(index)) % 2147483647
	end
	return seed
end

local function randomizer(seed: number): (number) -> number
	local state = seed % 2147483646 + 1
	return function(n: number): number
		state = state * 48271 % 2147483647
		return state % n + 1
	end
end

local function shuffled(seed: number?): { { number } }
	local cells = table.clone(CELLS)
	if seed then
		local roll = randomizer(seed)
		for index = #cells, 2, -1 do
			local other = roll(index)
			cells[index], cells[other] = cells[other], cells[index]
		end
	end
	return cells
end

local ROOF_COLORS = { "AlangAlang", "KayuJati", "BiruLaut", "BataMerah", "EmasPrada" }

-- Isi satu petak: kosong, sedang dibangun (perancah), atau kios jadi.
function KosLayout.land(
	slot: number,
	business: string?,
	level: number?,
	ready: boolean?,
	seed: number?
): { Part }
	local cell = shuffled(seed)[slot]
	local x, z = cell[1], cell[2]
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

-- Petak yang belum dibeli: tanah berpatok tali dengan papan menghadap gedung
function KosLayout.vacant(slot: number, seed: number?): { Part }
	local cell = shuffled(seed)[slot]
	local x, z = cell[1], cell[2]
	local parts = KosLayout.land(slot, nil, nil, nil, seed)
	local function add(part: Part)
		part.collide = false
		table.insert(parts, part)
	end
	local function box(name, dx, y, dz, sx, sy, sz, color)
		add(Shapes.block(name, x + dx, GROUND + y, z + dz, sx, sy, sz, color, "Wood"))
	end
	for _, dx in { -11.4, 11.4 } do
		for _, dz in { -11.4, 11.4 } do
			box("Patok", dx, 0.2, dz, 0.6, 2.4, 0.6, "KayuJati")
		end
		box("Tali", dx, 2.1, 0, 0.15, 0.15, 22.8, "PutihKapur")
	end
	box("Tali", 0, 2.1, -11.4, 22.8, 0.15, 0.15, "PutihKapur")
	box("Tali", 0, 2.1, 11.4, 22.8, 0.15, 0.15, "PutihKapur")
	local front = if x < 0 then 10 else -10
	for _, dz in { -2.5, 2.5 } do
		box("TiangPapan", front, 0.2, dz, 0.4, 3, 0.4, "KayuJati")
	end
	box("PapanDijual", front, 3, 0, 0.5, 2.8, 7, "PutihKapur")
	return parts
end

-- Rumah tetangga di kavling yang tidak dijual. Muka rumah menghadap kos.
function KosLayout.houses(seed: number): { Part }
	local parts: { Part } = {}
	local cells = shuffled(seed)
	local roll = randomizer(seed + 99)
	local function pick(list: { string }): string
		return list[roll(#list)]
	end
	for index = 7, #cells do
		local x, z = cells[index][1], cells[index][2]
		local sideways = true -- semua rumah menghadap gang di sisi kos (x = 0 atau pagar)
		local face = if sideways then (if x < 0 then 1 else -1) else 1
		-- u = menyamping, v = ke arah muka rumah
		local function box(
			name: string,
			u: number,
			y: number,
			v: number,
			su: number,
			sy: number,
			sv: number,
			color: string,
			material: string?,
			collide: boolean?
		)
			local part = Shapes.block(
				name,
				if sideways then x + face * v else x + u,
				GROUND + y,
				if sideways then z + u else z + v,
				if sideways then sv else su,
				sy,
				if sideways then su else sv,
				color,
				material
			)
			part.collide = collide ~= false
			table.insert(parts, part)
		end

		local width, depth = 13 + roll(5), 11 + roll(3)
		local height = if roll(3) == 1 then 14 else 8
		local walls = pick({ "PutihKapur", "Pasir", "PanelKrem", "BatuParas", "BataMerah" })
		local roofColor = pick({ "BataMerah", "KayuJati", "AlangAlang", "Aspal" })
		local back = -11 + depth / 2
		local front = back + depth / 2

		box("HalamanRumah", 0, 0, 0, 23, 0.1, 23, "BatuParas", "Slate", false)
		box("RumahDinding", 0, 0, back, width, height, depth, walls, "SmoothPlastic")
		box("RumahAtap", 0, height, back, width + 1.6, 0.8, depth + 1.6, roofColor, "Brick")
		box("RumahAtap", 0, height + 0.8, back, width - 2, 0.9, depth - 2, roofColor, "Brick")
		box("RumahAtap", 0, height + 1.7, back, width - 7, 0.9, depth - 6, roofColor, "Brick")
		local door = roll(3) - 2
		box("RumahPintu", door * 3, 0, front + 0.1, 2.8, 5.6, 0.2, "KayuJati", "Wood", false)
		for _, u in { -width / 2 + 2.2, width / 2 - 2.2 } do
			if math.abs(u - door * 3) > 3 then
				box("RumahJendela", u, 2.6, front + 0.1, 2.8, 2.6, 0.2, "BiruLaut", nil, false)
			end
			if height > 8 then
				box("RumahJendela", u, 9, front + 0.1, 2.8, 2.6, 0.2, "BiruLaut", nil, false)
			end
		end
		-- Tembok depan rendah dengan celah masuk, khas gang perumahan
		local gate = door * 3
		box(
			"PagarRumah",
			(gate - 1.8 - 11.5) / 2,
			0,
			11,
			gate - 1.8 + 11.5,
			2.6,
			0.6,
			"BataMerah",
			"Brick"
		)
		box(
			"PagarRumah",
			(gate + 1.8 + 11.5) / 2,
			0,
			11,
			11.5 - gate - 1.8,
			2.6,
			0.6,
			"BataMerah",
			"Brick"
		)
		-- Jalan masuk dari pintu sampai gang
		local from = front + 0.2
		box(
			"JalanRumah",
			gate,
			0.1,
			(from + 12) / 2,
			3,
			0.05,
			12 - from,
			"BatuParas",
			"Slate",
			false
		)
		if roll(2) == 1 then
			box(
				"Kanopi",
				door * 3,
				6.4,
				front + 1.6,
				6,
				0.3,
				3,
				pick({ "OranyeSenja", "BiruLaut", "HijauDaun" }),
				"Wood",
				false
			)
		end
		if roll(3) > 1 then
			local u = if roll(2) == 1 then -8.5 else 8.5
			box("BatangRumah", u, 0, 7.5, 0.7, 3.4, 0.7, "KayuJati", "Wood", false)
			box(
				"RimbunRumah",
				u,
				3.2,
				7.5,
				3.6,
				2.8,
				3.6,
				pick({ "HijauDaun", "HijauSawah" }),
				"Grass",
				false
			)
		end
		if roll(3) == 1 then
			box(
				"Toren",
				width / 2 - 2,
				height + 2.6,
				back - 2,
				2.6,
				2.8,
				2.6,
				"OranyeSenja",
				nil,
				false
			)
		end
	end
	return parts
end

-- Motor terparkir di halaman depan kiri (muncul setelah Parkiran dibangun)
function KosLayout.parking(): { Part }
	local parts: { Part } = {}
	local function add(part: Part, collide: boolean?)
		part.collide = collide == true
		table.insert(parts, part)
	end
	local function box(name, x, y, z, sx, sy, sz, color, material: string?)
		add(Shapes.block(name, x, GROUND + y, z, sx, sy, sz, color, material))
	end
	box("LantaiParkir", -19, 0, 44, 14, 0.15, 9, "Aspal", "Slate")
	for n = 0, 4 do
		box("GarisParkir", -25 + n * 3, 0.15, 44, 0.2, 0.03, 7, "PutihKapur")
	end
	for n, color in { "BiruLaut", "BataMerah", "PutihKapur" } do
		local x = -26.5 + n * 3
		for _, dz in { -1.6, 1.6 } do
			local wheel = Shapes.tube("Ban", x, GROUND + 0.69, 44 + dz, 1.4, 0.4, "Aspal")
			wheel.rot = { 0, 0, 90 }
			add(wheel)
		end
		box("BodiMotor", x, 0.8, 44.2, 0.9, 0.8, 2.6, color)
		box("JokMotor", x, 1.6, 44.7, 0.8, 0.3, 1.6, "Aspal")
		box("BodiMotor2", x, 0.8, 42.6, 0.8, 1.6, 0.5, color)
		box("Setang", x, 2.4, 42.6, 1.7, 0.2, 0.25, "Aspal")
		add(Shapes.ball("LampuMotor", x, GROUND + 2, 42.2, 0.45, "PanelKrem"))
	end
	return parts
end

return KosLayout
