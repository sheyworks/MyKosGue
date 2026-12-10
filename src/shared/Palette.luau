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
	BiruLaut = hex("#2E8BC0"),
	Pasir = hex("#E6D3A3"),
	Aspal = hex("#4A4A4F"),

	EmasPrada = hex("#C9A227"),
	OranyeSenja = hex("#E07A3F"),
	PanelKrem = hex("#F7F1E5"),

	Status = table.freeze({
		Kosong = hex("#9AA0A6"),
		Lancar = hex("#3FAE5A"),
		Telat = hex("#F2B233"),
		Nunggak = hex("#E04848"),
	}),
})
