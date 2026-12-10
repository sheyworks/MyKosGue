--!strict
-- Like kos tetangga. Harus sedang berada di kos itu.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage.Shared.Net)
local Plots = require(ReplicatedStorage.Shared.Config.Plots)
local Social = require(ReplicatedStorage.Shared.Rules.Social)
local DataService = require("./DataService")
local Session = require("../Session")

local REACH = 100 -- dari titik tengah plot

local SocialService = {}

local function like(player: Player, plotId: string): string
	local data = DataService.get(player)
	local character = player.Character
	if not data or not character then
		return "loading"
	end
	for _, owner in Players:GetPlayers() do
		local target = DataService.get(owner)
		if owner ~= player and target and owner:GetAttribute("PlotId") == plotId then
			for _, plot in Plots do
				if plot.id == plotId then
					local position = character:GetPivot().Position
					if Vector2.new(position.X - plot.x, position.Z - plot.z).Magnitude > REACH then
						return "far"
					end
					local day = math.floor(os.time() / 86400)
					local result = Social.like(data, tostring(owner.UserId), target, day)
					if result == "ok" then
						Session.push(owner)
					end
					return result
				end
			end
		end
	end
	return "invalid"
end

function SocialService.init()
	Net.handle("LikeKos", like)
end

return SocialService
