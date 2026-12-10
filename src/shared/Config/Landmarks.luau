--!strict
-- shortcut: belum ada posisi & halte terdekat, diisi saat greybox peta.

local function landmark(name: string, district: string?)
	return table.freeze({ name = name, district = district })
end

return table.freeze({
	stampRadius = 30,
	stampCash = 500_000,

	list = table.freeze({
		monumen = landmark("Monumen Perjuangan Dewata", "denpasar"),
		pasar = landmark("Pasar Rakyat Dewata", "denpasar"),
		bandara = landmark("Bandara Dewata"),
		pantai_kuta = landmark("Pantai Kuta", "kuta"),
		pura_karang = landmark("Pura Karang Senja", "canggu"),
		sawah_subak = landmark("Sawah Terasering Subak", "ubud"),
		hutan_wanara = landmark("Hutan Wanara", "ubud"),
		puri_agung = landmark("Puri Agung Ubud", "ubud"),
		garuda_bukit = landmark("Patung Garuda Bukit", "jimbaran"),
		pura_danau = landmark("Pura Tepi Danau"),
	}),
})
