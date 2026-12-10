--!strict
-- Membangun greybox Kota Dewata di workspace.City saat server mulai.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Calendar = require(ReplicatedStorage.Shared.Config.Calendar)
local City = require(ReplicatedStorage.Shared.Config.City)
local Landmarks = require(ReplicatedStorage.Shared.Config.Landmarks)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Plots = require(ReplicatedStorage.Shared.Config.Plots)
local Travel = require(ReplicatedStorage.Shared.Rules.Travel)
local CityLayout = require("../CityLayout")

local CityService = {}

local function label(part: BasePart, text: string, height: number, distance: number)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(170, 34)
	gui.StudsOffsetWorldSpace = Vector3.new(0, height, 0)
	gui.MaxDistance = distance
	local title = Instance.new("TextLabel")
	title.Size = UDim2.fromScale(1, 1)
	title.BackgroundColor3 = (Palette :: any).PanelKrem
	title.TextColor3 = (Palette :: any).Aspal
	title.Font = Enum.Font.FredokaOne
	title.TextScaled = true
	title.Text = text
	title.Parent = gui
	gui.Parent = part
end

local function makePart(spec: any): Part
	local part = Instance.new("Part")
	part.Name = spec.name
	part.Anchored = true
	part.Size = Vector3.new(spec.size[1], spec.size[2], spec.size[3])
	part.Position = Vector3.new(spec.pos[1], spec.pos[2], spec.pos[3])
	part.Color = (Palette :: any)[spec.color]
	part.Material = (Enum.Material :: any)[spec.material]
	part.TopSurface = Enum.SurfaceType.Smooth
	if spec.shape == "Cylinder" then
		-- Sumbu silinder Roblox mendatar (X); ditegakkan
		part.Shape = Enum.PartType.Cylinder
		part.Size = Vector3.new(spec.size[2], spec.size[1], spec.size[3])
		part.CFrame = CFrame.new(part.Position) * CFrame.Angles(0, 0, math.rad(90))
	elseif spec.shape == "Ball" then
		part.Shape = Enum.PartType.Ball
	end
	part.CanCollide = spec.collide
	part.CanQuery = spec.collide
	part.CastShadow = math.max(spec.size[1], spec.size[2], spec.size[3]) >= 2
	return part
end

function CityService.init()
	local folder = Instance.new("Folder")
	folder.Name = "City"
	for _, group in CityLayout.build(City.stops :: any, Landmarks.list, Travel.roadRects()) do
		local model = Instance.new("Model")
		model.Name = group.name
		if group.persistent then
			model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
		end
		if group.landmark then
			model:SetAttribute("LandmarkId", group.landmark)
		end
		if group.noBuild then
			CollectionService:AddTag(model, "NoBuild")
		end
		for index, spec in group.parts do
			local part = makePart(spec)
			if spec.name == "PapanHalte" then
				for _, stop in City.stops do
					if stop.id == spec.roomId then
						label(part, `Halte {stop.name}`, 4, 120)
					end
				end
				local prompt = Instance.new("ProximityPrompt")
				prompt.Name = "Halte"
				prompt.ActionText = "Naik Bus"
				prompt.ObjectText = "Halte"
				prompt.MaxActivationDistance = 12
				prompt.RequiresLineOfSight = false
				prompt.Parent = part
			elseif group.landmark and index == 1 then
				label(part, (Landmarks.list :: any)[group.landmark].name, 40, 500)
			end
			part.Parent = model
		end
		model.Parent = folder
	end

	local baseplate = workspace:FindFirstChild("Baseplate")
	if baseplate then
		baseplate:Destroy() -- diganti TanahKota
	end
	local spawn = workspace:FindFirstChildWhichIsA("SpawnLocation")
	if spawn then
		-- Alun-alun di samping Monumen
		spawn.Position = Vector3.new(70, 0.5, -190)
		spawn.Anchored = true
	end
	local dressing = CityLayout.dressing(City.banjar :: any, City.gates :: any)
	local trim = Instance.new("Model")
	trim.Name = dressing.name
	for _, spec in dressing.parts do
		makePart(spec).Parent = trim
	end
	trim.Parent = folder
	folder.Parent = workspace

	-- Sawah menguning di bulan panen
	local function ripen()
		local month = ReplicatedStorage:GetAttribute("Month")
		local color = if month and (Calendar.harvestMonths :: any)[month]
			then (Palette :: any).EmasPrada
			else (Palette :: any).HijauSawah
		for _, part in (folder :: any).sawah_subak:GetChildren() do
			if part.Name == "Padi" then
				part.Color = color
			end
		end
	end
	ReplicatedStorage:GetAttributeChangedSignal("Month"):Connect(ripen)
	ripen()
	local layout = CityLayout.penjor(Travel.roadRects(), Plots :: any, Landmarks.list)
	local penjor = Instance.new("Model")
	penjor.Name = layout.name
	for _, spec in layout.parts do
		local part = makePart(spec)
		part.CanCollide = false
		part.Parent = penjor
	end
	local function celebrate()
		penjor.Parent = if ReplicatedStorage:GetAttribute("Holiday") == "galungan"
			then folder
			else nil
	end
	ReplicatedStorage:GetAttributeChangedSignal("Holiday"):Connect(celebrate)
	celebrate()
end

return CityService
