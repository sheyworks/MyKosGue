--!strict
-- Bentuk 10 landmark dari part sederhana, sebagai data. Interpretasi bergaya, bukan replika.
-- Pura, patung, puri, dan gapura PERLU REVIEW BUDAYA sebelum rilis (AGENTS-visual.md).
-- shortcut: part biasa tanpa LOD siluet (maks ±200 per landmark), ganti model .rbxm kalau sudah ada.

local KosLayout = require("./KosLayout")

-- `size` selalu ukuran sumbu dunia; silinder berdiri tegak.
export type Part = KosLayout.Part & { shape: string? }
type Parts = { Part }

local LandmarkShapes = {}

-- Blok yang alasnya di ketinggian `y`
local function block(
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
	return {
		name = name,
		size = { sx, sy, sz },
		pos = { x, y + sy / 2, z },
		color = color,
		material = material or "SmoothPlastic",
		collide = true,
		tags = {},
	}
end
LandmarkShapes.block = block

local function add(parts: Parts, piece: Part): Part
	table.insert(parts, piece)
	return piece
end

-- Hiasan kecil: tidak menghalangi jalan.
local function deco(parts: Parts, piece: Part): Part
	piece.collide = false
	return add(parts, piece)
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
): Part
	local piece = block(name, x, y, z, width, height, width, color, material)
	piece.shape = "Cylinder"
	return piece
end

local function ball(
	name: string,
	x: number,
	y: number,
	z: number,
	width: number,
	color: string,
	material: string?
): Part
	local piece = block(name, x, y, z, width, width, width, color, material)
	piece.shape = "Ball"
	return piece
end

local function tree(parts: Parts, x: number, y: number, z: number, height: number)
	add(parts, tube("Batang", x, y, z, 2.5, height, "KayuJati", "Wood"))
	deco(parts, ball("Tajuk", x, y + height - 3, z, 10, "HijauSawah", "Grass"))
end

local function palm(parts: Parts, x: number, y: number, z: number)
	add(parts, tube("Batang", x, y, z, 1.6, 14, "KayuJati", "Wood"))
	for _, d in { { 4, 0 }, { -4, 0 }, { 0, 4 }, { 0, -4 } } do
		local sx, sz = if d[1] == 0 then 2 else 7, if d[2] == 0 then 2 else 7
		deco(parts, block("Daun", x + d[1], 13.4, z + d[2], sx, 0.6, sz, "HijauSawah", "Grass"))
	end
	deco(parts, ball("Kelapa", x, 12, z, 2.4, "AlangAlang"))
end

-- Atap bertumpuk yang makin kecil ke atas
local function tiers(
	parts: Parts,
	name: string,
	x: number,
	y: number,
	z: number,
	width: number,
	count: number,
	color: string
)
	for tier = 0, count - 1 do
		local size = width - tier * (width * 0.7 / count)
		add(parts, tube("TiangMeru", x, y + tier * 5, z, 2, 3.5, "KayuJati", "Wood"))
		add(parts, block(name, x, y + tier * 5 + 3.5, z, size, 1.5, size, color, "Wood"))
	end
	deco(parts, ball("Mahkota", x, y + count * 5, z, 2, "EmasPrada"))
end

-- Gapura belah: dua sisi dengan celah di tengah
local function splitGate(parts: Parts, x: number, y: number, z: number, gap: number)
	for _, side in { -1, 1 } do
		for step = 0, 3 do
			local width = 8 - step * 1.8
			add(
				parts,
				block(
					"Gapura",
					x + side * (gap / 2 + width / 2),
					y + step * 4,
					z,
					width,
					4,
					4,
					"BataMerah",
					"Brick"
				)
			)
		end
		deco(parts, ball("PuncakGapura", x + side * (gap / 2 + 1.3), y + 16, z, 2, "BatuParas"))
	end
end

local shapes: { [string]: (x: number, z: number) -> Parts } = {}
LandmarkShapes.list = shapes

function shapes.monumen(x, z)
	local parts: Parts = {}
	add(parts, block("Pelataran", x, 0, z, 76, 1, 76, "BatuParas", "Slate"))
	add(parts, block("Undak", x, 1, z, 52, 1.5, 52, "BataMerah", "Brick"))
	add(parts, block("Undak", x, 2.5, z, 44, 1.5, 44, "BatuParas", "Slate"))
	add(parts, block("Dasar", x, 4, z, 34, 9, 34, "BataMerah", "Brick"))
	add(parts, block("Lis", x, 13, z, 36, 1.5, 36, "PutihKapur"))
	for _, dx in { -12, -4, 4, 12 } do
		for _, dz in { -12, 12 } do
			add(parts, tube("Pilar", x + dx, 14.5, z + dz, 3, 14, "PutihKapur"))
			add(parts, tube("Pilar", x + dz, 14.5, z + dx, 3, 14, "PutihKapur"))
		end
	end
	add(parts, block("Balok", x, 28.5, z, 30, 2, 30, "BataMerah", "Brick"))
	add(parts, tube("Menara", x, 30.5, z, 14, 20, "BatuParas", "Slate"))
	tiers(parts, "AtapMonumen", x, 50.5, z, 24, 7, "BataMerah")
	-- Taman di empat sudut
	for _, dx in { -30, 30 } do
		for _, dz in { -30, 30 } do
			add(parts, block("Pot", x + dx, 1, z + dz, 8, 1.5, 8, "BatuParas", "Slate"))
			tree(parts, x + dx, 2.5, z + dz, 9)
			deco(parts, ball("Bunga", x + dx * 0.75, 1, z + dz, 3, "OranyeSenja"))
		end
	end
	return parts
end

function shapes.pasar(x, z)
	local parts: Parts = {}
	add(parts, block("Lantai", x, 0, z, 76, 1, 56, "BatuParas", "Slate"))
	for _, dx in { -36, -18, 18, 36 } do
		for _, dz in { -26, 26 } do
			add(parts, tube("Tiang", x + dx, 1, z + dz, 2.5, 13, "KayuJati", "Wood"))
		end
	end
	add(parts, block("TembokBelakang", x, 1, z - 27, 74, 8, 1, "BataMerah", "Brick"))
	add(parts, block("LantaiDua", x, 14, z, 76, 1, 56, "KayuJati", "Wood"))
	for _, dx in { -30, -15, 0, 15, 30 } do
		deco(parts, block("Jendela", x + dx, 17, z + 24, 8, 5, 1, "BiruLaut"))
	end
	add(parts, block("DindingAtas", x, 15, z, 70, 9, 46, "PutihKapur"))
	add(parts, block("Atap", x, 24, z, 76, 2, 56, "BataMerah", "Brick"))
	add(parts, block("Atap", x, 26, z, 60, 2, 42, "BataMerah", "Brick"))
	add(parts, block("Atap", x, 28, z, 42, 2, 26, "BataMerah", "Brick"))
	deco(parts, block("PapanPasar", x, 13, z + 27.4, 30, 3, 0.6, "EmasPrada"))
	-- Lapak di kiri & kanan lorong tengah
	local goods = { "OranyeSenja", "HijauSawah", "BataMerah", "EmasPrada" }
	local index = 0
	for _, dx in { -27, -12, 12, 27 } do
		for _, dz in { -15, 6 } do
			index += 1
			local color = goods[index % #goods + 1]
			add(parts, block("Lapak", x + dx, 1, z + dz, 10, 3, 6, "KayuJati", "Wood"))
			deco(parts, block("Tenda", x + dx, 8, z + dz, 11, 0.5, 8, color))
			for n = -1, 1 do
				deco(parts, ball("Dagangan", x + dx + n * 3, 4, z + dz, 2, color))
			end
		end
	end
	return parts
end

function shapes.bandara(x, z)
	local parts: Parts = {}
	local tx, tz = x - 40, z - 20
	add(parts, block("Landasan", x, 0, z + 30, 196, 0.3, 30, "Aspal", "Slate"))
	for n = -8, 8 do
		deco(parts, block("Marka", x + n * 11, 0.3, z + 30, 5, 0.1, 1, "PutihKapur"))
	end
	add(parts, block("LantaiTerminal", tx, 0, tz, 92, 0.5, 42, "BatuParas", "Slate"))
	add(parts, block("DindingBelakang", tx, 0.5, tz - 20, 90, 14, 1, "PutihKapur"))
	for _, side in { -1, 1 } do
		add(parts, block("DindingSamping", tx + side * 45, 0.5, tz, 1, 14, 40, "BiruLaut"))
	end
	for _, dx in { -45, -27, -9, 9, 27, 45 } do
		add(parts, tube("Tiang", tx + dx, 0.5, tz + 20, 2, 14, "PutihKapur"))
	end
	-- Atap bergelombang
	for n = -4, 4 do
		local height = if n % 2 == 0 then 17 else 14.5
		add(
			parts,
			block("AtapGelombang", tx + n * 10.5, height, tz, 11, 2, 46, "BataMerah", "Brick")
		)
	end
	for _, dx in { -30, -18, 18, 30 } do
		add(parts, block("Kursi", tx + dx, 0.5, tz - 6, 8, 2, 3, "KayuJati", "Wood"))
		deco(parts, block("Sandaran", tx + dx, 2.5, tz - 7.3, 8, 3, 0.5, "KayuJati", "Wood"))
	end
	add(parts, block("MejaCheckin", tx - 22, 0.5, tz - 15, 20, 3.5, 4, "KayuJati", "Wood"))
	deco(parts, block("PapanJadwal", tx + 22, 8, tz - 19, 22, 5, 0.5, "Aspal"))
	-- Menara pengawas
	add(parts, tube("Menara", x + 66, 0, z - 28, 9, 44, "BatuParas", "Slate"))
	add(parts, tube("Pengawas", x + 66, 44, z - 28, 18, 7, "BiruLaut"))
	add(parts, tube("AtapMenara", x + 66, 51, z - 28, 20, 2, "PutihKapur"))
	deco(parts, tube("Antena", x + 66, 53, z - 28, 0.6, 8, "Aspal"))
	-- Pesawat tanpa merek
	local px, pz = x + 40, z + 30
	add(parts, block("BadanPesawat", px, 3, pz, 34, 6, 6, "PutihKapur"))
	add(parts, ball("Hidung", px + 17, 3, pz, 6, "PutihKapur"))
	add(parts, block("Sayap", px, 4.5, pz, 8, 0.8, 19, "BiruLaut"))
	add(parts, block("EkorTegak", px - 15, 9, pz, 5, 7, 0.8, "OranyeSenja"))
	add(parts, block("EkorDatar", px - 15, 7, pz, 4, 0.8, 12, "BiruLaut"))
	for _, dz in { -2, 2 } do
		deco(parts, tube("Roda", px - 4, 0.3, pz + dz, 1.6, 2.7, "Aspal"))
	end
	deco(parts, tube("Roda", px + 12, 0.3, pz, 1.6, 2.7, "Aspal"))
	for n = -1, 1 do
		palm(parts, x + 20 + n * 14, 0, z - 36)
	end
	return parts
end

function shapes.pantai_kuta(x, z)
	local parts: Parts = {}
	add(parts, block("Pasir", x, 0, z, 78, 0.4, 158, "Pasir", "Sand"))
	for n = -3, 3 do
		deco(parts, block("Ombak", x - 36, 0.4, z + n * 21, 4, 0.5, 14, "PutihKapur"))
	end
	-- Menara penjaga pantai
	for _, dx in { -3, 3 } do
		for _, dz in { -3, 3 } do
			add(parts, tube("Kaki", x - 18 + dx, 0.4, z - 20 + dz, 1, 9, "KayuJati", "Wood"))
		end
	end
	add(parts, block("Dek", x - 18, 9.4, z - 20, 10, 1, 10, "KayuJati", "Wood"))
	add(parts, block("Gardu", x - 18, 10.4, z - 20, 8, 5, 8, "PutihKapur"))
	add(parts, block("AtapGardu", x - 18, 15.4, z - 20, 11, 1.5, 11, "OranyeSenja"))
	-- Kios sewa papan
	add(parts, block("Kios", x + 28, 0.4, z - 60, 14, 9, 12, "PutihKapur"))
	add(parts, block("AtapKios", x + 28, 9.4, z - 60, 18, 2, 16, "AlangAlang", "Wood"))
	local colors = { "OranyeSenja", "BiruLaut", "EmasPrada", "BataMerah", "HijauSawah" }
	for n, color in colors do
		add(parts, block("PapanSelancar", x + 14 + n * 4, 0.4, z - 48, 2, 9, 1, color))
	end
	-- Payung & kursi santai
	for n, dz in { 0, 24, 48, 66 } do
		local color = colors[n % #colors + 1]
		for _, dx in { -8, 18 } do
			add(parts, tube("TiangPayung", x + dx, 0.4, z + dz, 0.6, 7, "KayuJati", "Wood"))
			deco(parts, tube("Payung", x + dx, 7.4, z + dz, 10, 0.8, color))
			add(parts, block("KursiPantai", x + dx + 4, 0.4, z + dz, 3, 1.2, 7, "KayuJati", "Wood"))
		end
	end
	for _, dz in { -70, -40, -8, 20, 52, 72 } do
		palm(parts, x + 31, 0.4, z + dz)
	end
	return parts
end

-- Kompleks tertutup rapat: tidak bisa dimasuki.
local function sanctuary(parts: Parts, x: number, y: number, z: number, size: number)
	local half = size / 2 - 4
	for _, side in { -1, 1 } do
		add(
			parts,
			block("TembokPura", x, y, z + side * half, half * 2 + 2, 12, 2, "BataMerah", "Brick")
		)
		add(
			parts,
			block("TembokPura", x + side * half, y, z, 2, 12, half * 2 + 2, "BataMerah", "Brick")
		)
		add(
			parts,
			block("LisTembok", x, y + 12, z + side * half, half * 2 + 4, 1, 3, "BatuParas", "Slate")
		)
		add(
			parts,
			block("LisTembok", x + side * half, y + 12, z, 3, 1, half * 2 + 4, "BatuParas", "Slate")
		)
		for _, other in { -1, 1 } do
			add(
				parts,
				block(
					"PilarSudut",
					x + side * half,
					y,
					z + other * half,
					4,
					15,
					4,
					"BatuParas",
					"Slate"
				)
			)
		end
	end
	-- Gerbang tertutup di sisi depan
	add(parts, block("PintuTertutup", x, y, z + half, 8, 14, 3, "KayuJati", "Wood"))
	add(parts, block("AtapPintu", x, y + 14, z + half, 11, 2, 5, "Aspal", "Wood"))
end

function shapes.pura_karang(x, z)
	local parts: Parts = {}
	add(parts, block("Laut", x, 0, z, 80, 0.3, 80, "BiruLaut"))
	add(parts, block("Karang", x, 0.3, z, 78, 3, 78, "BatuParas", "Slate"))
	add(parts, block("KarangAtas", x, 3.3, z, 76, 3, 76, "BatuParas", "Slate"))
	for n = -2, 2 do
		deco(parts, ball("Batu", x + n * 15, 0, z + 34, 8, "BatuParas", "Slate"))
		deco(parts, ball("Batu", x + n * 15, 0, z - 34, 8, "BatuParas", "Slate"))
		deco(parts, block("Ombak", x + n * 15, 0.3, z + 38, 9, 0.4, 2, "PutihKapur"))
	end
	local top = 6.3
	sanctuary(parts, x, top, z, 80)
	tiers(parts, "Ijuk", x - 8, top, z - 6, 18, 7, "Aspal")
	tiers(parts, "Ijuk", x + 10, top, z + 4, 12, 3, "Aspal")
	tiers(parts, "Ijuk", x + 10, top, z - 14, 10, 3, "Aspal")
	return parts
end

function shapes.pura_danau(x, z)
	local parts: Parts = {}
	add(parts, block("Alas", x, 0, z, 76, 2, 76, "HijauSawah", "Grass"))
	sanctuary(parts, x, 2, z, 80)
	tiers(parts, "Ijuk", x - 8, 2, z - 6, 22, 11, "Aspal")
	tiers(parts, "Ijuk", x + 14, 2, z + 6, 14, 7, "Aspal")
	tiers(parts, "Ijuk", x + 14, 2, z - 18, 10, 3, "Aspal")
	for n = -2, 2 do
		deco(parts, ball("Semak", x + n * 14, 2, z + 31, 5, "HijauSawah", "Grass"))
	end
	return parts
end

function shapes.sawah_subak(x, z)
	local parts: Parts = {}
	add(parts, block("Jalur", x, 0, z + 62, 150, 0.4, 6, "Pasir", "Sand"))
	for step = 0, 5 do
		local height = 1 + step * 2
		local width = 148 - step * 16
		-- Tiga petak per undak, tengah menjorok: kesan melengkung
		for lane = -1, 1 do
			local bend = if lane == 0 then 6 else 0
			local cx = x + lane * width / 3
			local cz = z + 48 - step * 18 + bend - 6
			add(parts, block("Teras", cx, 0, cz, width / 3, height, 18, "HijauSawah", "Grass"))
			add(
				parts,
				block("Pematang", cx, height, cz + 8.5, width / 3, 0.8, 1, "KayuJati", "Wood")
			)
			deco(parts, block("Air", cx, height, cz, width / 3 - 4, 0.1, 14, "BiruLaut"))
			for _, row in { -4, 2 } do
				deco(
					parts,
					block(
						"Padi",
						cx,
						height,
						cz + row,
						width / 3 - 8,
						1.2,
						2,
						"HijauSawah",
						"Grass"
					)
				)
			end
		end
	end
	-- Saung petani
	for _, dx in { -4, 4 } do
		for _, dz in { -3, 3 } do
			add(parts, tube("TiangSaung", x + 56 + dx, 0, z + 62 + dz, 0.8, 7, "KayuJati", "Wood"))
		end
	end
	add(parts, block("Bale", x + 56, 2, z + 62, 10, 0.8, 8, "KayuJati", "Wood"))
	add(parts, block("AtapSaung", x + 56, 7, z + 62, 13, 2, 11, "AlangAlang", "Wood"))
	for _, dx in { -70, -48, 70 } do
		palm(parts, x + dx, 0, z + 54)
	end
	return parts
end

function shapes.hutan_wanara(x, z)
	local parts: Parts = {}
	add(parts, block("Tanah", x, 0, z, 156, 0.3, 156, "HijauSawah", "Grass"))
	add(parts, block("JalanSetapak", x, 0.3, z, 10, 0.2, 154, "Pasir", "Sand"))
	for _, dx in { -62, -34, 34, 62 } do
		for _, dz in { -58, -20, 20, 58 } do
			tree(parts, x + dx, 0.3, z + dz, 14 + (math.abs(dx + dz) % 3) * 3)
		end
	end
	-- Beringin raksasa dengan akar gantung
	add(parts, tube("BatangBeringin", x - 38, 0.3, z - 40, 12, 34, "KayuJati", "Wood"))
	for _, d in { { 0, 0, 38 }, { 14, 6, 26 }, { -14, -4, 26 }, { 4, -14, 24 } } do
		deco(
			parts,
			ball("TajukBeringin", x - 38 + d[1], 26, z - 40 + d[2], d[3], "HijauSawah", "Grass")
		)
	end
	for _, d in { { 10, 8 }, { -10, 6 }, { 8, -10 }, { -8, -9 }, { 14, -2 } } do
		deco(
			parts,
			tube("AkarGantung", x - 38 + d[1], 8, z - 40 + d[2], 0.8, 24, "KayuJati", "Wood")
		)
	end
	-- Jembatan batu di atas sungai kecil
	deco(parts, block("Sungai", x, 0.5, z + 36, 154, 0.2, 12, "BiruLaut"))
	add(parts, block("Jembatan", x, 0.7, z + 36, 12, 0.8, 16, "BatuParas", "Slate"))
	for _, side in { -1, 1 } do
		add(parts, block("Pagar", x + side * 6.5, 0.7, z + 36, 1, 3, 16, "BatuParas", "Slate"))
	end
	-- Monyet duduk
	for _, d in { { 8, 10 }, { -9, -6 }, { 12, 48 }, { -7, 36 }, { 20, -30 }, { -22, 22 } } do
		deco(parts, ball("Monyet", x + d[1], 0.5, z + d[2], 2.2, "KayuJati"))
		deco(parts, ball("KepalaMonyet", x + d[1], 2.4, z + d[2], 1.4, "AlangAlang"))
	end
	return parts
end

function shapes.puri_agung(x, z)
	local parts: Parts = {}
	add(parts, block("Pelataran", x, 0, z, 86, 1, 76, "BatuParas", "Slate"))
	-- Tembok keliling, depan terbuka lewat gapura belah
	add(parts, block("Tembok", x, 1, z - 37, 86, 6, 2, "BataMerah", "Brick"))
	for _, side in { -1, 1 } do
		add(parts, block("Tembok", x + side * 42, 1, z, 2, 6, 72, "BataMerah", "Brick"))
		add(parts, block("Tembok", x + side * 26, 1, z + 37, 32, 6, 2, "BataMerah", "Brick"))
	end
	splitGate(parts, x, 1, z + 35, 6)
	-- Bale beratap tumpuk
	local bx, bz = x - 22, z - 18
	add(parts, block("LantaiBale", bx, 1, bz, 28, 2, 22, "BataMerah", "Brick"))
	for _, dx in { -12, 0, 12 } do
		for _, dz in { -9, 9 } do
			add(parts, tube("TiangBale", bx + dx, 3, bz + dz, 1.4, 9, "KayuJati", "Wood"))
		end
	end
	add(parts, block("AtapBale", bx, 12, bz, 34, 2, 28, "AlangAlang", "Wood"))
	add(parts, block("AtapBale", bx, 14, bz, 24, 2, 18, "AlangAlang", "Wood"))
	add(parts, block("AtapBale", bx, 16, bz, 14, 2, 10, "AlangAlang", "Wood"))
	-- Panggung tari
	local sx, sz = x + 20, z - 8
	add(parts, block("Panggung", sx, 1, sz, 30, 2, 22, "KayuJati", "Wood"))
	for _, dx in { -14, 14 } do
		for _, dz in { -10, 10 } do
			add(parts, tube("TiangPanggung", sx + dx, 3, sz + dz, 1.6, 13, "EmasPrada"))
		end
	end
	add(parts, block("AtapPanggung", sx, 16, sz, 34, 2, 26, "AlangAlang", "Wood"))
	add(parts, block("AtapPanggung", sx, 18, sz, 22, 2, 16, "AlangAlang", "Wood"))
	deco(parts, block("Tirai", sx, 3, sz - 10, 26, 10, 0.5, "BataMerah"))
	for _, dx in { -30, -12, 12, 30 } do
		add(parts, block("Pot", x + dx, 1, z + 28, 4, 2, 4, "BatuParas", "Slate"))
		deco(parts, ball("Kamboja", x + dx, 3, z + 28, 5, "PutihKapur"))
	end
	return parts
end

-- Desain sendiri dari balok bertumpuk (bukan replika patung mana pun).
function shapes.garuda_bukit(x, z)
	local parts: Parts = {}
	-- Undakan rendah: bisa didaki dari sisi mana pun
	for step = 0, 7 do
		local size = 96 - step * 6
		add(parts, block("Bukit", x, step * 1.75, z, size, 1.75, size, "HijauSawah", "Grass"))
	end
	add(parts, block("Landasan", x, 14, z, 40, 10, 40, "BatuParas", "Slate"))
	add(parts, block("Landasan", x, 24, z, 28, 6, 28, "PutihKapur"))
	for _, side in { -1, 1 } do
		add(parts, tube("Kaki", x + side * 5, 30, z, 6, 14, "OranyeSenja"))
		deco(parts, block("Cakar", x + side * 5, 30, z + 4, 6, 2, 6, "EmasPrada"))
	end
	add(parts, block("Badan", x, 44, z, 18, 28, 12, "EmasPrada"))
	add(parts, ball("Dada", x, 52, z + 3, 15, "EmasPrada"))
	add(parts, block("Leher", x, 72, z, 8, 8, 8, "EmasPrada"))
	add(parts, ball("Kepala", x, 78, z, 13, "EmasPrada"))
	add(parts, block("Paruh", x, 82, z + 8, 4, 4, 7, "OranyeSenja"))
	for _, side in { -1, 1 } do
		deco(parts, ball("Mata", x + side * 3, 84, z + 5, 2, "Aspal"))
	end
	for n = -1, 1 do
		add(parts, block("Jambul", x + n * 4, 90, z, 3, 8 - math.abs(n) * 3, 3, "BataMerah"))
	end
	for _, side in { -1, 1 } do
		-- Sayap terbuka: bilah makin tinggi ke luar, lalu bulu menggantung
		for step = 1, 7 do
			local wx = x + side * (6 + step * 5)
			local bottom = 50 + step * 5
			add(parts, block("Sayap", wx, bottom, z, 5, 16, 4, "EmasPrada"))
			deco(parts, block("Bulu", wx, bottom - 10 + step, z, 3.5, 10 - step, 2, "OranyeSenja"))
		end
		add(parts, block("Ekor", x + side * 6, 30, z - 9, 6, 16, 3, "BataMerah"))
	end
	add(parts, block("Ekor", x, 26, z - 9, 6, 20, 3, "EmasPrada"))
	for _, dx in { -38, 38 } do
		for _, dz in { -38, 0, 38 } do
			tree(parts, x + dx, 7, z + dz, 8)
		end
	end
	return parts
end

return LandmarkShapes
