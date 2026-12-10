--!strict
-- Warna & material kos per kawasan: nama part -> { warna Palette, material }.

local function style(
	wall: { string },
	roof: { string },
	gate: { string },
	frame: string,
	flatRoof: boolean?
)
	return table.freeze({
		DindingLuar = wall,
		Atap = roof,
		Gerbang = gate,
		Pagar = gate,
		Kusen = { frame, "Wood" },
		flatRoof = flatRoof == true,
	})
end

return table.freeze({
	denpasar = style(
		{ "BataMerah", "Brick" },
		{ "OranyeSenja", "Slate" }, -- genteng tanah liat
		{ "BataMerah", "Brick" },
		"KayuJati"
	),
	kuta = style(
		{ "PutihKapur", "SmoothPlastic" },
		{ "BiruLaut", "SmoothPlastic" },
		{ "PutihKapur", "SmoothPlastic" },
		"BiruLaut",
		true
	),
	canggu = style(
		{ "KayuJati", "Wood" },
		{ "AlangAlang", "Wood" },
		{ "KayuJati", "Wood" },
		"AlangAlang"
	),
	ubud = style({ "Pasir", "Wood" }, { "KayuJati", "Wood" }, { "BataMerah", "Brick" }, "KayuJati"),
	jimbaran = style(
		{ "PutihKapur", "Slate" },
		{ "BatuParas", "Slate" },
		{ "PutihKapur", "Slate" },
		"KayuJati"
	),
})
