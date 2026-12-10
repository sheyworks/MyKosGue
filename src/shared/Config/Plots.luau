--!strict
-- Posisi pusat plot (utara = -Z) mengikuti denah PRD. Depan plot = +Z, jalannya di Config/City.

local centers = {
	{ district = "denpasar", x = 0, z = 0 },
	{ district = "kuta", x = -600, z = 550 },
	{ district = "canggu", x = -600, z = 0 },
	{ district = "ubud", x = 0, z = -600 },
	{ district = "jimbaran", x = 0, z = 700 },
}

local plots = {}
for _, center in centers do
	for n, offset in { -96, 96 } do
		table.insert(
			plots,
			table.freeze({
				id = `{center.district}_{n}`,
				district = center.district,
				x = center.x + offset,
				z = center.z,
			})
		)
	end
end

return table.freeze(plots)
