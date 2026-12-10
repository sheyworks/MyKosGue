--!strict
-- Halaman plot: tanah, pagar keliling, gerbang angkul-angkul, setapak, taman, dan perabot halaman.
-- Jalur & titik aktivitas NPC (Rules/Npc) dibiarkan kosong.

local Shapes = require("./Shapes")

local GROUND = 0.4
local EDGE = 63 -- garis pagar, plot 128 x 128
local GATE = 12 -- setengah lebar bukaan (sampai tepi luar pilar gerbang)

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

	add(Shapes.block("Tanah", 0, 0, 0, 128, GROUND, 128, "HijauSawah", "Grass"))

	-- Pagar keliling: tembok rendah + lis atas + tiang tiap ±12,6 stud
	local function wall(x: number, z: number, sx: number, sz: number)
		add(box("Pagar", x, 0, z, sx, 4, sz, "BataMerah", "Brick"))
		deco(box("Pagar", x, 4, z, sx + 0.2, 0.4, sz + 0.2, "BatuParas", "Slate"))
	end
	local function post(x: number, z: number)
		add(box("Pagar", x, 0, z, 2, 5, 2, "BataMerah", "Brick"))
		deco(box("PuncakPagar", x, 5, z, 2, 0.6, 2, "BatuParas", "Slate"))
	end
	wall(0, -EDGE, EDGE * 2, 1.2)
	wall(-EDGE, 0, 1.2, EDGE * 2)
	wall(EDGE, 0, 1.2, EDGE * 2)
	local front = EDGE - GATE
	for _, side in { -1, 1 } do
		wall(side * (GATE + front / 2), EDGE, front, 1.2)
	end
	for n = -5, 5 do
		local at = n * EDGE / 5
		post(at, -EDGE)
		if math.abs(at) > GATE then
			post(at, EDGE)
		end
		if math.abs(n) < 5 then
			post(-EDGE, at)
			post(EDGE, at)
		end
	end

	-- Gerbang angkul-angkul
	for _, x in { -10, 10 } do
		add(box("Gerbang", x, 0, 62, 4, 12, 4, "BataMerah", "Brick"))
		deco(box("AlasGerbang", x, 0, 62, 4, 1.4, 4, "BatuParas", "Slate"))
	end
	add(box("Gerbang", 0, 12, 62, 24, 1.2, 3, "BataMerah", "Brick"))
	add(box("Atap", 0, 13.2, 62, 26, 1, 4, "BataMerah", "Brick"))
	add(box("Atap", 0, 14.2, 62, 18, 1, 3.2, "BataMerah", "Brick"))
	add(box("Atap", 0, 15.2, 62, 10, 0.8, 2.4, "BataMerah", "Brick"))
	deco(ball("Mahkota", 0, 16, 62, 1.4, "EmasPrada"))

	-- Setapak & lampu taman
	deco(box("JalanSetapak", 0, 0, 42, 8, 0.12, 44, "BatuParas", "Slate"))
	for _, x in { -5.5, 5.5 } do
		for _, z in { 30, 54 } do
			deco(tube("LampuTaman", x, 0, z, 0.4, 5.5, "Aspal"))
			deco(ball("LampuTaman", x, 5.5, z, 1.1, "EmasPrada"))
		end
		-- Petak bunga di tepi setapak
		deco(box("Taman", x, 0, 45, 2, 0.4, 12, "HijauSawah", "Grass"))
		for n = 0, 3 do
			local color = if n % 2 == 0 then "OranyeSenja" else "PutihKapur"
			deco(ball("Bunga", x, 0.4, 40.5 + n * 3, 0.9, color))
		end
	end

	-- Pohon kamboja di dua sisi depan
	for _, x in { -24, 24 } do
		add(tube("Batang", x, 0, 52, 1, 5, "KayuJati", "Wood"))
		deco(ball("Tajuk", x, 3.6, 52, 6, "HijauSawah", "Grass"))
		for _, d in { { -2.4, 0 }, { 2.4, 0 }, { 0, -2.4 }, { 0, 2.4 } } do
			deco(ball("Kamboja", x + d[1], 6.8, 52 + d[2], 1.2, "PutihKapur"))
		end
	end

	-- Bangku taman & kebun kecil
	for _, x in { -17, -11 } do
		deco(box("Bangku", x, 0, 34, 0.4, 0.62, 1.4, "KayuJati", "Wood"))
	end
	deco(box("Bangku", -14, 0.62, 34, 7, 0.2, 1.4, "KayuJati", "Wood"))
	deco(box("Bangku", -14, 0.82, 33.1, 7, 1.5, 0.25, "KayuJati", "Wood"))
	deco(box("Kebun", 16, 0, 37, 9, 0.5, 2.2, "KayuJati", "Wood"))
	for n = -3, 3, 2 do
		deco(ball("Tanaman", 16 + n * 1.2, 0.5, 37, 1.5, "HijauSawah", "Grass"))
	end

	-- Jemuran di halaman belakang
	for _, x in { -16, -2 } do
		deco(tube("Jemuran", x, 0, -40, 0.35, 5, "KayuJati", "Wood"))
	end
	deco(box("Jemuran", -9, 4.8, -40, 14, 0.12, 0.12, "Aspal"))
	for n, color in { "BiruLaut", "PutihKapur", "OranyeSenja", "BataMerah" } do
		deco(box("Cucian", -15 + n * 2.6, 2.8, -40, 1.8, 2, 0.15, color))
	end

	-- Kotak sewa
	add(box("KotakSewa", 12, 0, 48, 3, 4, 3, "KayuJati", "Wood"))
	deco(box("AtapKotak", 12, 4, 48, 3.6, 0.5, 3.6, "BataMerah", "Brick"))
	deco(box("CelahSurat", 12, 2.8, 49.55, 1.8, 0.25, 0.1, "EmasPrada"))
end
