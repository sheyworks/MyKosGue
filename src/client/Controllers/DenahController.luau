--!strict
-- Mode Denah: kamera dari atas, atap hilang, dinding dipotong, warna status, tap kamar.
-- Zoom keluar melewati batas = pindah ke Mode Kota (UI/CityMap, lewat atribut "BukaKota").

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
local FLOOR_HEIGHT = 14
local WALL_DROP = 6 -- barang dinding turun setinggi ini saat tembok dipotong
local ICONS: { [string]: string } =
	{ Kosong = "○ Kosong", Lancar = "✔ Lancar", Telat = "⏰ Telat", Nunggak = "⚠ Nunggak" }

local active = false
local session = 0 -- membatalkan transisi lama
local plot: Model? = nil
local center = Vector3.zero
local pan = Vector3.zero
local yaw, pitch, zoom = 0, math.rad(65), 80
local rooms: { any } = {}
local floors = 1 -- lantai gedung yang sedang dilihat
local ownFloors = 1
local foreign = false -- melihat kos pemain lain: tanpa status & aksi
local shown: number? = 1 -- lantai yang dilihat; nil = tampilkan atap
local floorButtons: { TextButton } = {}
local cleanups: { () -> () } = {}
local straighten: TextButton
local open: TextButton

local DenahController = {}

local function cameraGoal(): CFrame
	local height = Vector3.new(0, ((shown or floors) - 1) * FLOOR_HEIGHT, 0)
	return CFrame.new(center + pan + height)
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
	if not character then
		return false
	end
	local position = character:GetPivot().Position
	local plotCenter = model:GetAttribute("Center") :: Vector3
	local dx = math.max(math.abs(position.X - plotCenter.X) - 64, 0)
	local dz = math.max(math.abs(position.Z - plotCenter.Z) - 64, 0)
	return Vector2.new(dx, dz).Magnitude <= MAX_DISTANCE
end

-- Plot sendiri kalau dekat, kalau tidak plot pemain lain yang dekat.
local function target(): (Model?, boolean)
	local mine = ownPlot()
	if mine and near(mine) then
		return mine, false
	end
	local plots = workspace:FindFirstChild("Plots")
	if plots then
		for _, model in plots:GetChildren() do
			if model:IsA("Model") and near(model) then
				return model, true
			end
		end
	end
	return nil, false
end

local function floorOf(part: Instance): number?
	for _, tag in CollectionService:GetTags(part) do
		local floor = tag:match("^Floor_(%d+)$")
		if floor then
			return tonumber(floor)
		end
	end
	return nil
end

local function paint()
	local model = plot
	if not model or foreign then
		return
	end
	local byId = {}
	for _, room in rooms do
		byId[room.id] = room
	end
	for _, part in model:GetChildren() do
		if
			part:IsA("BasePart")
			and CollectionService:HasTag(part, "RoomTint")
			and floorOf(part) == shown
		then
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

-- Semua perubahan di sini lokal (klien) dan dikembalikan lewat restore().
local function restore()
	for _, cleanup in cleanups do
		cleanup()
	end
	table.clear(cleanups)
end

local function applyView()
	local model = plot
	if not model then
		return
	end
	restore()
	-- Dibaca NpcController: penghuni di lantai tersembunyi ikut disembunyikan
	player:SetAttribute("DenahPlot", model.Name)
	player:SetAttribute("DenahLantai", shown)
	for _, part in model:GetDescendants() do
		if not part:IsA("BasePart") then
			continue
		end
		local floor = floorOf(part)
		if CollectionService:HasTag(part, "RoomTint") then
			table.insert(cleanups, function()
				part.Transparency = 1
				local label = part:FindFirstChild("Ikon")
				if label then
					label:Destroy()
				end
			end)
		end
		if not shown then
			continue -- tampilkan atap: gedung utuh
		end
		local isRoof = part.Parent ~= nil and CollectionService:HasTag(part.Parent, "Roof")
		-- Tangga di lantai yang dilihat dipotong setinggi dinding
		local tallStep = floor == shown
			and part.Name == "AnakTangga"
			and part.Position.Y > center.Y + (shown - 1) * FLOOR_HEIGHT + CUT_HEIGHT
		-- Jendela, ambang pintu, pegangan, dll. akan melayang di atas dinding yang dipotong
		local detail = floor == shown and CollectionService:HasTag(part, "CutawayDetail")
		if isRoof or tallStep or detail or (floor and floor > shown) then
			part.LocalTransparencyModifier = 1
		elseif floor and floor < shown then
			part.LocalTransparencyModifier = 0.6
		elseif floor and CollectionService:HasTag(part, "WallMount") then
			local position = part.Position
			part.Position = position - Vector3.new(0, WALL_DROP, 0)
			table.insert(cleanups, function()
				part.Position = position
			end)
		elseif floor and CollectionService:HasTag(part, "CutawayWall") then
			local size, position = part.Size, part.Position
			part.Size = Vector3.new(size.X, CUT_HEIGHT, size.Z)
			part.Position = position - Vector3.new(0, (size.Y - CUT_HEIGHT) / 2, 0)
			table.insert(cleanups, function()
				part.Size, part.Position = size, position
			end)
		end
		table.insert(cleanups, function()
			part.LocalTransparencyModifier = 0
		end)
	end
	paint()
end

-- Tombol: Atap, L{n} … L1
local function showFloorButtons(visible: boolean)
	for index, button in floorButtons do
		local floor = index - 1 -- 0 = atap
		button.Visible = visible and floor <= floors
		button.Position =
			UDim2.new(1, -16, 1, -110 - (if floor == 0 then floors else floor - 1) * 52)
		local selected = (floor == 0 and not shown) or floor == shown
		if selected then
			CollectionService:RemoveTag(button, "Secondary")
		else
			CollectionService:AddTag(button, "Secondary")
		end
		button.Text = (if selected then "● " else "")
			.. (if floor == 0 then "Atap" else `L{floor}`)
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
	player:SetAttribute("Denah", false)
	player:SetAttribute("DenahPlot", nil)
	RunService:UnbindFromRenderStep("Denah")
	restore()
	showFloorButtons(false)
	plot = nil
	straighten.Visible = false
	open.Text = "🗺\nDenah"
	HudController.focus(nil)

	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		root.Anchored = false
	end
	workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
end

local function enter()
	local model, other = target()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not model or not humanoid or not root or not root:IsA("BasePart") then
		return
	end
	active = true
	session += 1
	player:SetAttribute("Denah", true)
	local mine = session
	plot = model
	foreign = other
	floors = if other then (model:GetAttribute("Floors") :: number?) or 1 else ownFloors
	center = (model:GetAttribute("Origin") :: Vector3) + Vector3.new(0, 1.4, 0)
	pan, yaw, pitch, zoom = Vector3.zero, 0, math.rad(65), 80
	root.Anchored = true
	humanoid.Died:Once(exit)
	shown = floors
	applyView()
	showFloorButtons(true)
	straighten.Visible = true
	open.Text = "🗺\nKeluar"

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

local function setZoom(value: number)
	if value > MAX_ZOOM + 20 then
		exit()
		player:SetAttribute("BukaKota", os.clock())
		return
	end
	zoom = math.clamp(value, MIN_ZOOM, MAX_ZOOM)
end

local function drag(delta: Vector2)
	local scale = zoom / 600
	pan += CFrame.Angles(0, yaw, 0) * Vector3.new(-delta.X * scale, 0, -delta.Y * scale)
end

local function tap(position: Vector2)
	local model = plot
	if not model or foreign then
		return
	end
	local hitboxes = {}
	for _, part in model:GetChildren() do
		if CollectionService:HasTag(part, "RoomHitbox") and floorOf(part) == shown then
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
			setZoom(zoom - input.Position.Z * 25)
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
		setZoom(startZoom / scale)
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
	open = HudController.addDock("🗺", "Denah", 2, toggle)

	straighten = HudController.addDock("🧭", "Luruskan", 3, function()
		yaw = math.rad(math.floor(math.deg(yaw) / 45 + 0.5) * 45)
	end)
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

	for floor = 0, 4 do
		local button: TextButton
		button = HudController.addButton("", 70, function()
			shown = if floor == 0 then nil else floor
			applyView()
			showFloorButtons(true)
		end)
		button.AnchorPoint = Vector2.new(1, 1)
		button.Visible = false
		floorButtons[floor + 1] = button
	end

	bindInput()
	player.CharacterRemoving:Connect(exit)

	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local state = remotes:WaitForChild("State") :: RemoteEvent
	state.OnClientEvent:Connect(function(newState)
		rooms = newState.rooms
		local built = newState.floors ~= ownFloors
		ownFloors = newState.floors
		if active and not foreign then
			floors = ownFloors
			-- Server bisa membangun ulang perabot atau seluruh gedung: terapkan lagi tampilannya
			if built then
				shown = floors
			end
			applyView()
			showFloorButtons(true)
		end
	end)
end

return DenahController
