--!strict
-- Greybox Kota Dewata sebagai data: tanah, air, jalan, halte, dan blok landmark kasar.
-- Desain pura, patung, dan puri PERLU REVIEW BUDAYA sebelum rilis (AGENTS-visual.md).

-- Config dioper sebagai argumen supaya modul ini bisa dites tanpa Roblox.
local KosLayout = require("./KosLayout")

export type Group = {
	name: string,
	parts: { KosLayout.Part },
	landmark: string?,
	persistent: boolean?,
	noBuild: boolean?,
}

local function part(
	name: string,
	size: { number },
	pos: { number },
	color: string,
	material: string
): KosLayout.Part
	return {
		name = name,
		size = size,
		pos = pos,
		color = color,
		material = material,
		collide = true,
		tags = {},
	}
end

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
): KosLayout.Part
	return part(name, { sx, sy, sz }, { x, y + sy / 2, z }, color, material or "SmoothPlastic")
end

local shapes: { [string]: (x: number, z: number) -> { KosLayout.Part } } = {}

function shapes.monumen(x, z)
	return {
		block("Pelataran", x, 0, z, 70, 2, 70, "BatuParas", "Slate"),
		block("Dasar", x, 2, z, 36, 10, 36, "BataMerah", "Brick"),
		block("Badan", x, 12, z, 20, 30, 20, "BatuParas", "Slate"),
		block("Menara", x, 42, z, 8, 40, 8, "PutihKapur"),
		block("Puncak", x, 82, z, 4, 6, 4, "EmasPrada"),
	}
end

function shapes.pasar(x, z)
	local parts = { block("Lantai", x, 0, z, 76, 1, 56, "BatuParas", "Slate") }
	-- Terbuka: bisa dimasuki
	for _, dx in { -34, 0, 34 } do
		for _, dz in { -24, 24 } do
			table.insert(parts, block("Tiang", x + dx, 1, z + dz, 3, 14, 3, "KayuJati", "Wood"))
		end
	end
	table.insert(parts, block("Atap", x, 15, z, 76, 2, 56, "BataMerah", "Brick"))
	for _, dx in { -20, 20 } do
		table.insert(parts, block("Lapak", x + dx, 1, z, 12, 3, 6, "AlangAlang", "Wood"))
	end
	return parts
end

function shapes.bandara(x, z)
	return {
		block("Landasan", x, 0, z + 30, 196, 0.3, 30, "Aspal", "Slate"),
		block("Terminal", x - 40, 0, z - 20, 90, 20, 40, "PutihKapur"),
		block("AtapTerminal", x - 40, 20, z - 20, 96, 3, 46, "BataMerah", "Brick"),
		block("Menara", x + 60, 0, z - 25, 10, 44, 10, "BatuParas", "Slate"),
		block("Pengawas", x + 60, 44, z - 25, 18, 8, 18, "BiruLaut"),
	}
end

function shapes.pantai_kuta(x, z)
	local parts = { block("Pasir", x, 0, z, 78, 0.4, 158, "Pasir", "Sand") }
	table.insert(parts, block("PosSelancar", x, 0.4, z - 40, 16, 10, 12, "PutihKapur"))
	table.insert(parts, block("AtapPos", x, 10.4, z - 40, 20, 2, 16, "AlangAlang", "Wood"))
	for n = -1, 1 do
		table.insert(parts, block("Papan", x + n * 6, 0.4, z + 30, 2, 9, 1, "OranyeSenja"))
	end
	return parts
end

-- Kompleks tertutup rapat: tidak bisa dimasuki.
local function sanctuary(x: number, z: number, size: number, base: string): { KosLayout.Part }
	local half = size / 2 - 4
	local parts = { block("Alas", x, 0, z, size - 4, 2, size - 4, base, "Slate") }
	for _, side in { -1, 1 } do
		table.insert(
			parts,
			block("TembokPura", x, 2, z + side * half, half * 2 + 2, 12, 2, "BataMerah", "Brick")
		)
		table.insert(
			parts,
			block("TembokPura", x + side * half, 2, z, 2, 12, half * 2 + 2, "BataMerah", "Brick")
		)
	end
	-- Menara bertingkat yang terlihat dari luar
	for tier = 0, 4 do
		local width = 18 - tier * 3
		table.insert(parts, block("Tiang", x, 2 + tier * 7, z, 3, 5, 3, "KayuJati", "Wood"))
		table.insert(parts, block("Ijuk", x, 7 + tier * 7, z, width, 2, width, "Aspal", "Wood"))
	end
	return parts
end

function shapes.pura_karang(x, z)
	return sanctuary(x, z, 80, "BatuParas")
end

function shapes.pura_danau(x, z)
	return sanctuary(x, z, 80, "HijauSawah")
end

function shapes.sawah_subak(x, z)
	local parts = {}
	for step = 0, 4 do
		table.insert(
			parts,
			block(
				"Teras",
				x,
				step * 2,
				z - step * 12,
				150 - step * 14,
				2,
				26,
				"HijauSawah",
				"Grass"
			)
		)
	end
	table.insert(parts, block("Jalur", x, 0, z + 45, 150, 0.4, 6, "Pasir", "Sand"))
	return parts
end

function shapes.hutan_wanara(x, z)
	local parts = { block("Tanah", x, 0, z, 156, 0.3, 156, "HijauSawah", "Grass") }
	for _, dx in { -55, -18, 22, 58 } do
		for _, dz in { -52, -8, 46 } do
			table.insert(parts, block("Batang", x + dx, 0, z + dz, 5, 16, 5, "KayuJati", "Wood"))
			table.insert(
				parts,
				block("Tajuk", x + dx, 16, z + dz, 22, 12, 22, "HijauSawah", "Grass")
			)
		end
	end
	return parts
end

function shapes.puri_agung(x, z)
	return {
		block("Pelataran", x, 0, z, 86, 1, 76, "BatuParas", "Slate"),
		block("Bale", x - 22, 1, z - 18, 30, 12, 24, "BataMerah", "Brick"),
		block("AtapBale", x - 22, 13, z - 18, 36, 4, 30, "AlangAlang", "Wood"),
		block("Panggung", x + 20, 1, z + 12, 30, 3, 22, "KayuJati", "Wood"),
		block("AtapPanggung", x + 20, 18, z + 12, 36, 3, 28, "AlangAlang", "Wood"),
		block("TiangKiri", x + 6, 4, z + 3, 2, 14, 2, "EmasPrada"),
		block("TiangKanan", x + 34, 4, z + 3, 2, 14, 2, "EmasPrada"),
	}
end

-- Desain sendiri dari balok bertumpuk (bukan replika patung mana pun).
function shapes.garuda_bukit(x, z)
	local parts = {
		block("Bukit", x, 0, z, 96, 14, 96, "HijauSawah", "Grass"),
		block("Landasan", x, 14, z, 40, 16, 40, "BatuParas", "Slate"),
		block("Badan", x, 30, z, 14, 44, 12, "EmasPrada"),
		block("Kepala", x, 74, z, 12, 12, 14, "EmasPrada"),
		block("Paruh", x, 76, z + 10, 4, 5, 6, "OranyeSenja"),
		block("Jambul", x, 86, z, 4, 8, 4, "BataMerah"),
	}
	for _, side in { -1, 1 } do
		for step = 1, 4 do
			table.insert(
				parts,
				block(
					"Sayap",
					x + side * (7 + step * 8 - 4),
					40 + step * 8,
					z,
					8,
					26 - step * 3,
					5,
					"EmasPrada"
				)
			)
		end
	end
	return parts
end

local CityLayout = {}

function CityLayout.build(
	stopList: { any },
	landmarks: { [string]: any },
	roadRects: { any }
): { Group }
	local ground: { KosLayout.Part } = {
		block("TanahKota", 0, -4, 0, 2048, 4, 2048, "HijauSawah", "Grass"),
		block("PantaiBarat", -895, 0, 0, 110, 0.1, 2048, "Pasir", "Sand"),
		block("LautBarat", -987, 0, 0, 74, 0.15, 2048, "BiruLaut"),
		block("PantaiSelatan", 0, 0, 915, 2048, 0.1, 60, "Pasir", "Sand"),
		block("LautSelatan", 0, 0, 985, 2048, 0.15, 78, "BiruLaut"),
		block("Danau", 0, 0, -942, 600, 0.15, 164, "BiruLaut"),
	}

	local roads: { KosLayout.Part } = {}
	for _, rect in roadRects do
		table.insert(
			roads,
			block("Jalan", rect.x, 0, rect.z, rect.w, 0.2, rect.d, "Aspal", "Slate")
		)
	end

	local stops: { KosLayout.Part } = {}
	for _, stop in stopList do
		local pole = block("TiangHalte", stop.x, 0, stop.z, 1, 8, 1, "KayuJati", "Wood")
		local sign = block("PapanHalte", stop.x, 8, stop.z, 6, 3, 1, "OranyeSenja")
		sign.roomId = stop.id -- dipakai CityBuilder untuk prompt & tulisan
		table.insert(stops, pole)
		table.insert(stops, sign)
		table.insert(
			stops,
			block("AtapHalte", stop.x + 6, 7, stop.z, 8, 1, 8, "BataMerah", "Brick")
		)
		table.insert(
			stops,
			block("BangkuHalte", stop.x + 6, 0, stop.z, 6, 2, 2, "KayuJati", "Wood")
		)
	end

	local groups: { Group } = {
		{ name = "Tanah", parts = ground, persistent = false },
		{ name = "Jalan", parts = roads },
		{ name = "Halte", parts = stops },
	}
	for id, landmark in landmarks do
		table.insert(groups, {
			name = id,
			parts = shapes[id](landmark.x, landmark.z),
			landmark = id,
			persistent = id == "monumen" or id == "garuda_bukit",
			noBuild = landmark.noBuild == true,
		})
	end
	return groups
end

-- Penjor di tepi jalan, tampil saat Galungan. Bentuk greybox, PERLU REVIEW BUDAYA.
function CityLayout.penjor(roadRects: { any }, plots: { any }, landmarks: { [string]: any }): Group
	local function blocked(x: number, z: number): boolean
		local function hit(cx: number, cz: number, w: number, d: number, margin: number): boolean
			return math.abs(x - cx) <= w / 2 + margin and math.abs(z - cz) <= d / 2 + margin
		end
		for _, rect in roadRects do
			if hit(rect.x, rect.z, rect.w, rect.d, 1) then
				return true
			end
		end
		for _, plot in plots do
			if hit(plot.x, plot.z, 128, 128, 2) then
				return true
			end
		end
		for _, landmark in landmarks do
			if hit(landmark.x, landmark.z, landmark.w, landmark.d, 30) then
				return true
			end
		end
		return false
	end

	local parts: { KosLayout.Part } = {}
	for _, rect in roadRects do
		local along = rect.w >= rect.d
		local length = math.max(rect.w, rect.d)
		for offset = -length / 2 + 40, length / 2 - 40, 96 do
			local side = math.min(rect.w, rect.d) / 2 + 3
			local x = if along then rect.x + offset else rect.x + side
			local z = if along then rect.z + side else rect.z + offset
			if not blocked(x, z) then
				-- Ujungnya melengkung ke arah jalan
				local dx, dz = if along then 0 else -1, if along then -1 else 0
				for _, piece in
					{
						block("Bambu", x, 0, z, 0.8, 18, 0.8, "KayuJati", "Wood"),
						block("Lengkung", x + dx, 18, z + dz, 0.6, 2, 0.6, "AlangAlang", "Wood"),
						block("Ujung", x + dx * 2.5, 19, z + dz * 2.5, 0.5, 0.5, 0.5, "AlangAlang"),
						block("Hiasan", x + dx * 3, 16, z + dz * 3, 0.8, 3, 0.8, "EmasPrada"),
					}
				do
					piece.collide = false
					table.insert(parts, piece)
				end
			end
		end
	end
	return { name = "Penjor", parts = parts }
end

return CityLayout
