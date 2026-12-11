--!strict
-- Halaman plot: tanah, pagar keliling, gerbang angkul-angkul, setapak, taman, dan loket.
-- Jalur & titik aktivitas NPC (Rules/Npc) dibiarkan kosong.

local Shapes = require("./Shapes")

local GROUND = 0.4
-- Pusat plot ada di z = SHIFT_Z pada kerangka kos (kos mundur, lihat KosLayout.shiftZ)
local SHIFT_Z = 26
-- Pagar hanya mengelilingi kos; di luarnya (plot 128 x 128) pemukiman
local SIDE, BACK, FRONT = 30, -36, 63
local GATE = 12 -- setengah lebar bukaan (sampai tepi luar pilar gerbang)

-- Loket: jendela menghadap gerbang, belakang terbuka sebagai jalan masuk
local LOKET_X, LOKET_Z = 13, 50

return function(parts: { Shapes.Part })
	local function add(piece: Shapes.Part): Shapes.Part
		table.insert(parts, piece)
		return piece
	end
	local function deco(piece: Shapes.Part): Shapes.Part
		piece.collide = false
		return add(piece)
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
	): Shapes.Part
		return Shapes.block(name, x, GROUND + y, z, sx, sy, sz, color, material)
	end
	local function tube(
		name: string,
		x: number,
		y: number,
		z: number,
		width: number,
		height: number,
		color: string,
		material: string?
	): Shapes.Part
		return Shapes.tube(name, x, GROUND + y, z, width, height, color, material)
	end
	local function ball(
		name: string,
		x: number,
		y: number,
		z: number,
		width: number,
		color: string,
		material: string?
	): Shapes.Part
		return Shapes.ball(name, x, GROUND + y, z, width, color, material)
	end
	local function oval(
		name: string,
		x: number,
		y: number,
		z: number,
		sx: number,
		sy: number,
		sz: number,
		color: string,
		rot: { number }?
	)
		add(Shapes.oval(name, x, GROUND + y, z, sx, sy, sz, color, rot))
	end

	-- Rumpun daun: helai pipih menyebar, selang-seling tinggi dan kemiringan
	local function bush(x: number, y: number, z: number, size: number)
		for leaf = 0, 8 do
			local angle = math.rad(leaf * 40)
			local high = leaf % 2 == 0
			oval(
				"Daun",
				x + math.cos(angle) * size * 0.3,
				y + size * (if high then 0.45 else 0.25),
				z - math.sin(angle) * size * 0.3,
				size * 0.8,
				size * 0.1,
				size * 0.3,
				if leaf % 3 == 0 then "HijauSawah" else "HijauDaun",
				{ 0, leaf * 40, if high then 40 else 18 }
			)
		end
	end
	-- Bunga lima kelopak disederhanakan jadi dua lonjong bersilang + putik
	local function flower(
		name: string,
		x: number,
		y: number,
		z: number,
		size: number,
		color: string
	)
		for _, turn in { 0, 90 } do
			oval(name, x, y, z, size, size * 0.3, size * 0.42, color, { 0, turn, 0 })
		end
		oval(name, x, y + size * 0.14, z, size * 0.3, size * 0.2, size * 0.3, "EmasPrada")
	end

	add(Shapes.block("Tanah", 0, 0, SHIFT_Z, 128, GROUND, 128, "HijauSawah", "Grass"))

	-- Pagar keliling: tembok rendah + lis atas + tiang berpuncak tiap ±12,6 stud
	local function wall(x: number, z: number, sx: number, sz: number)
		add(box("Pagar", x, 0, z, sx, 4, sz, "BataMerah", "Brick"))
		deco(box("PuncakPagar", x, 4, z, sx + 0.2, 0.4, sz + 0.2, "BatuParas", "Slate"))
	end
	local function post(x: number, z: number)
		add(box("Pagar", x, 0, z, 2, 5, 2, "BataMerah", "Brick"))
		deco(box("PuncakPagar", x, 5, z, 2.4, 0.4, 2.4, "BatuParas", "Slate"))
		deco(box("PuncakPagar", x, 5.4, z, 1.4, 0.4, 1.4, "BatuParas", "Slate"))
		deco(ball("PuncakPagar", x, 5.8, z, 0.6, "BataMerah", "Brick"))
	end
	local depth, middle = FRONT - BACK, (FRONT + BACK) / 2
	wall(0, BACK, SIDE * 2, 1.2)
	wall(-SIDE, middle, 1.2, depth)
	wall(SIDE, middle, 1.2, depth)
	for _, side in { -1, 1 } do
		wall(side * (GATE + SIDE) / 2, FRONT, SIDE - GATE, 1.2)
	end
	for n = -3, 3 do
		local x = n * SIDE / 3
		post(x, BACK)
		if math.abs(x) > GATE then
			post(x, FRONT)
		end
	end
	for n = 1, 7 do
		local z = BACK + n * depth / 8
		post(-SIDE, z)
		post(SIDE, z)
	end
	post(-SIDE, FRONT)
	post(SIDE, FRONT)

	-- Gang masuk lurus dari jalan raya (z = 94) ke gerbang, plus gang samping pagar
	deco(box("Gang", 0, 0, 79, 6, 0.1, 31, "Aspal"))
	for z = 66, 92, 6 do
		deco(box("GarisGang", 0, 0.1, z, 0.15, 0.02, 3, "PutihKapur"))
	end
	for _, x in { -32.5, 32.5 } do
		deco(box("Gang", x, 0, 32.25, 3, 0.1, 124.5, "Aspal"))
		for z = -28, 92, 6 do
			deco(box("GarisGang", x, 0.1, z, 0.15, 0.02, 3, "PutihKapur"))
		end
	end

	-- Gerbang angkul-angkul
	for _, x in { -10, 10 } do
		add(box("Gerbang", x, 0, 62, 4, 12, 4, "BataMerah", "Brick"))
		deco(box("AlasGerbang", x, 0, 62, 4.4, 1.4, 4.4, "BatuParas", "Slate"))
		deco(box("AlasGerbang", x, 7.6, 62, 4.3, 0.5, 4.3, "BatuParas", "Slate"))
		deco(box("AlasGerbang", x, 11.4, 62, 4.6, 0.6, 4.6, "BatuParas", "Slate"))
	end
	add(box("Gerbang", 0, 12, 62, 24, 1.2, 3, "BataMerah", "Brick"))
	add(box("Atap", 0, 13.2, 62, 26, 1, 4, "BataMerah", "Brick"))
	add(box("Atap", 0, 14.2, 62, 18, 1, 3.2, "BataMerah", "Brick"))
	add(box("Atap", 0, 15.2, 62, 10, 0.8, 2.4, "BataMerah", "Brick"))
	deco(ball("Mahkota", 0, 16, 62, 1.4, "EmasPrada"))
	deco(box("LisGerbang", 0, 12.4, 63.55, 20, 0.35, 0.15, "EmasPrada"))

	-- Setapak
	deco(box("JalanSetapak", 0, 0, 42, 8, 0.12, 44, "BatuParas", "Slate"))
	for _, x in { -4.15, 4.15 } do
		deco(box("TepiSetapak", x, 0, 42, 0.3, 0.2, 44, "BataMerah", "Brick"))
	end

	-- Lentera taman
	local function lantern(x: number, z: number)
		deco(box("LampuTaman", x, 0, z, 1.2, 0.35, 1.2, "BatuParas", "Slate"))
		deco(box("LampuTaman", x, 0.35, z, 0.8, 0.35, 0.8, "BatuParas", "Slate"))
		deco(tube("LampuTaman", x, 0.7, z, 0.32, 3.6, "Aspal"))
		deco(tube("LampuTaman", x, 4.3, z, 0.65, 0.2, "EmasPrada"))
		deco(box("KacaLampu", x, 4.5, z, 0.8, 0.95, 0.8, "PanelKrem")).alpha = 0.15
		for _, dx in { -0.42, 0.42 } do
			for _, dz in { -0.42, 0.42 } do
				deco(box("LampuTaman", x + dx, 4.5, z + dz, 0.12, 0.95, 0.12, "Aspal"))
			end
		end
		deco(box("LampuTaman", x, 5.45, z, 1.4, 0.2, 1.4, "Aspal"))
		deco(box("LampuTaman", x, 5.65, z, 0.8, 0.25, 0.8, "Aspal"))
		deco(ball("LampuTaman", x, 5.9, z, 0.35, "EmasPrada"))
	end
	for _, x in { -5.5, 5.5 } do
		for _, z in { 30, 54 } do
			lantern(x, z)
		end
		-- Petak bunga di tepi setapak
		deco(box("Taman", x, 0, 45, 2.3, 0.35, 12.3, "BatuParas", "Slate"))
		deco(box("Taman", x, 0, 45, 1.9, 0.45, 11.9, "KayuJati", "Wood"))
		for n = 0, 3 do
			local z = 40.5 + n * 3
			bush(x, 0.35, z, 1.3)
			flower("Bunga", x, 1.2, z, 0.9, if n % 2 == 0 then "OranyeSenja" else "PutihKapur")
		end
	end

	-- Pohon kamboja di dua sisi depan: batang bercabang tiga, daun, dan bunga
	for _, x in { -24, 24 } do
		local z = 52
		add(tube("Batang", x, 0, z, 1.1, 3.2, "KayuJati", "Wood"))
		for _, branch in { { 1, 0 }, { -1, 0 }, { 0, -1 } } do
			local dx, dz = branch[1], branch[2]
			local limb =
				deco(tube("Batang", x + dx * 0.85, 2.7, z + dz * 0.85, 0.6, 3, "KayuJati", "Wood"))
			limb.rot = { dz * 35, 0, -dx * 35 }
			local tx, tz = x + dx * 1.8, z + dz * 1.8
			bush(tx, 4.8, tz, 2.6)
			flower("Kamboja", tx + 0.7, 6.4, tz + 0.5, 1, "PutihKapur")
			flower("Kamboja", tx - 0.6, 6.1, tz - 0.7, 0.9, "PutihKapur")
		end
	end

	-- Bangku taman berbilah
	for _, x in { -17.2, -10.8 } do
		deco(box("Bangku", x, 0, 34, 0.35, 0.62, 1.5, "KayuJati", "Wood"))
		deco(box("Bangku", x, 0.82, 33.4, 0.35, 0.9, 0.3, "KayuJati", "Wood"))
		deco(box("Bangku", x, 1.7, 34, 0.45, 0.18, 1.6, "KayuJati", "Wood"))
		deco(box("Bangku", x, 0.82, 33, 0.3, 1.7, 0.2, "KayuJati", "Wood"))
	end
	for _, dz in { -0.5, 0, 0.5 } do
		deco(box("Bangku", -14, 0.62, 34 + dz, 7, 0.18, 0.4, "KayuJati", "Wood"))
	end
	for _, y in { 1.35, 2 } do
		deco(box("Bangku", -14, y, 33.05, 7, 0.45, 0.18, "KayuJati", "Wood"))
	end

	-- Kebun kecil
	deco(box("Kebun", 16, 0, 37, 9, 0.6, 2.2, "KayuJati", "Wood"))
	deco(box("Kebun", 16, 0.6, 37, 8.6, 0.1, 1.8, "Aspal"))
	for n = -3, 3, 2 do
		bush(16 + n * 1.2, 0.6, 37, 1.7)
	end

	-- Area jemur di belakang gedung
	deco(box("LantaiJemur", -6, 0, -29.5, 26, 0.12, 10, "BatuParas", "Slate"))
	for row, rowZ in { -27, -32 } do
		for _, x in { -16, 4 } do
			deco(tube("Jemuran", x, 0, rowZ, 0.35, 5, "KayuJati", "Wood"))
			deco(box("Jemuran", x, 4.7, rowZ, 0.3, 0.3, 1.8, "KayuJati", "Wood"))
		end
		deco(box("Jemuran", -6, 4.8, rowZ, 20, 0.12, 0.12, "Aspal"))
		for n, color in { "BiruLaut", "PutihKapur", "OranyeSenja", "BataMerah" } do
			local x = -15 + n * 3.6 + row
			deco(box("Cucian", x, 2.8, rowZ, 1.8, 2, 0.15, color))
			for _, dx in { -0.6, 0.6 } do
				deco(box("Jepitan", x + dx, 4.65, rowZ, 0.18, 0.45, 0.3, "KayuJati", "Wood"))
			end
		end
	end
	-- Ember dan keranjang cucian
	for n, color in { "BiruLaut", "BataMerah" } do
		deco(tube("Ember", 9 + n * 2, 0, -28, 1.6, 1.2, color))
	end
	deco(box("Keranjang", 13, 0, -32, 2, 1.4, 1.6, "KayuJati", "Wood"))

	-- Loket: ambil sewa & ganti nama dari dalam; pemain muncul di sini
	local x, z = LOKET_X, LOKET_Z
	add(box("LantaiPos", x, 0, z, 10, 0.4, 9, "BatuParas", "Slate"))
	add(box("DindingPos", x, 0.4, z + 4.25, 10, 3, 0.5, "BataMerah", "Brick"))
	for _, dx in { -4.75, 4.75 } do
		add(box("DindingPos", x + dx, 0.4, z - 0.25, 0.5, 3, 8.5, "BataMerah", "Brick"))
		deco(box("LisPos", x + dx, 3.4, z - 0.25, 0.8, 0.2, 8.5, "KayuJati", "Wood"))
	end
	deco(box("MejaLoket", x, 3.4, z + 4, 10.4, 0.3, 1.8, "KayuJati", "Wood"))
	for _, dx in { -4.75, 4.75 } do
		for _, dz in { -4.25, 4.25 } do
			deco(box("TiangPos", x + dx, 0.4, z + dz, 0.5, 7.4, 0.5, "KayuJati", "Wood"))
		end
	end
	-- Jendela loket: dua daun kaca di pinggir, tengahnya terbuka
	for _, dx in { -3.3, 3.3 } do
		deco(box("KacaPos", x + dx, 3.7, z + 4.3, 2.4, 3.3, 0.15, "BiruLaut")).alpha = 0.55
		deco(box("KusenPos", x + dx / 3.3 * 2.05, 3.7, z + 4.3, 0.2, 3.3, 0.3, "KayuJati", "Wood"))
	end
	deco(box("KusenPos", x, 7, z + 4.3, 10, 0.3, 0.4, "KayuJati", "Wood"))
	deco(box("PapanLoket", x, 7.3, z + 4.45, 9, 1.9, 0.4, "KayuJati", "Wood"))
	deco(box("LisPos", x, 7.8, z - 4.25, 10, 0.4, 0.5, "KayuJati", "Wood"))
	deco(box("Atap", x, 9.2, z, 11.6, 0.6, 10.6, "BataMerah", "Brick"))
	deco(box("Atap", x, 9.8, z, 8.6, 0.7, 7.6, "BataMerah", "Brick"))
	deco(box("Atap", x, 10.5, z, 5, 0.7, 4, "BataMerah", "Brick"))
	deco(ball("Mahkota", x, 11.2, z, 0.9, "EmasPrada"))
	deco(box("TaliLampu", x, 8, z, 0.12, 1.2, 0.12, "Aspal"))
	deco(box("KacaLampu", x, 7.2, z, 0.9, 0.8, 0.9, "PanelKrem")).alpha = 0.15
	-- Kotak sewa dan buku tamu di atas meja loket
	deco(box("KotakSewa", x - 2.8, 3.7, z + 3.8, 2, 1.1, 1.3, "KayuJati", "Wood"))
	deco(box("LisPos", x - 2.8, 4.8, z + 3.8, 2.2, 0.2, 1.5, "EmasPrada"))
	deco(box("CelahSurat", x - 2.8, 4.4, z + 3.1, 1.2, 0.2, 0.1, "Aspal"))
	deco(box("BukuNama", x + 2.8, 3.7, z + 3.8, 1.8, 0.35, 1.4, "BataMerah"))
	deco(box("LisPos", x + 2.8, 4.05, z + 3.8, 1.6, 0.08, 1.2, "PutihKapur"))
end
