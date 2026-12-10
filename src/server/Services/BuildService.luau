--!strict
-- Upgrade fasilitas kamar.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Build = require(ReplicatedStorage.Shared.Rules.Build)
local Session = require("../Session")
local Business = require(ReplicatedStorage.Shared.Rules.Business)
local Staff = require(ReplicatedStorage.Shared.Rules.Staff)

local BuildService = {}

function BuildService.init()
	Session.action("UpgradeRoom", function(_, data, roomId, facility)
		return Build.upgrade(data, roomId, facility)
	end)
	Session.action("MaximizeRoom", function(_, data, roomId)
		return Build.maximize(data, roomId)
	end)
	Session.action("MassUpgrade", function(_, data, facility)
		return Build.massUpgrade(data, facility)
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
	Session.action("BuyLand", function(_, data)
		return Business.buyLand(data)
	end)
	Session.action("BuildBusiness", function(_, data, id)
		return Business.build(data, id)
	end)
	Session.action("UpgradeBusiness", function(_, data, id)
		return Business.upgrade(data, id)
	end)
	Session.action("BuyAd", function(_, data)
		return Staff.buyAd(data)
	end)
end

return BuildService
