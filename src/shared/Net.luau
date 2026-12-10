--!strict
-- Definisi remote, validasi argumen, dan rate limit. Semua remote adalah RemoteFunction.

local RATE = 10 -- panggilan/detik per remote per pemain
local MAX_STRING = 200

local Net = {}

Net.Remotes = table.freeze({
	-- (district, terimaPlotCadangan) -> "ok" | "full" | "loading" | "invalid" | "limited"
	RequestPlot = table.freeze({ "string", "boolean" }),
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

-- Server saja. Dipanggil sekali per remote.
function Net.handle(name: string, handler: (Player, ...any) -> string)
	local replicated = game:GetService("ReplicatedStorage")
	local folder = replicated:FindFirstChild("Remotes")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "Remotes"
		folder.Parent = replicated
	end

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
