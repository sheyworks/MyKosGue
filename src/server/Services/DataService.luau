--!strict
-- ProfileStore: session lock, autosave, dan BindToClose sudah ditangani library.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local ProfileStore = require(ServerScriptService.ServerPackages.ProfileStore)
local Schema = require("../Schema")

ProfileStore.SetConstant("AUTO_SAVE_PERIOD", 60)

local store = ProfileStore.New("PlayerData", Schema.template(Economy))
local profiles: { [Player]: any } = {}
local listeners: { (Player, any) -> () } = {}

local DataService = {}

function DataService.get(player: Player): any?
	local profile = profiles[player]
	return if profile then profile.Data else nil
end

function DataService.onLoaded(listener: (Player, any) -> ())
	table.insert(listeners, listener)
end

local function load(player: Player)
	-- Format User_{UserId} supaya bisa dihapus otomatis (right to be forgotten)
	local profile = store:StartSessionAsync(`User_{player.UserId}`, {
		Cancel = function()
			return player.Parent ~= Players
		end,
	})
	if not profile then
		player:Kick("Data gagal dimuat. Silakan masuk lagi.")
		return
	end

	local data = Schema.migrate(profile.Data)
	if not data then
		profile:EndSession()
		player:Kick("Versi data tidak cocok dengan server ini. Silakan masuk lagi.")
		return
	end

	profile.Data = data
	profile:AddUserId(player.UserId)
	profile:Reconcile()
	profile.OnSave:Connect(function()
		profile.Data.lastOnline = os.time()
	end)
	profile.OnSessionEnd:Connect(function()
		profiles[player] = nil
		player:Kick("Sesi data berakhir. Silakan masuk lagi.")
	end)

	if player.Parent ~= Players then
		profile:EndSession()
		return
	end
	profiles[player] = profile
	for _, listener in listeners do
		task.spawn(listener, player, profile.Data)
	end
end

function DataService.start()
	Players.PlayerAdded:Connect(load)
	for _, player in Players:GetPlayers() do
		task.spawn(load, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		local profile = profiles[player]
		if profile then
			profile:EndSession()
		end
	end)
end

return DataService
