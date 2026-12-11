--!strict
-- Warna dari AGENTS-visual.md. Warna status hanya untuk overlay & UI.

local hex = Color3.fromHex

return table.freeze({
	BataMerah = hex("#B5523B"),
	BatuParas = hex("#A8A39A"),
	PutihKapur = hex("#F2EEE6"),
	KayuJati = hex("#8A5A3B"),
	AlangAlang = hex("#C9A86A"),
	HijauSawah = hex("#6BA84F"),
	HijauDaun = hex("#3F7A3A"), -- daun tanaman hias, pembeda dari rumput
	BiruLaut = hex("#2E8BC0"),
	Pasir = hex("#E6D3A3"),
	Aspal = hex("#4A4A4F"),

	EmasPrada = hex("#C9A227"),
	OranyeSenja = hex("#E07A3F"),
	PanelKrem = hex("#F7F1E5"),

	-- Hanya untuk NPC (kulit, rambut, baju)
	KulitTerang = hex("#F2D3B8"),
	KulitLangsat = hex("#DFB48C"),
	KulitSawo = hex("#BE8A60"),
	KulitCoklat = hex("#8F5D3C"),
	KulitGelap = hex("#5E3B28"),
	RambutHitam = hex("#201A18"),
	RambutCoklat = hex("#5C3A24"),
	RambutPirang = hex("#C9A05A"),
	RambutUban = hex("#B9B6B2"),
	Tosca = hex("#2FA39B"),
	Ungu = hex("#7A5BA6"),
	MerahMuda = hex("#D9758C"),
	BiruTua = hex("#2F4A75"),

	Status = table.freeze({
		Kosong = hex("#9AA0A6"),
		Lancar = hex("#3FAE5A"),
		Telat = hex("#F2B233"),
		Nunggak = hex("#E04848"),
	}),
})
