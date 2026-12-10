--!strict
-- Satu sumber waktu. Kalender diturunkan dari jam server Roblox, jadi sama di semua server.
-- Klien membaca atribut ReplicatedStorage "Day", "Month", "Holiday", "Rainy", "Tourist", "Nyepi".

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Formulas = require(ReplicatedStorage.Shared.Formulas)

local TimeService = {}

local function publish()
	local date = Formulas.gameDate(workspace:GetServerTimeNow())
	ReplicatedStorage:SetAttribute("Month", date.month)
	ReplicatedStorage:SetAttribute("Holiday", Formulas.holiday(date.month, date.day))
	ReplicatedStorage:SetAttribute("Rainy", date.rainy)
	ReplicatedStorage:SetAttribute("Tourist", date.tourist)
	ReplicatedStorage:SetAttribute("Nyepi", date.nyepi)
	ReplicatedStorage:SetAttribute("Day", date.day)
end

function TimeService.start()
	while true do
		publish()
		task.wait(1)
	end
end

return TimeService
