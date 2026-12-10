--!strict
-- Memberi stempel saat pemain berada di dekat landmark.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Passport = require(ReplicatedStorage.Shared.Rules.Passport)
local DataService = require("./DataService")
local Session = require("../Session")

local PassportService = {}

function PassportService.start()
	while true do
		task.wait(1)
		local month = ReplicatedStorage:GetAttribute("Month") :: number?
		for _, player in Players:GetPlayers() do
			local data = DataService.get(player)
			local character = player.Character
			if month and data and data.district and character then
				local position = character:GetPivot().Position
				local new = Passport.visit(data, position.X, position.Z, month)
				if #new > 0 then
					Session.push(player, nil, new)
				end
			end
		end
	end
end

return PassportService
