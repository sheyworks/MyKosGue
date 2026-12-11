--!strict
-- Kepemilikan plot per server. Klien membaca atribut Player "District" dan "PlotId".

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Districts = require(ReplicatedStorage.Shared.Config.Districts)
local Net = require(ReplicatedStorage.Shared.Net)
local Plots = require(ReplicatedStorage.Shared.Config.Plots)
local DataService = require("./DataService")
local PlotAssign = require("../PlotAssign")
local PlotBuilder = require("../PlotBuilder")
local KosLayout = require("../KosLayout")

-- Di jalan depan Bandara Dewata, jadi skuter bisa langsung dipanggil
local ARRIVAL = Vector3.new(6, 4, 400)

local owners: { [string]: Player } = {}
local models: { [Player]: Model } = {}

local PlotService = {}

local function moveToPlot(player: Player, character: Model, target: CFrame)
	-- StreamingEnabled: muat dulu daerah tujuan supaya tidak jatuh
	pcall(player.RequestStreamAroundAsync, player, target.Position)
	if character.Parent then
		character:PivotTo(target)
	end
end

local function claim(
	player: Player,
	district: string,
	allowFallback: boolean,
	stay: boolean?
): boolean
	local plotId = PlotAssign.pick(Plots, owners, district, allowFallback)
	local data = DataService.get(player)
	if not plotId or not data then
		return false
	end
	owners[plotId] = player
	player:SetAttribute("PlotId", plotId)

	for _, plot in Plots do
		if plot.id == plotId then
			local origin = Vector3.new(plot.x, 0, plot.z - KosLayout.shiftZ)
			models[player] =
				PlotBuilder.build(plotId, plot.district, origin, data.buildings[1].floors)

			local spawn = KosLayout.spawn
			local at = origin + Vector3.new(spawn[1], spawn[2], spawn[3])
			local front = CFrame.lookAt(at, at + Vector3.zAxis)
			player.CharacterAdded:Connect(function(character)
				task.defer(moveToPlot, player, character, front)
			end)
			if player.Character and not stay then
				task.spawn(moveToPlot, player, player.Character, front)
			end
		end
	end
	return true
end

local function request(player: Player, district: string, allowFallback: boolean): string
	local data = DataService.get(player)
	if not data then
		return "loading"
	end
	-- Kawasan dipilih sekali
	if not (Districts :: any)[district] or (data.district and data.district ~= district) then
		return "invalid"
	end
	if player:GetAttribute("PlotId") then
		return "ok"
	end
	if not claim(player, district, allowFallback, true) then
		return "full"
	end
	data.district = district
	player:SetAttribute("District", district)
	player:SetAttribute("Arrival", true) -- klien menampilkan pemandu
	return "ok"
end

function PlotService.init()
	DataService.onLoaded(function(player, data)
		if data.district then
			player:SetAttribute("District", data.district)
			claim(player, data.district, false)
		else
			local function land(character: Model)
				if not data.district then
					task.defer(moveToPlot, player, character, CFrame.new(ARRIVAL))
				end
			end
			player.CharacterAdded:Connect(land)
			if player.Character then
				land(player.Character)
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		for plotId, owner in owners do
			if owner == player then
				owners[plotId] = nil
			end
		end
		if models[player] then
			models[player]:Destroy()
			models[player] = nil
		end
	end)
	Net.handle("RequestPlot", request)
end

return PlotService
