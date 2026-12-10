--!strict
-- Mode Denah: kamera dari atas, atap hilang, dinding dipotong, warna status, tap kamar.
-- shortcut: belum ada pemilih lantai & Mode Kota; tambahkan saat lantai 2 (tahap 6) dan kota (tahap 7).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared") :: any
local Formulas = require(Shared.Formulas) :: any
local Palette = require(Shared.Palette) :: any
local HudController = require("./HudController")

local player = Players.LocalPlayer

local MAX_DISTANCE = 80 -- dari tepi plot sendiri
local PAN_LIMIT = 64 + 16
local MIN_ZOOM, MAX_ZOOM = 40, 220
local MIN_PITCH, MAX_PITCH = math.rad(55), math.rad(90)
local TRANSITION = 0.6
local CUT_HEIGHT = 3
local ICONS: { [string]: string } =
	{ Kosong = "○ Kosong", Lancar = "✔ Lancar", Telat = "⏰ Telat", Nunggak = "⚠ Nunggak" }

local active = false
local session = 0 -- membatalkan transisi lama
local plot: Model? = nil
local center = Vector3.zero
local pan = Vector3.zero
local yaw, pitch, zoom = 0, math.rad(65), 80
local rooms: { any } = {}
local cleanups: { () -> () } = {}
local straighten: TextButton

local DenahController = {}

local function cameraGoal(): CFrame
	return CFrame.new(center + pan)
		* CFrame.Angles(0, yaw, 0)
		* CFrame.Angles(-pitch, 0, 0)
		* CFrame.new(0, 0, zoom)
end

local function ownPlot(): Model?
	local plots = workspace:FindFirstChild("Plots")
	local id = player:GetAttribute("PlotId")
	local model = plots and id and plots:FindFirstChild(id)
	return if model and model:IsA("Model") then model else nil
end

local function near(model: Model): boolean
	local character = player.Character
	local origin = model:GetAttribute("Origin") :: Vector3
	if not character then
		return false
	end
	local position = character:GetPivot().Position
	local dx = math.max(math.abs(position.X - origin.X) - 64, 0)
	local dz = math.max(math.abs(position.Z - origin.Z) - 64, 0)
	return Vector2.new(dx, dz).Magnitude <= MAX_DISTANCE
end

local function paint()
	local model = plot
	if not model then
		return
	end
	local byId = {}
	for _, room in rooms do
		byId[room.id] = room
	end
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") and CollectionService:HasTag(part, "RoomTint") then
			local room = byId[part:GetAttribute("RoomId")]
			local status = Formulas.roomStatus(room and room.tenant)
			part.Color = Palette.Status[status]
			part.Transparency = 0.25
			local label = part:FindFirstChild("Ikon") :: BillboardGui?
			if not label then
				local billboard = Instance.new("BillboardGui")
				billboard.Name = "Ikon"
				billboard.Size = UDim2.fromOffset(110, 40)
				billboard.StudsOffset = Vector3.new(0, 5, 0)
				billboard.AlwaysOnTop = true
				local text = Instance.new("TextLabel")
				text.Size = UDim2.fromScale(1, 1)
				text.BackgroundColor3 = Palette.PanelKrem
				text.TextColor3 = Palette.Aspal
				text.Font = Enum.Font.BuilderSansBold
				text.TextSize = 15
				text.Parent = billboard
				billboard.Parent = part
				label = billboard
			end
			local text = (label :: BillboardGui):FindFirstChildWhichIsA("TextLabel") :: TextLabel
			text.Text = `{part:GetAttribute("RoomId")}\n{ICONS[status]}`
		end
	end
end

-- Semua perubahan di sini lokal (klien) dan dikembalikan saat keluar.
local function openRoof(model: Model)
	for _, part in model:GetDescendants() do
		if not part:IsA("BasePart") then
			continue
		end
		if part.Parent and CollectionService:HasTag(part.Parent, "Roof") then
			part.LocalTransparencyModifier = 1
			table.insert(cleanups, function()
				part.LocalTransparencyModifier = 0
			end)
		elseif CollectionService:HasTag(part, "CutawayWall") then
			local size, position = part.Size, part.Position
			part.Size = Vector3.new(size.X, CUT_HEIGHT, size.Z)
			part.Position = position - Vector3.new(0, (size.Y - CUT_HEIGHT) / 2, 0)
			table.insert(cleanups, function()
				part.Size, part.Position = size, position
			end)
		elseif CollectionService:HasTag(part, "RoomTint") then
			table.insert(cleanups, function()
				part.Transparency = 1
				local label = part:FindFirstChild("Ikon")
				if label then
					label:Destroy()
				end
			end)
		end
	end
end

local function step(delta: number)
	local direction = Vector3.zero
	if not UserInputService:GetFocusedTextBox() then
		for key, axis in
			{
				[Enum.KeyCode.W] = Vector3.new(0, 0, -1),
				[Enum.KeyCode.S] = Vector3.new(0, 0, 1),
				[Enum.KeyCode.A] = Vector3.new(-1, 0, 0),
				[Enum.KeyCode.D] = Vector3.new(1, 0, 0),
			}
		do
			if UserInputService:IsKeyDown(key) then
				direction += axis
			end
		end
	end
	local moved = pan + CFrame.Angles(0, yaw, 0) * direction * zoom * delta
	pan = Vector3.new(
		math.clamp(moved.X, -PAN_LIMIT, PAN_LIMIT),
		0,
		math.clamp(moved.Z, -PAN_LIMIT, PAN_LIMIT)
	)
	workspace.CurrentCamera.CFrame = cameraGoal()
end

local function exit()
	if not active then
		return
	end
	active = false
	session += 1
	RunService:UnbindFromRenderStep("Denah")
	for _, cleanup in cleanups do
		cleanup()
	end
	table.clear(cleanups)
	plot = nil
	straighten.Visible = false
	HudController.focus(nil)

	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		root.Anchored = false
	end
	workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
end

local function enter()
	local model = ownPlot()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not model or not near(model) or not humanoid or not root or not root:IsA("BasePart") then
		return
	end
	active = true
	session += 1
	local mine = session
	plot = model
	center = (model:GetAttribute("Origin") :: Vector3) + Vector3.new(0, 1.4, 0)
	pan, yaw, pitch, zoom = Vector3.zero, 0, math.rad(65), 80
	root.Anchored = true
	humanoid.Died:Once(exit)
	openRoof(model)
	paint()
	straighten.Visible = true

	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	local tween = TweenService:Create(camera, TweenInfo.new(TRANSITION), { CFrame = cameraGoal() })
	tween.Completed:Once(function()
		if active and session == mine then
			RunService:BindToRenderStep("Denah", Enum.RenderPriority.Camera.Value, step)
		end
	end)
	tween:Play()
end

local function toggle()
	if active then
		exit()
	else
		enter()
	end
end

local function drag(delta: Vector2)
	local scale = zoom / 600
	pan += CFrame.Angles(0, yaw, 0) * Vector3.new(-delta.X * scale, 0, -delta.Y * scale)
end

local function tap(position: Vector2)
	local model = plot
	if not model then
		return
	end
	local hitboxes = {}
	for _, part in model:GetChildren() do
		if CollectionService:HasTag(part, "RoomHitbox") then
			table.insert(hitboxes, part)
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = hitboxes
	local ray = workspace.CurrentCamera:ScreenPointToRay(position.X, position.Y)
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 1000, params)
	if hit then
		HudController.focus(hit.Instance:GetAttribute("RoomId") :: string)
	end
end

local function bindInput()
	local pressedAt: Vector2? = nil
	local rotating = false
	local lastPan, startZoom, lastRotation = Vector2.zero, 80, 0

	UserInputService.InputBegan:Connect(function(input, processed)
		if not active or processed then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseButton2 then
			rotating = true
			UserInputService.MouseBehavior = Enum.MouseBehavior.LockCurrentPosition
		elseif
			input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch
		then
			pressedAt = Vector2.new(input.Position.X, input.Position.Y)
		end
	end)
	UserInputService.InputChanged:Connect(function(input, processed)
		if not active then
			return
		end
		if input.UserInputType == Enum.UserInputType.MouseWheel and not processed then
			zoom = math.clamp(zoom - input.Position.Z * 10, MIN_ZOOM, MAX_ZOOM)
		elseif input.UserInputType == Enum.UserInputType.MouseMovement and rotating then
			yaw -= input.Delta.X * 0.005
			pitch = math.clamp(pitch + input.Delta.Y * 0.005, MIN_PITCH, MAX_PITCH)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton2 then
			rotating = false
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		elseif pressedAt and active then
			local position = Vector2.new(input.Position.X, input.Position.Y)
			-- Geser jauh = bukan tap
			if (position - pressedAt).Magnitude < 8 then
				tap(position)
			end
			pressedAt = nil
		end
	end)
	UserInputService.TouchPan:Connect(function(positions, translation, _, state, processed)
		if not active or processed or #positions ~= 1 then
			return
		end
		if state == Enum.UserInputState.Begin then
			lastPan = Vector2.zero
		end
		drag(translation - lastPan)
		lastPan = translation
	end)
	UserInputService.TouchPinch:Connect(function(_, scale, _, state, processed)
		if not active or processed then
			return
		end
		if state == Enum.UserInputState.Begin then
			startZoom = zoom
		end
		zoom = math.clamp(startZoom / scale, MIN_ZOOM, MAX_ZOOM)
	end)
	UserInputService.TouchRotate:Connect(function(_, rotation, _, state, processed)
		if not active or processed then
			return
		end
		if state == Enum.UserInputState.Begin then
			lastRotation = 0
		end
		yaw += rotation - lastRotation
		lastRotation = rotation
	end)
end

function DenahController.start()
	local open = HudController.addButton("🗺 Denah (M)", 140, toggle)
	open.AnchorPoint = Vector2.new(1, 1)
	open.Position = UDim2.new(1, -16, 1, -162)

	straighten = HudController.addButton("Luruskan", 110, function()
		yaw = math.rad(math.floor(math.deg(yaw) / 45 + 0.5) * 45)
	end)
	straighten.AnchorPoint = Vector2.new(1, 1)
	straighten.Position = UDim2.new(1, -16, 1, -214)
	straighten.Visible = false

	local context = Instance.new("InputContext")
	context.Name = "Denah"
	local action = Instance.new("InputAction")
	action.Name = "Toggle"
	action.Parent = context
	local binding = Instance.new("InputBinding")
	binding.KeyCode = Enum.KeyCode.M
	binding.Parent = action
	action.Pressed:Connect(toggle)
	context.Parent = ReplicatedStorage

	bindInput()
	player.CharacterRemoving:Connect(exit)

	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local state = remotes:WaitForChild("State") :: RemoteEvent
	state.OnClientEvent:Connect(function(newState)
		rooms = newState.rooms
		if active then
			-- Perabot dibangun ulang server; warna status ikut data terbaru
			paint()
		end
	end)
end

return DenahController
