--!strict

local function business(name: string, capital: number, income: number, upkeep: number, days: number)
	return table.freeze({
		name = name,
		capital = capital,
		income = income,
		upkeep = upkeep,
		buildDays = days,
	})
end

return table.freeze({
	unlock = 10,
	maxLevel = 5,
	incomePerLevel = 0.35,
	upgradeCostRate = 0.6,
	districtBonus = 1.25,

	list = table.freeze({
		angkringan = business("Angkringan", 12_000_000, 1_900_000, 250_000, 11),
		parkir = business("Parkir berbayar", 15_000_000, 2_000_000, 300_000, 11),
		warmindo = business("Warmindo & kopi", 25_000_000, 1_500_000, 500_000, 11),
		laundry = business("Laundry kiloan", 25_000_000, 2_200_000, 700_000, 30),
		fotokopi = business("Fotokopi & print", 22_000_000, 3_100_000, 450_000, 11),
		rental_ps = business("Rental PS", 28_000_000, 3_400_000, 600_000, 30),
		futsal = business("Lapangan futsal", 40_000_000, 3_500_000, 900_000, 56),
		coworking = business("Coworking space", 75_000_000, 4_500_000, 1_500_000, 56),
	}),
})
