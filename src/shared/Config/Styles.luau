--!strict
-- Warna & material kos per kawasan: { warna Palette, material }.

local function style(wall: { string }, roof: { string }, gate: { string })
	return table.freeze({ DindingLuar = wall, Atap = roof, Gerbang = gate })
end

return table.freeze({
	denpasar = style({ "BataMerah", "Brick" }, { "BataMerah", "Brick" }, { "BataMerah", "Brick" }),
	kuta = style(
		{ "PutihKapur", "SmoothPlastic" },
		{ "BiruLaut", "SmoothPlastic" },
		{ "BiruLaut", "SmoothPlastic" }
	),
	canggu = style({ "KayuJati", "Wood" }, { "AlangAlang", "Wood" }, { "KayuJati", "Wood" }),
	ubud = style({ "Pasir", "Wood" }, { "KayuJati", "Wood" }, { "BataMerah", "Brick" }),
	jimbaran = style(
		{ "PutihKapur", "Slate" },
		{ "BatuParas", "Slate" },
		{ "PutihKapur", "Slate" }
	),
})
