--!strict
-- Satu-satunya tempat ID audio. Semua dari pustaka berlisensi Roblox
-- (ProSoundEffects, APMOfficial, Roblox); rincian di assets/audio/CREDITS.md.

local function id(number: number): string
	return `rbxassetid://{number}`
end

return table.freeze({
	music = id(1845913205),
	ambience = table.freeze({
		city = id(9112782240),
		night = id(9112764823),
		rain = id(9112853422),
	}),
	-- Beberapa isi = variasi yang dipilih acak
	sfx = table.freeze({
		collect = { id(9113728049), id(9113728042) },
		pay = { id(9113728042) },
		upgrade = { id(9116394545), id(9116395089), id(9116395085) },
		tenantIn = { id(9119447936) },
		tenantOut = { id(9126267420) },
		knock = { id(9120918417), id(9120918492), id(9120918534) },
		card = { id(9116394545) },
		stamp = { id(9126267420) },
		levelUp = { id(9114630316) }, -- gong hanya untuk perayaan
		profit = { id(1847213234) },
		loss = { id(12221976) },
		click = { id(15675059323) },
		error = { id(12221976) },
	}),
})
