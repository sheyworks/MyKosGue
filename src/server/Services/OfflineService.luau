--!strict
-- Progres offline saat join. Hasilnya dikirim lewat atribut pemain supaya tidak balapan dengan klien.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Formulas = require(ReplicatedStorage.Shared.Formulas)
local Offline = require(ReplicatedStorage.Shared.Rules.Offline)
local DataService = require("./DataService")

local OfflineService = {}

function OfflineService.init()
	DataService.onLoaded(function(player, data)
		local month = Formulas.gameDate(workspace:GetServerTimeNow()).month
		local report = Offline.settle(data, os.time(), month)
		if report then
			player:SetAttribute("OfflineSeconds", report.away)
			player:SetAttribute("OfflineCash", report.earned)
		end
	end)
end

return OfflineService
