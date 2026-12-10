--!strict
-- Langkah pemain baru: nama kos, petunjuk pertama, dan landmark yang dilewati dari bandara.

local Onboarding = {}

-- Nama yang sudah dirapikan, atau nil kalau tidak boleh. Filter kata dilakukan server.
function Onboarding.validName(name: string): string?
	local trimmed = name:match("^%s*(.-)%s*$") :: string
	local length = utf8.len(trimmed)
	if not length or length < 3 or length > 20 or trimmed:find("%c") then
		return nil
	end
	return trimmed
end

-- "tenant" | "collect" | "close" | nil (sudah tutup buku pertama)
function Onboarding.step(
	closes: number,
	tenants: number,
	totalEarned: number,
	rentBox: number
): string?
	if closes > 0 then
		return nil
	elseif tenants == 0 then
		return "tenant"
	elseif totalEarned == 0 and rentBox > 0 then
		return "collect"
	end
	return "close"
end

-- Landmark terdekat dari plot. Pura dan bandara (titik awal) tidak dipakai.
function Onboarding.landmarkFor(plot: any, landmarks: { [string]: any }): string
	local best, distance = "monumen", math.huge
	for id, landmark in landmarks do
		local d = (landmark.x - plot.x) ^ 2 + (landmark.z - plot.z) ^ 2
		if not landmark.sacred and id ~= "bandara" and d < distance then
			best, distance = id, d
		end
	end
	return best
end

return Onboarding
