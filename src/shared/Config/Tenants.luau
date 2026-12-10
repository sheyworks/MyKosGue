--!strict
-- shortcut: semua pekerjaan berpeluang sama; campuran per kawasan belum ada angkanya di GDD.

local function budget(min: number, max: number)
	return table.freeze({ min = min, max = max })
end

return table.freeze({
	jobs = table.freeze({
		"Mahasiswa",
		"Karyawan",
		"Ojol",
		"Freelancer",
		"Perawat",
		"Pegawai bank",
	}),
	-- Rupiah per bulan (disetujui 2026-12-10)
	budgets = table.freeze({
		["Mahasiswa"] = budget(400_000, 700_000),
		["Ojol"] = budget(450_000, 900_000),
		["Freelancer"] = budget(450_000, 900_000),
		["Karyawan"] = budget(600_000, 1_200_000),
		["Perawat"] = budget(600_000, 1_200_000),
		["Pegawai bank"] = budget(900_000, 1_800_000),
	}),
	budgetStep = 50_000,
	forgetfulLateChance = 0.2, -- per hari, tidak disebut di GDD
	maxCandidates = 3, -- tidak disebut di GDD
	candidateDaysMax = 3, -- calon baru tiap 1–3 hari
	traits = table.freeze({
		"Rajin bayar",
		"Pelupa",
		"Berisik",
		"Rapi",
		"Jorok",
		"Ramah",
		"Perhitungan",
	}),

	collect = table.freeze({
		halus = table.freeze({ chance = 0.40, mood = 0, reputation = 0 }),
		tegas = table.freeze({ chance = 0.65, mood = -10, reputation = 0 }),
		keras = table.freeze({ chance = 0.85, mood = -25, reputation = -1 }),
	}),

	lateMood = 30,
	leaveMood = 10,
	friendCloseness = 60,
	chatCloseness = 5,
	swapReputation = -2,
	evictReputation = -5,
	evictAfterMissed = 3, -- usir terbuka setelah lebih dari 2 kali nunggak (diminta 2026-12-10)
})
