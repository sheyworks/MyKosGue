--!strict
-- Interaksi antar-pemain. `day` = nomor hari dunia nyata.

local Economy = require("../Config/Economy")

local Social = {}

-- "ok" | "liked" (sudah hari ini)
function Social.like(liker: any, targetId: string, target: any, day: number): string
	if liker.likes[targetId] == day then
		return "liked"
	end
	liker.likes[targetId] = day
	target.reputation = math.min(target.reputation + Economy.likeReputation, 100)
	return "ok"
end

return Social
