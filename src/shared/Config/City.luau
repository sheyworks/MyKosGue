--!strict
-- Jalan, halte, dan skuter Kota Dewata 2.048 x 2.048 (utara = -Z). Denah: docs/PRD-Peta-Bali.md.

-- Jalan antar-kawasan: titik-titik {x, z}, tiap ruas lurus searah sumbu.
local function link(from: string, to: string, points: { { number } })
	return { from = from, to = to, points = points }
end

local function stop(id: string, name: string, x: number, z: number)
	return table.freeze({ id = id, name = name, x = x, z = z })
end

return table.freeze({
	roadWidth = 24,
	scooterSpeed = 48,
	walkSpeed = 16,

	links = {
		link("denpasar", "ubud", { { 0, 80 }, { 0, -520 } }),
		link("denpasar", "canggu", { { 0, 80 }, { -600, 80 } }),
		link("canggu", "kuta", { { -600, 80 }, { -600, 630 } }),
		link("kuta", "jimbaran", { { -600, 630 }, { -300, 630 }, { -300, 780 }, { 0, 780 } }),
		link("ubud", "canggu", { { 0, -520 }, { -600, -520 }, { -600, 80 } }),
		-- Jalan pintas lewat bandara
		link("denpasar", "jimbaran", { { 0, 80 }, { 0, 780 } }),
	},

	-- Jalan di depan kedua plot tiap kawasan
	streets = {
		{ { -180, 80 }, { 180, 80 } },
		{ { -780, 630 }, { -420, 630 } },
		{ { -780, 80 }, { -420, 80 } },
		{ { -180, -520 }, { 180, -520 } },
		{ { -180, 780 }, { 180, 780 } },
	},

	stops = table.freeze({
		stop("denpasar", "Denpasar", 40, 104),
		stop("kuta", "Kuta", -560, 654),
		stop("canggu", "Canggu", -560, 104),
		stop("ubud", "Ubud", 40, -496),
		stop("jimbaran", "Jimbaran", 40, 804),
		stop("bandara", "Bandara Dewata", 28, 400),
		stop("monumen", "Monumen Dewata", 28, -190),
	}),
	stopRadius = 20,

	-- Bale banjar tiap kawasan (di seberang jalan depan plot)
	banjar = {
		{ -60, 130 },
		{ -660, 680 },
		{ -660, 130 },
		{ -60, -470 },
		{ -60, 830 },
	},
	-- Candi bentar di pintu kawasan; `alongZ` = jalannya membujur utara-selatan
	gates = {
		{ x = 0, z = -110, alongZ = true }, -- Denpasar
		{ x = -600, z = 400, alongZ = true }, -- Kuta
		{ x = -380, z = 80, alongZ = false }, -- Canggu
		{ x = 0, z = -420, alongZ = true }, -- Ubud
		{ x = 0, z = 590, alongZ = true }, -- Jimbaran
	},
})
