--!strict
-- Tombol Kota & Skuter, dan menu halte bus.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared") :: any
local City = require(Shared.Config.City) :: any
local CityMap = require(script.Parent.Parent.UI.CityMap) :: any
local HudController = require("./HudController")

local player = Players.LocalPlayer

local TravelController = {}

local function stopMenu(gui: ScreenGui): Frame
	local menu = Instance.new("Frame")
	menu.AnchorPoint = Vector2.new(0.5, 0.5)
	menu.Position = UDim2.fromScale(0.5, 0.52)
	menu.Size = UDim2.fromOffset(420, 280)
	menu.Visible = false
	menu.ZIndex = 4
	menu:AddTag("Panel")
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromOffset(190, 52)
	grid.CellPadding = UDim2.fromOffset(10, 10)
	grid.HorizontalAlignment = Enum.HorizontalAlignment.Center
	grid.VerticalAlignment = Enum.VerticalAlignment.Center
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = menu
	menu.Parent = gui

	local function entry(order: number, text: string, onClick: () -> ())
		local button = Instance.new("TextButton")
		button.Text = text
		button.LayoutOrder = order
		button.Activated:Connect(onClick)
		button.Parent = menu
		return button
	end

	for index, stop in City.stops do
		entry(index, stop.name, function()
			menu.Visible = false
			HudController.invoke("TravelStop", stop.id)
		end)
	end
	entry(#City.stops + 1, "Batal", function()
		menu.Visible = false
	end)
	return menu
end

function TravelController.start()
	local open = HudController.addButton("🏙 Kota", 130, function() end)
	local gui = open.Parent :: ScreenGui
	local toggleMap = CityMap.create(gui, function(plotId: string)
		HudController.invoke("VisitPlot", plotId)
	end)
	open.AnchorPoint = Vector2.new(1, 1)
	open.Position = UDim2.new(1, -164, 1, -110)
	open.Activated:Connect(toggleMap)

	local scooter = HudController.addButton("🛵 Skuter", 130, function()
		HudController.invoke("ToggleScooter")
	end)
	scooter.AnchorPoint = Vector2.new(1, 1)
	scooter.Position = UDim2.new(1, -164, 1, -162)

	-- Kolom ini dipakai pemilih lantai selama Mode Denah
	player:GetAttributeChangedSignal("Denah"):Connect(function()
		local denah = player:GetAttribute("Denah") == true
		open.Visible = not denah
		scooter.Visible = not denah
	end)
	-- Zoom keluar melewati batas Mode Denah
	player:GetAttributeChangedSignal("BukaKota"):Connect(toggleMap)

	local menu = stopMenu(gui)
	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		if prompt.Name == "Halte" then
			menu.Visible = true
		end
	end)
end

return TravelController
