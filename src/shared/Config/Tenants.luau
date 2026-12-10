--!strict
-- shortcut: rentang budget & campuran per kawasan belum ada di GDD, isi sebelum TenantService.

return table.freeze({
	jobs = table.freeze({
		"Mahasiswa",
		"Karyawan",
		"Ojol",
		"Freelancer",
		"Perawat",
		"Pegawai bank",
	}),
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
})
