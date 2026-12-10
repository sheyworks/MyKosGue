--!strict
-- `bonus` hanya memuat usaha yang ada di Businesses.list; usaha khas lain belum dibuat.

return table.freeze({
	denpasar = table.freeze({
		name = "Denpasar",
		rent = 1.00,
		land = 1.00,
		maintenance = 1.0,
		bonus = table.freeze({ warmindo = true, fotokopi = true, parkir = true }),
		tenants = "Mahasiswa, pekerja kantor, PNS",
		risk = "Banjir musim hujan",
	}),
	kuta = table.freeze({
		name = "Kuta",
		rent = 1.15,
		land = 1.30,
		maintenance = 1.0,
		bonus = table.freeze({ laundry = true }),
		tenants = "Pekerja hotel & bar, surfer",
		risk = "Penghuni pesta berisik",
	}),
	canggu = table.freeze({
		name = "Canggu",
		rent = 1.30,
		land = 1.50,
		maintenance = 1.0,
		bonus = table.freeze({ coworking = true }),
		tenants = "Digital nomad, pekerja kafe",
		risk = "Okupansi −30% di luar musim turis",
	}),
	ubud = table.freeze({
		name = "Ubud",
		rent = 1.10,
		land = 1.20,
		maintenance = 1.0,
		-- GDD: galeri & homestay (belum ada); sementara warmindo & angkringan
		bonus = table.freeze({ warmindo = true, angkringan = true }),
		tenants = "Seniman, instruktur yoga, wisatawan lama",
		risk = "Jalan ditutup saat upacara, monyet usil",
	}),
	jimbaran = table.freeze({
		name = "Jimbaran",
		rent = 0.95,
		land = 0.80,
		maintenance = 1.1,
		bonus = table.freeze({ fotokopi = true, angkringan = true }),
		tenants = "Mahasiswa kampus, pekerja resort",
		risk = "Angin laut merusak atap",
	}),
})
