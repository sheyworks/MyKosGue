--!strict

return table.freeze({
	maxLevel = 60,
	xpBase = 80,
	xpExponent = 1.5,

	xp = table.freeze({
		newTenant = 10,
		day = 3,
		profitableClose = 30,
		facility = 25,
		constructionPerMillion = 10,
		constructionMax = 100,
		event = 10,
		floor = 150,
		chat = 2,
		stamp = 15,
	}),

	titles = table.freeze({
		[1] = "Anak Kos Naik Pangkat",
		[5] = "Juragan Gang",
		[10] = "Juragan Kampung",
		[15] = "Juragan Kecamatan",
		[20] = "Juragan Kota",
	}),

	-- Syarat untuk naik ke level tersebut.
	requirements = table.freeze({
		[8] = table.freeze({ floors = 2, assets = 170_000_000 }),
		[12] = table.freeze({ floors = 3, assets = 230_000_000 }),
		-- shortcut: syarat Lv20 butuh gedung kedua (pasca-MVP), isi setelah diputuskan
	}),
})
