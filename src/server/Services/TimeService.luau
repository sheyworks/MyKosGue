--!strict
-- Satu sumber waktu. Kalender diturunkan dari jam server Roblox, jadi sama di semua server.
-- Klien membaca atribut ReplicatedStorage "Day", "Month", "Rainy", "Tourist", "Nyepi".

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Formulas = require(ReplicatedStorage.Shared.Formulas)

local TimeService = {}

local function publish()
	local date = Formulas.gameDate(workspace:GetServerTimeNow())
	ReplicatedStorage:SetAttribute("Day", date.day)
	ReplicatedStorage:SetAttribute("Month", date.month)
	ReplicatedStorage:SetAttribute("Rainy", date.rainy)
	ReplicatedStorage:SetAttribute("Tourist", date.tourist)
	ReplicatedStorage:SetAttribute("Nyepi", date.nyepi)
end

function TimeService.start()
	while true do
		publish()
		task.wait(1)
	end
end

return TimeService
