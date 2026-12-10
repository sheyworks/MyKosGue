--!strict
-- Tata letak Mode Kota dalam stud (koordinat dunia). Dites supaya tidak ada yang tumpang tindih.

export type Zone = { district: string, x: number, z: number, w: number, d: number }
export type Pin = { id: string, name: string, x: number, z: number }

local MapLayout = {}

local ZONE_W, ZONE_D = 340, 260
MapLayout.pinRadius = 60

-- Satu area per kawasan, berpusat di tengah plot-plotnya.
function MapLayout.zones(plots: any): { Zone }
	local zones: { Zone } = {}
	local byDistrict: { [string]: Zone } = {}
	for _, plot in plots do
		local zone = byDistrict[plot.district]
		if zone then
			zone.x = (zone.x + plot.x) / 2 -- dua plot per kawasan
		else
			zone = { district = plot.district, x = plot.x, z = plot.z, w = ZONE_W, d = ZONE_D }
			byDistrict[plot.district] = zone :: Zone
			table.insert(zones, zone :: Zone)
		end
	end
	return zones
end

-- Landmark dinomori dari utara ke selatan, lalu barat ke timur.
function MapLayout.pins(list: any): { Pin }
	local pins: { Pin } = {}
	for id, landmark in list do
		table.insert(pins, { id = id, name = landmark.name, x = landmark.x, z = landmark.z })
	end
	table.sort(pins, function(a, b)
		if a.z ~= b.z then
			return a.z < b.z
		end
		return a.x < b.x
	end)
	return pins
end

return MapLayout
