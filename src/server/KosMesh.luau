--!strict
-- Perabot part (KosFurniture) diganti mesh kit. Balok yang bertabrakan tetap ada, tak terlihat.
-- `config` = Config/Meshes; `loaded` = apakah mesh dengan ID itu sudah siap dipakai.

local Shapes = require("./Shapes")

local FACILITIES = {
	{ "kasur", "Kasur" },
	{ "lemari", "Lemari" },
	{ "meja", "Meja" },
	{ "ac", "AC" },
	{ "kamarMandi", "KamarMandi" },
}

return function(
	config: any,
	roomId: string,
	facilities: { [string]: number },
	parts: { Shapes.Part },
	loaded: ((string) -> boolean)?
): { Shapes.Part }
	local floorText, indexText = roomId:match("^(%d+)-(%d+)$")
	local floor, index = tonumber(floorText) :: number, tonumber(indexText) :: number
	local side = if index % 2 == 1 then -1 else 1
	local roomZ = if index <= 2 then 12 else -4
	local ground = 0.4 + (floor - 1) * 14 + 1

	local result: { Shapes.Part } = {}
	for _, facility in FACILITIES do
		for _, suffix in { "", "_Bawah", "_Kaca" } do
			local name = `{facility[2]}_Lv{facilities[facility[1]] or 0}{suffix}`
			local entry = config.furniture[name]
			if not entry then
				continue
			end
			local id = if side == 1 then entry.kanan else entry.kiri
			if loaded and not loaded(id) then
				return parts
			end
			table.insert(result, {
				name = name,
				size = table.clone(entry.size),
				pos = {
					side * entry.centre[1],
					ground + entry.centre[2],
					roomZ + entry.centre[3],
				},
				color = "PutihKapur", -- warna asli datang dari tekstur atlas
				material = "SmoothPlastic",
				collide = false,
				tags = if entry.wall then { `Floor_{floor}`, "WallMount" } else { `Floor_{floor}` },
				alpha = if entry.alpha > 0 then entry.alpha else nil,
				mesh = id,
			})
		end
	end
	for _, part in parts do
		if part.collide then
			local collider = table.clone(part)
			collider.invisible = true
			table.insert(result, collider)
		end
	end
	return result
end
