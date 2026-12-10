--!strict
-- Warga & turis berjalan di trotoar dekat pemain. Hanya hiasan lokal, ringan untuk HP.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared") :: any
local Palette = require(Shared.Palette) :: any
local Travel = require(Shared.Rules.Travel) :: any

local COUNT, TOURIST_COUNT = 10, 16
local RANGE = 200
local SHIRTS = { "OranyeSenja", "BiruLaut", "BataMerah", "PutihKapur", "EmasPrada", "KayuJati" }

local player = Players.LocalPlayer
local random = Random.new()

local AmbientController = {}

type Walker = { body: Part, head: Part, from: Vector3, to: Vector3, at: number }

local function figure(size: Vector3, color: Color3, parent: Instance): Part
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Size = size
	part.Color = color
	part.Parent = parent
	return part
end

-- Ruas trotoar acak dalam jangkauan, atau nil.
local function path(around: Vector3): (Vector3?, Vector3?)
	local rects = Travel.roadRects()
	for _ = 1, 8 do
		local rect = rects[random:NextInteger(1, #rects)]
		local alongX = rect.w >= rect.d
		local half = math.max(rect.w, rect.d) / 2
		local side = (math.min(rect.w, rect.d) / 2 + 3)
			* (if random:NextNumber() < 0.5 then -1 else 1)
		local centre = if alongX then around.X - rect.x else around.Z - rect.z
		local offset = math.clamp(centre + random:NextNumber(-RANGE / 2, RANGE / 2), -half, half)
		local goal = math.clamp(offset + random:NextNumber(-80, 80), -half, half)
		local function point(value: number): Vector3
			return if alongX
				then Vector3.new(rect.x + value, 2, rect.z + side)
				else Vector3.new(rect.x + side, 2, rect.z + value)
		end
		local start = point(offset)
		if (start - around).Magnitude <= RANGE and math.abs(goal - offset) > 5 then
			return start, point(goal)
		end
	end
	return nil, nil
end

function AmbientController.start()
	local folder = Instance.new("Folder")
	folder.Name = "Warga"
	folder.Parent = workspace
	local walkers: { Walker } = {}

	RunService.Heartbeat:Connect(function(delta)
		local character = player.Character
		if not character then
			return
		end
		local around = character:GetPivot().Position
		-- Nyepi: jalan kosong
		local wanted = if ReplicatedStorage:GetAttribute("Nyepi")
			then 0
			elseif ReplicatedStorage:GetAttribute("Tourist") then TOURIST_COUNT
			else COUNT

		for index = #walkers, 1, -1 do
			local walker = walkers[index]
			local length = (walker.to - walker.from).Magnitude
			walker.at += delta * 6 / length
			local position = walker.from:Lerp(walker.to, math.min(walker.at, 1))
			if index > wanted or (position - around).Magnitude > RANGE + 20 then
				walker.body:Destroy()
				walker.head:Destroy()
				table.remove(walkers, index)
				continue
			end
			if walker.at >= 1 then
				walker.from, walker.to, walker.at = walker.to, walker.from, 0
			end
			walker.body.Position = position
			walker.head.Position = position + Vector3.new(0, 2.2, 0)
		end

		if #walkers < wanted then
			local from, to = path(around)
			if from and to then
				local shirt = Palette[SHIRTS[random:NextInteger(1, #SHIRTS)]]
				local body = figure(Vector3.new(1.8, 3, 1.2), shirt, folder)
				local head = figure(Vector3.new(1.5, 1.5, 1.5), Palette.Pasir, folder)
				head.Shape = Enum.PartType.Ball
				body.Position, head.Position = from, from + Vector3.new(0, 2.2, 0)
				table.insert(walkers, { body = body, head = head, from = from, to = to, at = 0 })
			end
		end
	end)
end

return AmbientController
