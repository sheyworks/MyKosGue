--!strict
-- Event khas tiap kawasan (risiko dari docs/GDD-Mekanik.md). Pura tidak pernah jadi lokasi event.

return {
	{
		id = "banjir",
		title = "Banjir Gang",
		text = "Hujan semalaman, air masuk sampai teras lantai satu.",
		weight = 6,
		cooldownDays = 15,
		requires = { district = "denpasar", rainy = true, tenant = true },
		choices = {
			{ label = "Sewa pompa", effects = { cash = -750_000 } },
			{ label = "Angkat barang bareng", effects = { moodAll = -8 } },
		},
	},
	{
		id = "pesta_berisik",
		title = "Pesta Dadakan",
		text = "Si {job} mengundang satu tongkrongan sepulang dari pantai.",
		weight = 7,
		cooldownDays = 10,
		requires = { district = "kuta", tenant = true },
		choices = {
			{ label = "Bubarkan dengan sopan", effects = { mood = -8, reputation = 2 } },
			{ label = "Biarkan", effects = { moodOthers = -8, reputation = -2 } },
		},
	},
	{
		id = "rapat_subuh",
		title = "Rapat Jam Tiga Pagi",
		text = "Klien si {job} ada di benua lain. Seluruh lorong jadi tahu soal revisinya.",
		weight = 7,
		cooldownDays = 10,
		requires = { district = "canggu", tenant = true },
		choices = {
			{ label = "Pinjamkan ruang kosong", effects = { cash = -100_000, closeness = 10 } },
			{ label = "Minta ganti jam", effects = { mood = -8 } },
		},
	},
	{
		id = "monyet_sandal",
		title = "Monyet Curi Sandal",
		text = "Seekor monyet kabur membawa sandal si {job}.",
		weight = 7,
		cooldownDays = 8,
		requires = { district = "ubud", tenant = true },
		choices = {
			{ label = "Kejar", effects = { mood = 5 } },
			{ label = "Belikan sandal baru", effects = { cash = -50_000 } },
		},
	},
	{
		id = "angin_laut",
		title = "Angin Laut Kencang",
		text = "Genteng mulai bergeser diterpa angin dari pantai.",
		weight = 7,
		cooldownDays = 12,
		requires = { district = "jimbaran" },
		choices = {
			{ label = "Kencangkan sekarang", effects = { cash = -600_000 } },
			{ label = "Nanti saja", effects = {}, followUp = { id = "atap_parah", chance = 0.4 } },
		},
	},
}
