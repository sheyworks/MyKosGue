--!strict
-- Leaderboard bawaan Roblox: leaderstats untuk tab "Here", OrderedDataStore untuk tab
-- "Friends" & "Global" (store ini harus didaftarkan di Creator Hub).

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Board = require(ReplicatedStorage.Shared.Rules.Leaderboard)
local Level = require(ReplicatedStorage.Shared.Rules.Level)
local DataService = require("./DataService")

local STORE = "AsetJuragan"
local SHOW_EVERY, SAVE_EVERY = 10, 120

local LeaderboardService = {}

local saved: { [Player]: number } = {}

local function show(player: Player): number?
	local data = DataService.get(player)
	if not data then
		return nil
	end
	local score, ref = Board.publish(data.board, Level.assets(data), os.time())
	data.board = ref

	local stats = player:FindFirstChild("leaderstats")
	if not stats then
		stats = Instance.new("Folder")
		stats.Name = "leaderstats"
		local value = Instance.new("IntValue")
		value.Name = "Aset"
		value.Parent = stats
		stats.Parent = player
	end
	((stats :: any).Aset :: IntValue).Value = score
	return score
end

local function save(player: Player, score: number?)
	-- Studio tidak menulis, supaya uji coba tidak mengotori peringkat asli
	if not score or saved[player] == score or RunService:IsStudio() then
		return
	end
	saved[player] = score
	local ok, message = pcall(function()
		DataStoreService:GetOrderedDataStore(STORE):SetAsync(tostring(player.UserId), score)
	end)
	if not ok then
		saved[player] = nil
		warn(`leaderboard gagal disimpan: {message}`)
	end
end

function LeaderboardService.init()
	Players.PlayerRemoving:Connect(function(player)
		saved[player] = nil
	end)
end

function LeaderboardService.start()
	local elapsed = 0
	while true do
		task.wait(SHOW_EVERY)
		elapsed += SHOW_EVERY
		for _, player in Players:GetPlayers() do
			local score = show(player)
			if elapsed % SAVE_EVERY == 0 or saved[player] == nil then
				save(player, score)
			end
		end
	end
end

return LeaderboardService
