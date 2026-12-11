--!strict
-- Panggilan Mami/Papi dan nama kos. Nama yang tampil ke orang lain selalu hasil filter.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")

local Net = require(ReplicatedStorage.Shared.Net)
local Onboarding = require(ReplicatedStorage.Shared.Rules.Onboarding)
local DataService = require("./DataService")
local Session = require("../Session")

local COOLDOWN = 60 -- batas Roblox untuk teks buatan pemain

local lastSubmit: { [Player]: number } = {}

local IdentityService = {}

local function filtered(player: Player, text: string): string?
	local ok, result = pcall(function()
		return TextService:FilterStringAsync(text, player.UserId)
			:GetNonChatStringForBroadcastAsync()
	end)
	return if ok then result else nil
end

local function setProfile(player: Player, title: string, name: string): string
	local data = DataService.get(player)
	if not data then
		return "loading"
	end
	local clean = Onboarding.validName(name)
	if (title ~= "Mami" and title ~= "Papi") or not clean then
		return "name"
	end
	if os.clock() - (lastSubmit[player] or -COOLDOWN) < COOLDOWN then
		return "cooldown"
	end
	lastSubmit[player] = os.clock()
	local shown = filtered(player, clean)
	if not shown then
		return "filter"
	end
	data.title = title
	data.kosName = clean
	player:SetAttribute("KosName", shown)
	Session.push(player)
	return "ok"
end

function IdentityService.init()
	-- Pengaturan, bukan aksi kos: boleh dari mana saja
	Net.handle("SetMusic", function(player: Player, off: boolean): string
		local data = DataService.get(player)
		if not data then
			return "loading"
		end
		data.musicOff = off
		Session.push(player)
		return "ok"
	end)
	Net.handle("SetProfile", setProfile)
	DataService.onLoaded(function(player, data)
		if data.kosName ~= "" then
			player:SetAttribute("KosName", filtered(player, data.kosName))
			Session.push(player)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastSubmit[player] = nil
	end)
end

return IdentityService
