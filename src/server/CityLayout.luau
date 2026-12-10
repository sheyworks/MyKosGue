--!strict
-- Kota Dewata sebagai data: tanah, air, jalan, halte, penjor, dan landmark (LandmarkShapes).

-- Config dioper sebagai argumen supaya modul ini bisa dites tanpa Roblox.
local KosLayout = require("./KosLayout")
local LandmarkShapes = require("./LandmarkShapes")

export type Group = {
	name: string,
	parts: { KosLayout.Part },
	landmark: string?,
	persistent: boolean?,
	noBuild: boolean?,
}

local block = LandmarkShapes.block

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
			parts = LandmarkShapes.list[id](landmark.x, landmark.z),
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
