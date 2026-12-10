--!strict
-- Mengubah data KosLayout jadi Part di workspace.Plots.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Palette = require(ReplicatedStorage.Shared.Palette)
local KosLayout = require("./KosLayout")

local PlotBuilder = {}

function PlotBuilder.build(plotId: string, origin: Vector3, floors: number): Model
	local model = Instance.new("Model")
	model.Name = plotId
	local roof = Instance.new("Model")
	roof.Name = "Atap"
	roof.Parent = model
	CollectionService:AddTag(roof, "Roof")

	for _, spec in KosLayout.build(floors) do
		local part = Instance.new("Part")
		part.Name = spec.name
		part.Anchored = true
		part.Size = Vector3.new(spec.size[1], spec.size[2], spec.size[3])
		part.Position = origin + Vector3.new(spec.pos[1], spec.pos[2], spec.pos[3])
		part.Color = (Palette :: any)[spec.color]
		part.Material = (Enum.Material :: any)[spec.material]
		part.CanCollide = spec.collide
		if spec.invisible then
			part.Transparency = 1
			part.CanTouch = false
			part.CastShadow = false
			part.CanQuery = spec.name == "RoomHitbox"
		end
		if spec.roomId then
			part:SetAttribute("RoomId", spec.roomId)
		end
		for _, tag in spec.tags do
			CollectionService:AddTag(part, tag)
		end
		if spec.name == "KotakSewa" then
			local prompt = Instance.new("ProximityPrompt")
			prompt.Name = "AmbilSewa"
			prompt.ActionText = "Ambil Sewa"
			prompt.ObjectText = "Kotak Sewa"
			prompt.MaxActivationDistance = 10
			prompt.RequiresLineOfSight = false
			prompt.Parent = part
		end
		part.Parent = if table.find(spec.tags, "Roof") then roof else model
	end

	local folder = workspace:FindFirstChild("Plots")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "Plots"
		folder.Parent = workspace
	end
	model.Parent = folder
	return model
end

return PlotBuilder
