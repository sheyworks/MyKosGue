--!strict
-- Definisi remote, validasi argumen, dan rate limit. Semua remote adalah RemoteFunction.

local RATE = 10 -- panggilan/detik per remote per pemain
local MAX_STRING = 200

local Net = {}

Net.Remotes = table.freeze({
	-- (district, terimaPlotCadangan) -> "ok" | "full" | "loading" | "invalid" | "limited"
	RequestPlot = table.freeze({ "string", "boolean" }),
	Sync = table.freeze({}), -- minta kiriman State
	AcceptTenant = table.freeze({ "string", "string" }), -- calonId, roomId
	RejectTenant = table.freeze({ "string" }), -- calonId
	CollectDebt = table.freeze({ "string", "string" }), -- roomId, cara
	UpgradeRoom = table.freeze({ "string", "string" }), -- roomId, fasilitas
	AddFloor = table.freeze({}),
	MaximizeRoom = table.freeze({ "string" }), -- roomId
	MassUpgrade = table.freeze({ "string" }), -- fasilitas
	HireStaff = table.freeze({ "string" }),
	FireStaff = table.freeze({ "string" }),
	BuyAd = table.freeze({}),
	ToggleScooter = table.freeze({}),
	TravelStop = table.freeze({ "string" }), -- id halte
	VisitPlot = table.freeze({ "string" }), -- plotId
	LikeKos = table.freeze({ "string" }), -- plotId
	SetProfile = table.freeze({ "string", "string" }), -- Mami/Papi, nama kos
	ChatTenant = table.freeze({ "string" }), -- roomId
	EvictTenant = table.freeze({ "string" }), -- roomId
	SwapTenant = table.freeze({ "string" }), -- calonId
	SetFilter = table.freeze({ "number" }), -- persen, 0 = mati
	ToggleClosed = table.freeze({}),
	CollectAll = table.freeze({ "string" }), -- cara
	ChooseEvent = table.freeze({ "string", "number" }), -- eventId, nomor pilihan
	BuyLand = table.freeze({}),
	BuildBusiness = table.freeze({ "string" }),
	UpgradeBusiness = table.freeze({ "string" }),
	TakeLoan = table.freeze({ "string" }), -- "bank" | "pinjol"
	SetMusic = table.freeze({ "boolean" }), -- true = musik dimatikan
})

function Net.validate(spec: { string }, ...: any): boolean
	if select("#", ...) ~= #spec then
		return false
	end
	for index, expected in spec do
		local value = select(index, ...)
		if typeof(value) ~= expected then
			return false
		end
		-- NaN dan inf lolos cek tipe
		if expected == "number" and (value ~= value or math.abs(value) == math.huge) then
			return false
		end
		if expected == "string" and #value > MAX_STRING then
			return false
		end
	end
	return true
end

export type Bucket = { tokens: number?, last: number? }

function Net.allow(bucket: Bucket, now: number): boolean
	local tokens = math.min(RATE, (bucket.tokens or RATE) + (now - (bucket.last or now)) * RATE)
	bucket.last = now
	if tokens < 1 then
		bucket.tokens = tokens
		return false
	end
	bucket.tokens = tokens - 1
	return true
end

local function remotesFolder(): Instance
	local replicated = game:GetService("ReplicatedStorage")
	local folder = replicated:FindFirstChild("Remotes")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "Remotes"
		folder.Parent = replicated
	end
	return folder :: Instance
end

-- Server saja. Kiriman satu arah ke klien.
function Net.event(name: string): RemoteEvent
	local remote = Instance.new("RemoteEvent")
	remote.Name = name
	remote.Parent = remotesFolder()
	return remote
end

-- Server saja. Dipanggil sekali per remote.
function Net.handle(name: string, handler: (Player, ...any) -> string)
	local folder = remotesFolder()
	local spec = (Net.Remotes :: any)[name]
	local buckets: { [Player]: Bucket } = {}
	game:GetService("Players").PlayerRemoving:Connect(function(player)
		buckets[player] = nil
	end)

	local remote = Instance.new("RemoteFunction")
	remote.Name = name
	remote.OnServerInvoke = function(player: Player, ...: any): string
		local bucket = buckets[player]
		if not bucket then
			bucket = {}
			buckets[player] = bucket
		end
		if not Net.allow(bucket, os.clock()) then
			return "limited"
		end
		if not Net.validate(spec, ...) then
			return "invalid"
		end
		return handler(player, ...)
	end
	remote.Parent = folder
end

return Net
