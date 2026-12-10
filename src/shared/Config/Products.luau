--!strict
-- id = 0 berarti produk belum dibuat di Creator Dashboard.

return table.freeze({
	developerProducts = table.freeze({
		gemsSmall = table.freeze({ id = 0, robux = 49, gems = 50 }),
		gemsMedium = table.freeze({ id = 0, robux = 199, gems = 220 }),
		gemsLarge = table.freeze({ id = 0, robux = 799, gems = 1000 }),
		emergencyCash = table.freeze({ id = 0, robux = 99, incomeMonths = 2 }),
	}),
	gamePasses = table.freeze({
		vip = table.freeze({ id = 0, robux = 299 }),
		foreverGuard = table.freeze({ id = 0, robux = 199 }),
		offline24h = table.freeze({ id = 0, robux = 149 }),
	}),
})
