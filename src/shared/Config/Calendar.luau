--!strict
-- Bulan in-game 1–12 (docs/PRD-Peta-Bali.md, "Event budaya & musim Bali").

return table.freeze({
	rainyMonths = table.freeze({ [11] = true, [12] = true, [1] = true, [2] = true, [3] = true }),
	touristMonths = table.freeze({ [6] = true, [7] = true, [8] = true, [12] = true }),
	harvestMonths = table.freeze({ [4] = true, [9] = true }),
	nyepiMonth = 3,
	nyepiDay = 15, -- tanggalnya tidak disebut di PRD
	galunganMonth = 7,
	galunganDays = 10,

	touristRent = 1.2,
	touristRentDistricts = table.freeze({ kuta = true, canggu = true }),
	cangguOffSeasonOccupancy = 0.7,
	galunganOccupancy = 0.85,
	galunganMood = 5,
	pengerupukanFoodIncome = 1.5,
	pengerupukanMood = 10,
	foodBusinesses = table.freeze({ warmindo = true, angkringan = true }),
	rainyLaundryIncome = 1.25,
})
