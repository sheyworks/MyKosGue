--!strict
-- Skor leaderboard = total aset. Lonjakan > 10x dalam 1 jam ditahan (AGENTS-mekanik).

local Economy = require("../Config/Economy")

local WINDOW = 3600
local JUMP = 10

local Leaderboard = {}

-- `ref` = acuan jam ini { score, time }. Mengembalikan skor yang boleh terbit dan acuan baru.
function Leaderboard.publish(ref: any?, assets: number, now: number): (number, any)
	local score = math.max(math.floor(assets), 0)
	if not ref or not ref.time or now - ref.time >= WINDOW then
		return score, { score = score, time = now }
	end
	-- Pemain baru yang asetnya masih kecil tidak dianggap melonjak
	if score > math.max(ref.score, Economy.startCash) * JUMP then
		return ref.score, ref
	end
	return score, ref
end

return Leaderboard
