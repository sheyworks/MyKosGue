--!strict
-- Posisi (x, z) dan tapak (w, d). `sacred` = tanpa skuter; `noBuild` = tidak boleh dibangun.

export type Landmark = {
	name: string,
	district: string?,
	x: number,
	z: number,
	w: number,
	d: number,
	sacred: boolean?,
	noBuild: boolean?,
}

local list: { [string]: Landmark } = {
	monumen = {
		name = "Monumen Perjuangan Dewata",
		district = "denpasar",
		x = 150,
		z = -190,
		w = 80,
		d = 80,
	},
	pasar = {
		name = "Pasar Rakyat Dewata",
		district = "denpasar",
		x = -150,
		z = -190,
		w = 80,
		d = 60,
	},
	bandara = { name = "Bandara Dewata", x = 170, z = 400, w = 200, d = 100 },
	pantai_kuta = { name = "Pantai Kuta", district = "kuta", x = -880, z = 630, w = 80, d = 160 },
	pura_karang = {
		name = "Pura Karang Senja",
		district = "canggu",
		x = -900,
		z = -60,
		w = 80,
		d = 80,
		sacred = true,
		noBuild = true,
	},
	sawah_subak = {
		name = "Sawah Terasering Subak",
		district = "ubud",
		x = 280,
		z = -650,
		w = 160,
		d = 140,
		noBuild = true,
	},
	hutan_wanara = {
		name = "Hutan Wanara",
		district = "ubud",
		x = -300,
		z = -700,
		w = 160,
		d = 160,
	},
	puri_agung = { name = "Puri Agung Ubud", district = "ubud", x = 250, z = -430, w = 90, d = 80 },
	garuda_bukit = {
		name = "Patung Garuda Bukit",
		district = "jimbaran",
		x = 300,
		z = 850,
		w = 100,
		d = 100,
	},
	pura_danau = {
		name = "Pura Tepi Danau",
		x = 0,
		z = -940,
		w = 80,
		d = 80,
		sacred = true,
		noBuild = true,
	},
}

return table.freeze({
	stampRadius = 30,
	stampCash = 500_000,
	list = table.freeze(list),
})
