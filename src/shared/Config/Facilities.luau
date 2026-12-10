--!strict
-- Fasilitas kamar MVP. TV & kulkas menyusul pasca-MVP.

return table.freeze({
	kasur = table.freeze({ name = "Kasur", unlock = 1, cost = 300_000, rent = 40_000, comfort = 2 }),
	lemari = table.freeze({
		name = "Lemari",
		unlock = 1,
		cost = 250_000,
		rent = 30_000,
		comfort = 1,
	}),
	meja = table.freeze({ name = "Meja", unlock = 1, cost = 200_000, rent = 25_000, comfort = 1 }),
	ac = table.freeze({
		name = "Kipas → AC",
		unlock = 4,
		cost = 1_500_000,
		rent = 120_000,
		comfort = 3,
	}),
	kamarMandi = table.freeze({
		name = "Kamar mandi dalam",
		unlock = 6,
		cost = 4_000_000,
		rent = 200_000,
		comfort = 3,
	}),
})
