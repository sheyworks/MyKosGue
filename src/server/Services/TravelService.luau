--!strict
-- Halte bus, "Kunjungi" dari peta kota, dan skuter.
-- shortcut: skuter = jalan cepat + model nempel (tanpa pose duduk); pindah ke Character Controller
-- Library kalau butuh animasi atau fisika kendaraan.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local City = require(ReplicatedStorage.Shared.Config.City)
local Net = require(ReplicatedStorage.Shared.Net)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Plots = require(ReplicatedStorage.Shared.Config.Plots)
local Travel = require(ReplicatedStorage.Shared.Rules.Travel)

local TravelService = {}

local function dismount(character: Model)
	local scooter = character:FindFirstChild("Skuter")
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if scooter then
		scooter:Destroy()
		if humanoid then
			humanoid.WalkSpeed = City.walkSpeed
		end
	end
end

local function mount(character: Model, root: BasePart, humanoid: Humanoid)
	local scooter = Instance.new("Model")
	scooter.Name = "Skuter"
	local function piece(size: Vector3, offset: Vector3, color: Color3)
		local part = Instance.new("Part")
		part.Size = size
		part.Color = color
		part.CFrame = root.CFrame * CFrame.new(offset)
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.Massless = true
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = root
		weld.Part1 = part
		weld.Parent = part
		part.Parent = scooter
	end
	local colors = Palette :: any
	piece(Vector3.new(1.6, 0.6, 4), Vector3.new(0, -2.2, 0), colors.BiruLaut)
	piece(Vector3.new(0.6, 1.4, 1.4), Vector3.new(0, -2.4, -2.2), colors.Aspal)
	piece(Vector3.new(0.6, 1.4, 1.4), Vector3.new(0, -2.4, 2.2), colors.Aspal)
	piece(Vector3.new(0.4, 3, 0.4), Vector3.new(0, -0.8, -1.9), colors.BiruLaut)
	piece(Vector3.new(2.6, 0.4, 0.4), Vector3.new(0, 0.6, -1.9), colors.Aspal)
	scooter.Parent = character
	humanoid.WalkSpeed = City.scooterSpeed
end

local function parts(player: Player): (Model?, BasePart?, Humanoid?)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not root:IsA("BasePart") or not humanoid or humanoid.Health <= 0 then
		return nil, nil, nil
	end
	return character, root, humanoid
end

local function teleport(player: Player, character: Model, destination: Vector3)
	dismount(character)
	-- StreamingEnabled: muat dulu daerah tujuan supaya tidak jatuh
	pcall(player.RequestStreamAroundAsync, player, destination)
	if character.Parent then
		character:PivotTo(CFrame.new(destination))
	end
end

local function nyepi(): boolean
	return ReplicatedStorage:GetAttribute("Nyepi") == true
end

local function toggleScooter(player: Player): string
	local character, root, humanoid = parts(player)
	if not character or not root or not humanoid then
		return "invalid"
	end
	if character:FindFirstChild("Skuter") then
		dismount(character)
		return "ok"
	end
	local result = Travel.canRide(root.Position.X, root.Position.Z, nyepi())
	if result == "ok" then
		mount(character, root, humanoid)
	end
	return result
end

local function travelStop(player: Player, stopId: string): string
	local character, root = parts(player)
	if not character or not root then
		return "invalid"
	end
	if not Travel.nearStop(root.Position.X, root.Position.Z) then
		return "stop"
	end
	for _, stop in City.stops do
		if stop.id == stopId then
			teleport(player, character, Vector3.new(stop.x + 6, 5, stop.z + 6))
			return "ok"
		end
	end
	return "invalid"
end

-- Hanya ke plot yang sedang dipakai pemain.
local function visit(player: Player, plotId: string): string
	local character = parts(player)
	if not character then
		return "invalid"
	end
	for _, other in Players:GetPlayers() do
		if other:GetAttribute("PlotId") == plotId then
			for _, plot in Plots do
				if plot.id == plotId then
					teleport(player, character, Vector3.new(plot.x, 4, plot.z + 54))
					return "ok"
				end
			end
		end
	end
	return "invalid"
end

function TravelService.init()
	Net.handle("ToggleScooter", toggleScooter)
	Net.handle("TravelStop", travelStop)
	Net.handle("VisitPlot", visit)
end

-- Turun otomatis di area pura dan saat Nyepi
function TravelService.start()
	while true do
		task.wait(0.5)
		for _, player in Players:GetPlayers() do
			local character, root = parts(player)
			if
				character
				and root
				and (nyepi() or Travel.inSacred(root.Position.X, root.Position.Z))
			then
				dismount(character)
			end
		end
	end
end

return TravelService
