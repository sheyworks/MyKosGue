--!strict
-- Mode Kota: peta wisata datar (ringan di HP). Ketuk kawasan untuk info & kunjungan;
-- landmark berupa pin bernomor dengan legenda di samping supaya tidak ada label menumpuk.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared") :: any
local Districts = require(Shared.Config.Districts) :: any
local Landmarks = require(Shared.Config.Landmarks) :: any
local MapLayout = require(Shared.Rules.MapLayout) :: any
local Palette = require(Shared.Palette) :: any
local Plots = require(Shared.Config.Plots) :: any
local Travel = require(Shared.Rules.Travel) :: any

local WORLD = 2048

local player = Players.LocalPlayer

local CityMap = {}

local function make(
	className: string,
	parent: Instance,
	props: { [string]: any }?,
	tag: string?
): any
	local instance = Instance.new(className) :: any
	for key, value in props or {} do
		instance[key] = value
	end
	if tag then
		CollectionService:AddTag(instance, tag)
	end
	instance.Parent = parent
	return instance
end

local function at(x: number, z: number): UDim2
	return UDim2.fromScale(x / WORLD + 0.5, z / WORLD + 0.5)
end

local function corner(parent: Instance, radius: UDim)
	make("UICorner", parent, { CornerRadius = radius })
end

local function area(
	parent: Instance,
	x: number,
	z: number,
	w: number,
	d: number,
	color: Color3,
	z_index: number?
): Frame
	return make("Frame", parent, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = at(x, z),
		Size = UDim2.fromScale(w / WORLD, d / WORLD),
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		ZIndex = z_index or 1,
	})
end

local function line(parent: Instance, text: string, order: number, tag: string?): TextLabel
	return make("TextLabel", parent, {
		Text = text,
		LayoutOrder = order,
		Size = UDim2.new(1, -8, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		TextSize = 15,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, tag)
end

local function drawGround(map: Frame)
	-- Laut barat & selatan dengan pantainya, danau di utara
	area(map, -935, 0, 40, WORLD, Palette.Pasir)
	area(map, 0, 935, WORLD, 40, Palette.Pasir)
	area(map, -990, 0, 70, WORLD, Palette.BiruLaut)
	area(map, 0, 990, WORLD, 70, Palette.BiruLaut)
	corner(area(map, 0, -942, 600, 164, Palette.BiruLaut), UDim.new(0.4, 0))
	for _, rect in Travel.roadRects() do
		area(map, rect.x, rect.z, math.max(rect.w, 22), math.max(rect.d, 22), Palette.PanelKrem)
	end
end

-- `visit(plotId)` dipanggil saat tombol Kunjungi ditekan.
function CityMap.create(gui: ScreenGui, visit: (plotId: string) -> ()): () -> ()
	local window = make("Frame", gui, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, -16, 1, -8),
		Visible = false,
		ZIndex = 4,
	}, "Panel")
	make("UISizeConstraint", window, { MaxSize = Vector2.new(960, 580) })

	local body = make("Frame", window, {
		Position = UDim2.fromOffset(8, 8),
		Size = UDim2.new(1, -16, 1, -16),
		BackgroundTransparency = 1,
	})
	make("UIListLayout", body, {
		FillDirection = Enum.FillDirection.Horizontal,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 10),
	})
	-- Peta persegi setinggi jendela (judul ada di kolom kanan supaya peta besar di HP)
	-- shortcut: mengandalkan layar mendatar (default Roblox), susun ulang kalau potret didukung
	local map = make("Frame", body, {
		LayoutOrder = 1,
		Size = UDim2.fromScale(1, 1),
		SizeConstraint = Enum.SizeConstraint.RelativeYY,
		BackgroundColor3 = Palette.HijauSawah,
		BorderSizePixel = 0,
		ClipsDescendants = true,
	})
	corner(map, UDim.new(0, 12))

	local column = make("Frame", body, {
		LayoutOrder = 2,
		Size = UDim2.fromScale(0, 1),
		BackgroundTransparency = 1,
	})
	make("UIFlexItem", column, { FlexMode = Enum.UIFlexMode.Fill })
	make("TextLabel", column, {
		Size = UDim2.new(1, -52, 0, 44),
		Text = "Peta Kota Dewata",
		TextXAlignment = Enum.TextXAlignment.Left,
	}, "Title")
	local close = make("TextButton", column, {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.fromOffset(44, 44),
		Text = "X",
	}, "Secondary")
	close.Activated:Connect(function()
		window.Visible = false
	end)
	make("Frame", column, {
		Position = UDim2.fromOffset(0, 48),
		Size = UDim2.new(1, 0, 0, 2),
		BackgroundColor3 = Palette.EmasPrada,
		BorderSizePixel = 0,
	})
	local side = make("ScrollingFrame", column, {
		Position = UDim2.fromOffset(0, 54),
		Size = UDim2.new(1, 0, 1, -54),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 6,
	})
	make("UIListLayout", side, { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 6) })

	drawGround(map)

	local selected = "denpasar"
	local zoneStrokes: { [string]: UIStroke } = {}
	local plotPins: { [string]: TextLabel } = {}
	local refresh: () -> ()

	for _, zone in MapLayout.zones(Plots) do
		local button = make("TextButton", map, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = at(zone.x, zone.z),
			Size = UDim2.fromScale(zone.w / WORLD, zone.d / WORLD),
			Text = "",
			BackgroundColor3 = Palette.PanelKrem,
			BackgroundTransparency = 0.15,
			ZIndex = 2,
		})
		zoneStrokes[zone.district] = make("UIStroke", button, {
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		})
		button.Activated:Connect(function()
			selected = zone.district
			refresh()
		end)
		make("TextLabel", map, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = at(zone.x, zone.z - 60),
			Size = UDim2.fromOffset(110, 18),
			Text = Districts[zone.district].name,
			Font = Enum.Font.FredokaOne,
			TextSize = 14,
			ZIndex = 3,
		})
	end
	for _, plot in Plots do
		local pin = make("TextLabel", map, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = at(plot.x, plot.z + 55),
			Size = UDim2.fromScale(120 / WORLD, 120 / WORLD),
			TextScaled = true,
			ZIndex = 3,
		}, "Solid")
		corner(pin, UDim.new(0.25, 0))
		make("UIStroke", pin, {
			Color = Palette.KayuJati,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		})
		plotPins[plot.id] = pin
	end

	local pins = MapLayout.pins(Landmarks.list)
	for number, pin in pins do
		local mark = make("TextLabel", map, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = at(pin.x, pin.z),
			Size = UDim2.fromOffset(22, 22),
			Text = tostring(number),
			Font = Enum.Font.BuilderSansBold,
			TextSize = 14,
			BackgroundColor3 = Palette.EmasPrada,
			ZIndex = 4,
		}, "Solid")
		corner(mark, UDim.new(0.5, 0))
	end

	local function ownerOf(plotId: string): Player?
		for _, other in Players:GetPlayers() do
			if other:GetAttribute("PlotId") == plotId then
				return other
			end
		end
		return nil
	end

	local function fillSide()
		for _, child in side:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		local order = 0
		local function nextOrder(): number
			order += 1
			return order
		end
		local district = Districts[selected]
		line(side, district.name, nextOrder(), "Title")
		line(side, `Sewa ×{district.rent}  •  Harga lahan ×{district.land}`, nextOrder())
		line(side, `👥 {district.tenants}`, nextOrder())
		line(side, `⚠ {district.risk}`, nextOrder())

		for _, plot in Plots do
			if plot.district ~= selected then
				continue
			end
			local owner = ownerOf(plot.id)
			local card = make("Frame", side, {
				LayoutOrder = nextOrder(),
				Size = UDim2.new(1, -8, 0, 56),
			}, "Card")
			make("TextLabel", card, {
				Position = UDim2.fromOffset(8, 0),
				Size = UDim2.new(1, -126, 1, 0),
				Text = if owner == player
					then "★ Kos lo"
					elseif owner then `{owner.DisplayName} • Lv{owner:GetAttribute("Level") or 1}`
					else "Plot kosong",
				TextSize = 15,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextTruncate = Enum.TextTruncate.AtEnd,
			})
			if owner then
				local go = make("TextButton", card, {
					AnchorPoint = Vector2.new(1, 0.5),
					Position = UDim2.new(1, -6, 0.5, 0),
					Size = UDim2.fromOffset(108, 44),
					Text = if owner == player then "Pulang" else "Kunjungi",
				})
				go.Activated:Connect(function()
					window.Visible = false
					visit(plot.id)
				end)
			end
		end

		line(side, "Landmark", nextOrder(), "Title")
		for number, pin in pins do
			line(side, `{number}. {pin.name}`, nextOrder())
		end
	end

	function refresh() -- dideklarasikan di atas
		for district, stroke in zoneStrokes do
			local active = district == selected
			stroke.Color = if active then Palette.OranyeSenja else Palette.KayuJati
			stroke.Thickness = if active then 3 else 1
		end
		for plotId, pin in plotPins do
			local owner = ownerOf(plotId)
			pin.BackgroundColor3 = if owner == player
				then Palette.BataMerah
				elseif owner then Palette.OranyeSenja
				else Palette.PutihKapur
			pin.TextColor3 = Palette.PutihKapur
			pin.Text = if owner == player then "★" elseif owner then "●" else ""
		end
		fillSide()
	end

	CollectionService:AddTag(window, "CityMap")

	return function()
		window.Visible = not window.Visible
		if window.Visible then
			for _, plot in Plots do
				if plot.id == player:GetAttribute("PlotId") then
					selected = plot.district
				end
			end
			refresh()
		end
	end
end

return CityMap
