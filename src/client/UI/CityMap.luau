--!strict
-- Mode Kota: satu peta datar (ringan di HP) dengan kawasan, jalan, landmark, dan kos pemain.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared") :: any
local Districts = require(Shared.Config.Districts) :: any
local Landmarks = require(Shared.Config.Landmarks) :: any
local Palette = require(Shared.Palette) :: any
local Plots = require(Shared.Config.Plots) :: any
local Travel = require(Shared.Rules.Travel) :: any

local WORLD = 2048

local player = Players.LocalPlayer

local CityMap = {}

local function make(className: string, parent: Instance, props: { [string]: any }): any
	local instance = Instance.new(className) :: any
	for key, value in props do
		instance[key] = value
	end
	instance.Parent = parent
	return instance
end

local function at(x: number, z: number): UDim2
	return UDim2.fromScale(x / WORLD + 0.5, z / WORLD + 0.5)
end

local function area(parent: Instance, x: number, z: number, w: number, d: number, color: Color3)
	make("Frame", parent, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = at(x, z),
		Size = UDim2.fromScale(w / WORLD, d / WORLD),
		BackgroundColor3 = color,
		BorderSizePixel = 0,
	})
end

local function caption(parent: Instance, x: number, z: number, text: string, width: number)
	make("TextLabel", parent, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = at(x, z),
		Size = UDim2.fromOffset(width, 30),
		Text = text,
		TextSize = 12,
		ZIndex = 2,
	})
end

-- `visit(plotId)` dipanggil saat tombol Kunjungi ditekan.
function CityMap.create(gui: ScreenGui, visit: (plotId: string) -> ()): () -> ()
	local window = make("Frame", gui, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.52),
		Size = UDim2.fromScale(0.84, 0.84),
		Visible = false,
		ZIndex = 4,
		BackgroundColor3 = Palette.HijauSawah,
	})
	make("UIAspectRatioConstraint", window, { AspectRatio = 1 })
	make("UICorner", window, { CornerRadius = UDim.new(0, 12) })

	area(window, -987, 0, 74, WORLD, Palette.BiruLaut)
	area(window, 0, 985, WORLD, 78, Palette.BiruLaut)
	area(window, 0, -942, 600, 164, Palette.BiruLaut)
	for _, rect in Travel.roadRects() do
		area(window, rect.x, rect.z, rect.w, rect.d, Palette.Aspal)
	end

	for _, landmark in Landmarks.list do
		area(window, landmark.x, landmark.z, 36, 36, Palette.EmasPrada)
		caption(window, landmark.x, landmark.z + 60, landmark.name, 90)
	end

	local plotButtons: { [string]: TextButton } = {}
	local selected: string? = nil
	local visitButton: TextButton

	for _, plot in Plots do
		local button = make("TextButton", window, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = at(plot.x, plot.z),
			Size = UDim2.fromScale(150 / WORLD, 150 / WORLD),
			TextScaled = true,
			ZIndex = 3,
		})
		plotButtons[plot.id] = button
		if plot.id:match("_1$") then
			local district = Districts[plot.district]
			caption(
				window,
				plot.x + 96,
				plot.z + 150,
				`{district.name}\nsewa ×{district.rent} • lahan ×{district.land}`,
				160
			)
		end
	end

	local function ownerOf(plotId: string): Player?
		for _, other in Players:GetPlayers() do
			if other:GetAttribute("PlotId") == plotId then
				return other
			end
		end
		return nil
	end

	local function refresh()
		for plotId, button in plotButtons do
			local owner = ownerOf(plotId)
			button.BackgroundColor3 = if owner == player
				then Palette.BataMerah
				elseif owner then Palette.OranyeSenja
				else Palette.BatuParas
			button.Text = if owner == player
				then "Kos lo"
				elseif owner then `{owner.DisplayName}\nLv{owner:GetAttribute("Level") or 1}`
				else ""
		end
		visitButton.Visible = selected ~= nil
	end

	for plotId, button in plotButtons do
		button.Activated:Connect(function()
			local owner = ownerOf(plotId)
			selected = if owner then plotId else nil
			if owner then
				visitButton.Text = if owner == player
					then "Pulang ke kos"
					else `Kunjungi {owner.DisplayName}`
			end
			refresh()
		end)
	end

	visitButton = make("TextButton", window, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -8),
		Size = UDim2.fromOffset(220, 44),
		Visible = false,
		ZIndex = 5,
	})
	visitButton.Activated:Connect(function()
		if selected then
			visit(selected)
			window.Visible = false
		end
	end)

	local close = make("TextButton", window, {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -8, 0, 8),
		Size = UDim2.fromOffset(44, 44),
		Text = "X",
		ZIndex = 5,
	})
	close.Activated:Connect(function()
		window.Visible = false
	end)
	CollectionService:AddTag(window, "CityMap")

	return function()
		selected = nil
		window.Visible = not window.Visible
		if window.Visible then
			refresh()
		end
	end
end

return CityMap
