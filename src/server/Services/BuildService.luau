--!strict
-- Upgrade fasilitas kamar.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Build = require(ReplicatedStorage.Shared.Rules.Build)
local Session = require("../Session")
local Staff = require(ReplicatedStorage.Shared.Rules.Staff)

local BuildService = {}

function BuildService.init()
	Session.action("UpgradeRoom", function(_, data, roomId, facility)
		return Build.upgrade(data, roomId, facility)
	end)
	Session.action("AddFloor", function(_, data)
		return Build.addFloor(data)
	end)
	Session.action("HireStaff", function(_, data, id)
		return Staff.hire(data, id)
	end)
	Session.action("FireStaff", function(_, data, id)
		return Staff.fire(data, id)
	end)
	Session.action("BuyAd", function(_, data)
		return Staff.buyAd(data)
	end)
end

return BuildService
