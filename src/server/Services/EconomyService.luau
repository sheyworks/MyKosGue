--!strict
-- Putaran harian, tutup buku, dan kotak sewa.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Shared.Net)
local Economy = require(ReplicatedStorage.Shared.Rules.Economy)
local Loan = require(ReplicatedStorage.Shared.Rules.Loan)
local DataService = require("./DataService")
local TenantService = require("./TenantService")
local EventService = require("./EventService")
local Session = require("../Session")

local BOX_RANGE = 15

local random = Random.new()
local function rng(): number
	return random:NextNumber()
end

local EconomyService = {}

local function newDay()
	local month = ReplicatedStorage:GetAttribute("Month") :: number
	local nyepi = ReplicatedStorage:GetAttribute("Nyepi") == true
	for _, player in Players:GetPlayers() do
		local data = DataService.get(player)
		if data and player:GetAttribute("PlotId") then
			Economy.tickDay(data, month, rng, ReplicatedStorage:GetAttribute("Day") :: number)
			TenantService.tick(player, data, nyepi)
			EventService.tick(player, data, nyepi)
			local report = if Economy.closeDue(data) then Economy.close(data) else nil
			Session.push(player, report)
		end
	end
end

-- Exploiter bisa memicu prompt dari mana saja, jadi pemilik dan jarak dicek lagi.
local function onPrompt(prompt: ProximityPrompt, player: Player)
	local data = DataService.get(player)
	local plotId = player:GetAttribute("PlotId")
	local box = prompt.Parent
	if
		prompt.Name ~= "AmbilSewa"
		or not data
		or not plotId
		or not box
		or not box:IsA("BasePart")
	then
		return
	end
	local character = player.Character
	local model = box.Parent
	if not character or not model or model.Name ~= plotId then
		return
	end
	if (character:GetPivot().Position - box.Position).Magnitude > BOX_RANGE then
		return
	end
	Economy.collectBox(data)
	Session.push(player)
end

function EconomyService.init()
	ProximityPromptService.PromptTriggered:Connect(onPrompt)
	Session.action("TakeLoan", function(_, data, kind)
		return Loan.take(data, kind)
	end)
	Net.handle("Sync", function(player: Player): string
		local data = DataService.get(player)
		if not data then
			return "loading"
		end
		TenantService.welcome(player, data)
		Session.push(player)
		return "ok"
	end)
end

function EconomyService.start()
	ReplicatedStorage:GetAttributeChangedSignal("Day"):Connect(newDay)
end

return EconomyService
