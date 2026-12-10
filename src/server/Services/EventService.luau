--!strict
-- Memunculkan event kartu tiap hari dan menerima jawabannya.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Economy = require(ReplicatedStorage.Shared.Config.Economy)
local Event = require(ReplicatedStorage.Shared.Rules.Event)
local Session = require("../Session")

local random = Random.new()
local function rng(): number
	return random:NextNumber()
end

-- shortcut: kartu & cooldown tidak disimpan, keluar-masuk menghapusnya; simpan di profil kalau disalahgunakan.
local cooldowns: { [Player]: { [string]: number } } = {}
local followUps: { [Player]: string } = {}

local EventService = {}

function EventService.tick(player: Player, data: any, nyepi: boolean)
	if nyepi or Session.events[player] then
		return
	end
	local followUp = followUps[player]
	if followUp then
		followUps[player] = nil
		Session.events[player] = { id = followUp }
		return
	end
	if rng() >= Economy.eventChancePerDay then
		return
	end
	cooldowns[player] = cooldowns[player] or {}
	local month = ReplicatedStorage:GetAttribute("Month") :: number
	local pending = Event.roll(data, month, cooldowns[player], rng)
	if pending then
		local event = Event.get(pending.id) :: any
		cooldowns[player][pending.id] = data.daysPlayed + event.cooldownDays
		Session.events[player] = pending
	end
end

function EventService.init()
	Players.PlayerRemoving:Connect(function(player)
		cooldowns[player] = nil
		followUps[player] = nil
	end)
	Session.action("ChooseEvent", function(player, data, eventId, index)
		local pending = Session.events[player]
		if not pending or pending.id ~= eventId then
			return "invalid"
		end
		local result, followUp = Event.resolve(data, pending, index, rng)
		if result == "ok" then
			Session.events[player] = nil
			followUps[player] = followUp
		end
		return result
	end)
end

return EventService
