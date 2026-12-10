--!strict
-- Upgrade fasilitas kamar.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Build = require(ReplicatedStorage.Shared.Rules.Build)
local Session = require("../Session")

local BuildService = {}

function BuildService.init()
	Session.action("UpgradeRoom", function(_, data, roomId, facility)
		return Build.upgrade(data, roomId, facility)
	end)
	Session.action("AddFloor", function(_, data)
		return Build.addFloor(data)
	end)
end

return BuildService
