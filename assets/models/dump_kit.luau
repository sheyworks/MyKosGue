--!strict
-- Data perabot (KosFurniture) -> JSON untuk build_kit.py.
-- lune run assets/models/dump_kit <keluaran.json>

local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")

local furnish = require("../../src/server/KosFurniture")

local FACILITIES = {
	{ key = "kasur", label = "Kasur" },
	{ key = "lemari", label = "Lemari" },
	{ key = "meja", label = "Meja" },
	{ key = "ac", label = "AC" },
	{ key = "kamarMandi", label = "KamarMandi" },
}
-- Kamar "1-2": sisi +x, tengah z = 12, permukaan lantai y = 1.4
local ORIGIN = { 0, 1.4, 12 }

local function key(part: any): string
	return `{part.name}|{part.color}|{table.concat(part.pos, ",")}|{table.concat(part.size, ",")}`
end

-- Bagian `list` yang tidak ada di `other`
local function without(list: { any }, other: { any }): { any }
	local count: { [string]: number } = {}
	for _, part in other do
		count[key(part)] = (count[key(part)] or 0) + 1
	end
	local rest = {}
	for _, part in list do
		local k = key(part)
		if (count[k] or 0) > 0 then
			count[k] -= 1
		else
			table.insert(rest, part)
		end
	end
	return rest
end

local models = {}
for _, facility in FACILITIES do
	local default = furnish("1-2", {})
	local own = without(default, furnish("1-2", { [facility.key] = 3 }))
	local others = without(default, own)
	for level = 0, 5 do
		local parts = without(furnish("1-2", { [facility.key] = level }), others)
		for _, part in parts do
			for axis = 1, 3 do
				part.pos[axis] -= ORIGIN[axis]
			end
		end
		-- Barang dinding diturunkan di Mode Denah: yang rendah harus jadi mesh sendiri
		local wall, rest = {}, {}
		for _, part in parts do
			table.insert(if table.find(part.tags, "WallMount") then wall else rest, part)
		end
		local name = `{facility.label}_Lv{level}`
		if #wall > 0 then
			table.insert(models, { name = name, parts = wall, wall = true })
			name ..= "_Bawah"
		end
		if #rest > 0 then
			table.insert(models, { name = name, parts = rest, wall = false })
		end
	end
end

local palette = {}
-- selene: allow(manual_table_clone)
for name, hex in fs.readFile("src/shared/Palette.luau"):gmatch('(%w+) = hex%("#(%x+)"%)') do
	palette[name] = hex
end

fs.writeFile(process.args[1], serde.encode("json", { palette = palette, models = models }))
print(`{#models} model ditulis`)
