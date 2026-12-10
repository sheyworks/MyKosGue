--!strict
-- Angka dari docs/GDD-Mekanik.md. Uang = integer Rupiah.

return table.freeze({
	startCash = 20_000_000,
	startReputation = 50,
	startMood = 70,
	roomsPerFloor = 4,
	maxFloors = 4, -- batas MVP

	secondsPerDay = 30,
	daysPerMonth = 30,
	firstMonthDays = 20, -- tutup buku pertama di menit ke-10 (PRD)

	roomBasePrice = 400_000,
	kosMultiplier = 1.0,
	apartmentMultiplier = 1.6,
	rentBoxDays = 7,

	floorBaseCost = 15_000_000,
	floorCostGrowth = 1.5,
	facilityCostGrowth = 1.8,
	maxFacilityLevel = 5,

	electricityPerRoom = 60_000,
	electricityPerAc = 80_000,
	waterPerRoom = 30_000,
	maintenanceRate = 0.01,

	landPerSlot = 10_000_000,
	businessSlots = 6,

	-- `mood` = bonus ke semua penghuni selama disewa
	staff = table.freeze({
		wifi = table.freeze({
			name = "WiFi",
			unlock = 2,
			price = 2_000_000,
			monthly = 300_000,
			mood = 10,
		}),
		cleaning = table.freeze({
			name = "Cleaning service",
			unlock = 3,
			price = 0,
			monthly = 1_500_000,
			mood = 0,
		}),
		parkiran = table.freeze({
			name = "Parkiran",
			unlock = 5,
			price = 5_000_000,
			monthly = 200_000,
			mood = 5,
		}),
		penjaga = table.freeze({
			name = "Penjaga kos",
			unlock = 7,
			price = 0,
			monthly = 2_500_000,
			mood = 0,
		}),
		satpam = table.freeze({
			name = "Satpam",
			unlock = 9,
			price = 0,
			monthly = 3_000_000,
			mood = 5,
		}),
	}),

	ads = table.freeze({ brosur = 200_000, days = 7 }),

	loans = table.freeze({
		bank = table.freeze({ monthlyRate = 0.02, months = 12, incomeMultiple = 6 }),
		-- Jumlah & tenor pinjol tidak disebut di GDD
		pinjol = table.freeze({
			monthlyRate = 0.08,
			months = 3,
			amount = 5_000_000,
			lateReputation = -5,
		}),
	}),

	seizeAfterNegativeMonths = 3,
	eventChancePerDay = 1,
	likeReputation = 1, -- GDD: "reputasi kecil", 1x per pemain per hari -- GDD: 1-2 kartu per hari; hanya satu yang menunggu jawaban

	offlineMaxHours = 8,
	offlineEfficiency = 0.5,
	offlineMinSeconds = 300, -- tidak disebut di GDD: rejoin cepat tidak dihitung
})
