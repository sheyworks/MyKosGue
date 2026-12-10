--!strict
-- Perabot kamar per level (GDD Visual, "Tampilan furnitur per level"), sebagai data.
-- x = jarak dari garis tengah gedung (dicerminkan kiri/kanan), y = tinggi di atas lantai,
-- z = relatif ke tengah kamar. Tinggi kasur harus sama dengan Config/Npc.bedTop.

local Shapes = require("./Shapes")

local GROUND = 0.4
local FLOOR_HEIGHT = 14

return function(roomId: string, facilities: { [string]: number }): { Shapes.Part }
	local floorText, indexText = roomId:match("^(%d+)-(%d+)$")
	local floor, index = tonumber(floorText) :: number, tonumber(indexText) :: number
	local side = if index % 2 == 1 then -1 else 1
	local roomZ = if index <= 2 then 12 else -4
	local ground = GROUND + (floor - 1) * FLOOR_HEIGHT + 1
	local parts: { Shapes.Part } = {}

	local function place(piece: Shapes.Part): Shapes.Part
		piece.collide = false
		piece.tags = { `Floor_{floor}` }
		table.insert(parts, piece)
		return piece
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
		return place(
			Shapes.block(name, side * x, ground + y, roomZ + z, sx, sy, sz, color, material)
		)
	end
	local function tube(
		name: string,
		x: number,
		y: number,
		z: number,
		width: number,
		height: number,
		color: string
	): Shapes.Part
		return place(Shapes.tube(name, side * x, ground + y, roomZ + z, width, height, color))
	end
	local function ball(
		name: string,
		x: number,
		y: number,
		z: number,
		width: number,
		color: string
	): Shapes.Part
		return place(Shapes.ball(name, side * x, ground + y, roomZ + z, width, color))
	end
	local function legs(
		name: string,
		x: number,
		z: number,
		spanX: number,
		spanZ: number,
		height: number,
		color: string
	)
		for _, dx in { -spanX / 2, spanX / 2 } do
			for _, dz in { -spanZ / 2, spanZ / 2 } do
				box(name, x + dx, 0, z + dz, 0.22, height, 0.22, color, "Wood")
			end
		end
	end

	-- Kasur: tikar → busa → ranjang kayu → springbed berukir
	local bed = facilities.kasur or 0
	if bed == 0 then
		box("Tikar", 21, 0, -3.5, 4, 0.15, 8, "AlangAlang", "Wood")
		box("Bantal", 21, 0.15, -0.4, 2.6, 0.4, 1.4, "PutihKapur")
	elseif bed <= 2 then
		local top = if bed == 1 then 0.8 else 1
		box("Kasur", 21, 0, -3.5, 4, top, 8, if bed == 1 then "PutihKapur" else "BiruLaut").collide =
			true
		box("Bantal", 21, top, -0.4, 2.8, 0.45, 1.4, "PutihKapur")
		if bed == 2 then
			box("Selimut", 21, top, -5.4, 4.05, 0.12, 4.2, "OranyeSenja")
		end
	elseif bed <= 4 then
		local top = if bed == 3 then 1.4 else 1.6
		legs("KakiRanjang", 21, -3.5, 3.6, 7.6, 0.4, "KayuJati")
		box("Ranjang", 21, 0.4, -3.5, 4, top - 0.9, 8, "KayuJati", "Wood").collide = true
		box("Kasur", 21, top - 0.5, -3.7, 3.6, 0.5, 7.4, "PutihKapur")
		box("Sandaran", 21, 0.4, 0.3, 4, top + 1.2, 0.4, "KayuJati", "Wood")
		box("Bantal", 21, top, -0.7, 2.8, 0.45, 1.3, "PutihKapur")
		if bed == 4 then
			box("Selimut", 21, top, -5.4, 3.7, 0.12, 4, "BataMerah")
		end
	else
		box("Dipan", 21, 0, -3.5, 4, 1, 8, "PutihKapur").collide = true
		box("Kasur", 21, 1, -3.7, 3.8, 1, 7.6, "PutihKapur")
		box("Sandaran", 21, 0, 0.25, 4.2, 4.4, 0.5, "KayuJati", "Wood")
		box("Ukiran", 21, 3.4, 0, 3.4, 0.35, 0.1, "EmasPrada")
		for _, x in { 19.4, 21, 22.6 } do
			ball("Ukiran", x, 4.3, 0.25, 0.7, "EmasPrada")
		end
		for _, x in { 20, 22 } do
			box("Bantal", x, 2, -0.8, 1.5, 0.45, 1.3, "BiruLaut")
		end
		box("Selimut", 21, 2, -5.4, 3.9, 0.15, 4.2, "BataMerah")
	end

	-- Lemari: gantungan baju → plastik → kayu → ukir 2 pintu
	local closet = facilities.lemari or 0
	if closet == 0 then
		for _, z in { 3.4, 6.6 } do
			box("Gantungan", 22, 0, z, 0.3, 6, 0.3, "KayuJati", "Wood")
		end
		box("Gantungan", 22, 6, 5, 0.3, 0.3, 3.5, "KayuJati", "Wood")
		for n, color in { "BiruLaut", "OranyeSenja", "PutihKapur" } do
			box("Baju", 22, 3.4, 3.2 + n * 0.9, 0.35, 2.4, 0.7, color)
		end
	elseif closet <= 2 then
		for drawer = 0, closet + 1 do
			local color = if drawer % 2 == 0 then "PutihKapur" else "BiruLaut"
			box("LemariPlastik", 21.6, drawer * 1.2, 5, 2.6, 1.15, 3.6, color).collide = true
			box("Gagang", 20.25, drawer * 1.2 + 0.5, 5, 0.12, 0.2, 1, "Aspal")
		end
	else
		local height = if closet == 3 then 6 else if closet == 4 then 6.6 else 7
		box("Lemari", 21.5, 0, 5, 3, height, 4, "KayuJati", "Wood").collide = true
		for _, z in { 4.6, 5.4 } do
			ball("Gagang", 19.9, height / 2, z, 0.3, "EmasPrada")
		end
		if closet == 5 then
			for _, z in { 4.1, 5.9 } do
				box("PanelUkir", 19.97, 0.5, z, 0.08, height - 1.4, 1.5, "AlangAlang", "Wood")
			end
			box("Cermin", 19.91, 1.8, 5.9, 0.06, 3.8, 0.9, "BiruLaut").alpha = 0.2
			box("Mahkota", 21.5, height, 5, 3.2, 0.5, 4, "EmasPrada")
			ball("Mahkota", 21.5, height + 0.5, 5, 0.8, "EmasPrada")
		else
			box("Celah", 19.97, 0.4, 5, 0.06, height - 0.8, 0.12, "Aspal")
			if closet == 4 then
				box("Mahkota", 21.5, height, 5, 3.2, 0.4, 4, "AlangAlang", "Wood")
			end
		end
	end

	-- Meja: (tanpa) → meja lipat → meja belajar + kursi → + rak & lampu
	local desk = facilities.meja or 0
	if desk >= 1 and desk <= 2 then
		legs("KakiMeja", 15, 5.5, 3.4, 2, 1.5, "Aspal")
		box("MejaLipat", 15, 1.5, 5.5, 4, 0.25, 2.6, if desk == 1 then "BiruLaut" else "PutihKapur").collide =
			true
		if desk == 2 then
			box("Buku", 14, 1.75, 5.6, 1, 0.3, 0.8, "BataMerah")
		end
	elseif desk >= 3 then
		legs("KakiMeja", 15, 5.5, 3.9, 2.3, 2.2, "KayuJati")
		box("Meja", 15, 2.2, 5.5, 4.4, 0.35, 2.8, "KayuJati", "Wood").collide = true
		box("Laci", 16.4, 0.8, 5.5, 1.2, 1.4, 2.4, "AlangAlang", "Wood")
		box("Buku", 13.6, 2.55, 6, 1, 0.4, 0.8, "BataMerah")
		if desk >= 4 then
			box("Laptop", 15, 2.55, 5.2, 1.3, 0.1, 0.9, "Aspal")
			box("Laptop", 15, 2.65, 5.65, 1.3, 0.9, 0.1, "Aspal")
		end
		if desk == 5 then
			box("Lis", 15, 2.4, 4.08, 4.4, 0.15, 0.05, "EmasPrada")
			box("Rak", 15, 4.8, 6.5, 4, 0.25, 0.8, "KayuJati", "Wood")
			for n, color in { "BataMerah", "BiruLaut", "AlangAlang", "OranyeSenja" } do
				box("Buku", 13.2 + n * 0.45, 5.05, 6.5, 0.35, 1.1, 0.6, color)
			end
			tube("Lampu", 16.5, 2.55, 6.2, 0.7, 0.15, "Aspal")
			tube("Lampu", 16.5, 2.7, 6.2, 0.15, 1.3, "Aspal")
			tube("Lampu", 16.5, 3.9, 6.2, 1.1, 0.7, "EmasPrada")
		end
		legs("Kursi", 15, 3.2, 1.3, 1.1, 0.7, "KayuJati")
		box("Kursi", 15, 0.7, 3.2, 1.6, 0.2, 1.4, "KayuJati", "Wood")
		box("Kursi", 15, 0.9, 2.5, 1.6, 1.8, 0.2, "KayuJati", "Wood")
	end

	-- AC: kipas angin → kipas dinding → AC kecil → AC + remote
	local air = facilities.ac or 0
	local beforeAir = #parts
	if air == 0 then
		tube("Kipas", 22, 0, 1.8, 1.4, 0.25, "Aspal")
		tube("Kipas", 22, 0.25, 1.8, 0.25, 3.4, "Aspal")
		box("Kipas", 22, 3.5, 1.8, 0.5, 1.9, 1.9, "PutihKapur")
		ball("Kipas", 21.6, 4.15, 1.8, 0.6, "BiruLaut")
	elseif air <= 2 then
		box("KipasDinding", 22.9, 8, 0, 0.2, 1, 1, "Aspal")
		box("KipasDinding", 22.4, 7.4, 0, 0.4, 2.2, 2.2, "PutihKapur")
		ball("KipasDinding", 22.05, 8.15, 0, 0.7, if air == 1 then "Aspal" else "BiruLaut")
	else
		local length = if air == 3 then 3.6 else if air == 4 then 4.2 else 5
		box("AC", 22.4, 9, 0, 1.2, 1.5, length, "PutihKapur")
		box("Ventilasi", 21.78, 9.15, 0, 0.08, 0.3, length - 0.4, "Aspal")
		if air >= 4 then
			box("Lis", 21.78, 10.1, 0, 0.08, 0.12, length - 0.4, "BiruLaut")
		end
		if air == 5 then
			box("RemoteAC", 22.9, 4.4, 3, 0.15, 1.1, 0.55, "PutihKapur")
			box("RemoteAC", 22.8, 5, 3, 0.06, 0.35, 0.4, "Aspal")
		end
	end

	-- Barang dinding tinggi: diturunkan di Mode Denah supaya tidak melayang
	for n = beforeAir + 1, #parts do
		local piece = parts[n]
		if piece.pos[2] - piece.size[2] / 2 >= ground + 7 then
			table.insert(piece.tags, "WallMount")
		end
	end

	-- Kamar mandi: (tanpa) → bak & gayung → shower + kloset → shower kaca + wastafel
	local bath = facilities.kamarMandi or 0
	if bath >= 1 then
		box("UbinMandi", 9.8, 0, -5, 5.4, 0.12, 5, "BatuParas", "Slate")
	end
	if bath >= 1 and bath <= 2 then
		box("Sekat", 12.4, 0, -5, 0.3, if bath == 1 then 3 else 3.8, 5, "PutihKapur").collide = true
		box("Bak", 8.4, 0.12, -6.2, 2.4, 2, 2.4, "BatuParas", "Slate")
		box("Air", 8.4, 2.12, -6.2, 2, 0.1, 2, "BiruLaut")
		tube("Gayung", 10.2, 0.12, -6.4, 0.8, 0.6, "OranyeSenja")
		if bath == 2 then
			tube("Ember", 11.2, 0.12, -6.4, 1.2, 1.2, "BiruLaut")
		end
	elseif bath >= 3 then
		tube("Shower", 7.4, 0.12, -6.8, 0.2, 6.6, "BatuParas")
		box("Shower", 8, 6.5, -6.8, 1.2, 0.2, 0.2, "BatuParas")
		ball("Shower", 8.6, 6, -6.8, 0.8, "BatuParas")
		box("Kloset", 11.2, 0.12, -6.5, 1.4, 1.1, 1.8, "PutihKapur")
		box("Kloset", 11.2, 1.22, -7.2, 1.4, 1.2, 0.4, "PutihKapur")
		if bath <= 4 then
			box("Sekat", 12.4, 0, -5, 0.3, 5, 5, "PutihKapur").collide = true
			if bath == 4 then
				box("RakSabun", 7.4, 3.2, -5.4, 0.8, 0.2, 1.6, "KayuJati", "Wood")
				box("RakSabun", 7.4, 3.4, -5.4, 0.4, 0.6, 0.4, "OranyeSenja")
			end
		else
			local glass = box("KacaShower", 12.4, 0.12, -5, 0.2, 6, 5, "BiruLaut")
			glass.alpha, glass.collide = 0.6, true
			box("KacaShower", 8.1, 0.12, -2.65, 2.2, 6, 0.2, "BiruLaut").alpha = 0.6
			tube("Wastafel", 11.4, 0.12, -3.6, 0.5, 2.2, "PutihKapur")
			box("Wastafel", 11.4, 2.32, -3.6, 1.5, 0.4, 1.3, "PutihKapur")
			box("Cermin", 12.25, 3.8, -3.6, 0.08, 2, 1.4, "BiruLaut").alpha = 0.2
		end
	end

	return parts
end
