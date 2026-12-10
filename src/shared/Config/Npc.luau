--!strict
-- Penampilan & jadwal NPC. Warna = nama di Palette.

export type Role = {
	shirts: { string }?,
	pants: { string }?,
	longSleeves: boolean?,
	longPants: boolean?,
	items: { string }?,
}

local roles: { [string]: Role } = {
	["Mahasiswa"] = { items = { "ransel" } },
	["Karyawan"] = { longSleeves = true, longPants = true },
	["Ojol"] = { longSleeves = true, longPants = true, shirts = { "Aspal", "OranyeSenja" } },
	["Freelancer"] = { items = { "kacamata" } },
	["Perawat"] = {
		shirts = { "PutihKapur" },
		pants = { "PutihKapur" },
		longPants = true,
	},
	["Pegawai bank"] = {
		shirts = { "PutihKapur" },
		pants = { "Aspal" },
		longSleeves = true,
		longPants = true,
		items = { "dasi" },
	},
	warga = {},
	turis = { items = { "topi", "kamera" } },
	pedagang = { items = { "celemek" } },
	petani = { longSleeves = true, items = { "caping" } },
	pelancong = { longPants = true, items = { "koper" } },
	pelari = { items = { "ikatKepala" } },
	peselancar = { items = { "papan" } },
}

return table.freeze({
	radius = 150, -- NPC hanya dibuat di sekitar pemain
	maxActive = 28, -- AGENTS-visual: <= 40 dalam 200 stud
	slotSeconds = 16, -- ganti aktivitas
	walkSpeed = 7,
	bedTop = table.freeze({ 0.8, 1, 1.4, 1.6, 2 }), -- tinggi kasur Lv1-5, sama dengan KosFurniture

	skins = table.freeze({
		"KulitTerang",
		"KulitLangsat",
		"KulitSawo",
		"KulitCoklat",
		"KulitGelap",
	}),
	hairStyles = table.freeze({ "pendek", "panjang", "cepol", "botak" }),
	hairColors = table.freeze({ "RambutHitam", "RambutCoklat", "RambutPirang", "RambutUban" }),
	shirts = table.freeze({
		"OranyeSenja",
		"BiruLaut",
		"BataMerah",
		"PutihKapur",
		"EmasPrada",
		"Tosca",
		"Ungu",
		"MerahMuda",
	}),
	pants = table.freeze({ "Aspal", "KayuJati", "BiruTua", "BatuParas", "Pasir" }),
	shoes = table.freeze({ "KayuJati", "Aspal", "PutihKapur" }),
	scaleMin = 0.84,
	scaleMax = 1.14,
	builds = table.freeze({ 0.88, 1, 1.14 }), -- lebar badan: kurus, sedang, gemuk
	roles = table.freeze(roles),
	-- Animasi bawaan Roblox
	animations = table.freeze({
		idle = "rbxassetid://507766388",
		walk = "rbxassetid://913402848",
		sit = "rbxassetid://2506281703",
		wave = "rbxassetid://507770239",
		dance = "rbxassetid://507771019",
		work = "rbxassetid://507768375", -- tangan memegang alat
	}),
	walkAnimationSpeed = 8, -- stud/detik saat animasi jalan diputar 1x
})
