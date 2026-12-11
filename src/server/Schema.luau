--!strict
-- Profil default dan migrasi. Ubah skema = naikkan VERSION + tambah MIGRATIONS[versiLama].

local VERSION = 6

type Migrations = { [number]: (any) -> () }
local MIGRATIONS: Migrations = {
	-- Core loop: kotak sewa & hitungan tutup buku
	[1] = function(data)
		data.rentBox = 0
		data.monthIncome = 0
		data.daysPlayed = 0
		data.nextTenantId = 1
		data.closes = 0
	end,
	-- Brosur
	[2] = function(data)
		data.adDays = 0
	end,
	-- Lahan usaha
	[3] = function(data)
		data.landSlots = 0
	end,
	-- Filter calon, tutup pendaftaran, dan like
	[4] = function(data)
		data.filter = 0
		data.closed = false
		data.likes = {}
	end,
	-- Musik bisa dimatikan; acuan anti-lonjakan leaderboard
	[5] = function(data)
		data.musicOff = false
		data.board = {}
	end,
}

local Schema = {}

local function deepCopy(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for key, child in value do
		copy[key] = deepCopy(child)
	end
	return copy
end

-- Config/Economy dioper sebagai argumen supaya modul ini bisa dites tanpa Roblox.
function Schema.template(economy: {
	startCash: number,
	startReputation: number,
	roomsPerFloor: number,
}): any
	local rooms = {}
	for n = 1, economy.roomsPerFloor do
		table.insert(rooms, { id = `1-{n}`, facilities = {} })
	end
	return {
		version = VERSION,
		title = "Papi",
		kosName = "",
		passportStamps = {},
		cash = economy.startCash,
		gems = 0,
		reputation = economy.startReputation,
		level = 1,
		xp = 0,
		daysSinceClose = 0,
		daysPlayed = 0,
		closes = 0,
		rentBox = 0,
		monthIncome = 0,
		nextTenantId = 1,
		adDays = 0,
		landSlots = 0,
		filter = 0,
		closed = false,
		likes = {},
		musicOff = false,
		board = {},
		buildings = { { id = "main", type = "kos", floors = 1, rooms = rooms } },
		tenants = {},
		businesses = {},
		loans = {},
		staff = {},
		negativeMonths = 0,
		rebirths = 0,
		lastOnline = 0,
		stats = { totalEarned = 0 },
	}
end

-- Mengembalikan salinan termigrasi, atau nil kalau data tidak boleh disentuh server ini.
function Schema.migrate(data: any, migrations: Migrations?, target: number?): any?
	local goal = target or VERSION
	if data.version > goal then
		return nil
	end
	local copy = deepCopy(data)
	while copy.version < goal do
		local step = (migrations or MIGRATIONS)[copy.version]
		if not step or not pcall(step, copy) then
			return nil
		end
		copy.version += 1
	end
	return copy
end

return Schema
