--!strict
-- shortcut: belum ada CFrame asal, diisi saat greybox menentukan posisi plot.

local plots = {}
for _, district in { "denpasar", "kuta", "canggu", "ubud", "jimbaran" } do
	for n = 1, 2 do
		table.insert(plots, table.freeze({ id = `{district}_{n}`, district = district }))
	end
end

return table.freeze(plots)
