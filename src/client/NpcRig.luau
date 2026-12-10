--!strict
-- Satu NPC lokal: salinan rig R15 yang diwarnai, diberi aksesori, lalu digerakkan & dianimasikan.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared") :: any
local Config = require(Shared.Config.Npc) :: any
local Palette = require(Shared.Palette) :: any

export type Rig = {
	model: Model,
	root: BasePart,
	label: TextLabel,
	pose: (pose: string, speed: number) -> (),
	prop: (name: string?) -> (),
	place: (x: number, y: number, z: number, yaw: number, pose: string) -> (),
}

local function weld(limb: BasePart, size: Vector3, offset: CFrame, color: string): Part
	local part = Instance.new("Part")
	part.Size = size
	part.Color = Palette[color]
	part.Material = Enum.Material.SmoothPlastic
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Massless = true
	part.CFrame = limb.CFrame * offset
	local joint = Instance.new("Weld")
	joint.Part0 = limb
	joint.Part1 = part
	joint.C0 = offset
	joint.Parent = part
	part.Parent = limb.Parent
	return part
end

local function ball(part: Part)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = part
end

local function dress(model: Model, look: any)
	local function limb(name: string): BasePart
		return model:FindFirstChild(name) :: BasePart
	end
	local function paint(color: string, ...: string)
		for _, name in { ... } do
			limb(name).Color = Palette[color]
		end
	end
	paint(look.skin, "Head", "LeftHand", "RightHand")
	paint(look.shirt, "UpperTorso", "LeftUpperArm", "RightUpperArm")
	paint(if look.longSleeves then look.shirt else look.skin, "LeftLowerArm", "RightLowerArm")
	paint(look.pants, "LowerTorso", "LeftUpperLeg", "RightUpperLeg")
	paint(if look.longPants then look.pants else look.skin, "LeftLowerLeg", "RightLowerLeg")
	paint(look.shoes, "LeftFoot", "RightFoot")

	local head, torso, hips = limb("Head"), limb("UpperTorso"), limb("LowerTorso")
	local h = head.Size
	local front = -torso.Size.Z / 2

	if look.hair ~= "botak" then
		ball(
			weld(
				head,
				Vector3.new(h.X * 1.16, h.Y * 0.75, h.Z * 1.16),
				CFrame.new(0, h.Y * 0.3, h.Z * 0.07),
				look.hairColor
			)
		)
		if look.hair == "panjang" then
			weld(
				head,
				Vector3.new(h.X * 1.08, h.Y * 1.1, h.Z * 0.3),
				CFrame.new(0, -h.Y * 0.15, h.Z * 0.45),
				look.hairColor
			)
		elseif look.hair == "cepol" then
			ball(
				weld(
					head,
					Vector3.new(0.6, 0.6, 0.6),
					CFrame.new(0, h.Y * 0.45, h.Z * 0.55),
					look.hairColor
				)
			)
		end
	end

	local function has(item: string): boolean
		return table.find(look.items, item) ~= nil
	end
	if has("ransel") then
		weld(torso, Vector3.new(1.4, 1.5, 0.7), CFrame.new(0, 0, -front + 0.35), "BataMerah")
	end
	if has("kacamata") then
		weld(head, Vector3.new(h.X * 0.8, 0.16, 0.08), CFrame.new(0, 0.08, -h.Z / 2), "Aspal")
	end
	if has("dasi") then
		weld(torso, Vector3.new(0.22, 1.2, 0.06), CFrame.new(0, 0, front - 0.03), "BiruTua")
	end
	if has("kamera") then
		weld(torso, Vector3.new(0.6, 0.4, 0.3), CFrame.new(0, -0.1, front - 0.15), "Aspal")
	end
	if has("celemek") then
		weld(hips, Vector3.new(1.4, 1.4, 0.1), CFrame.new(0, -0.5, front - 0.08), "Pasir")
	end
	if has("topi") then
		weld(head, Vector3.new(2, 0.12, 2), CFrame.new(0, h.Y * 0.45, 0), "Pasir")
		weld(head, Vector3.new(1.1, 0.45, 1.1), CFrame.new(0, h.Y * 0.45 + 0.28, 0), "Pasir")
	end
	if has("caping") then
		for level, width in { 2.4, 1.5, 0.7 } do
			weld(
				head,
				Vector3.new(width, 0.18, width),
				CFrame.new(0, h.Y * 0.42 + level * 0.18, 0),
				"AlangAlang"
			)
		end
	end
	if has("ikatKepala") then
		weld(
			head,
			Vector3.new(h.X * 1.14, 0.18, h.Z * 1.14),
			CFrame.new(0, h.Y * 0.25, 0),
			"OranyeSenja"
		)
	end
	if has("koper") then
		weld(limb("RightHand"), Vector3.new(0.6, 1.4, 1.1), CFrame.new(0.1, -0.8, 0), "BiruTua")
	end
	if has("papan") then
		weld(
			torso,
			Vector3.new(0.25, 4.6, 1.3),
			CFrame.new(torso.Size.X / 2 + 0.6, -0.3, 0),
			"OranyeSenja"
		)
	end
end

local NpcRig = {}

function NpcRig.new(template: Model, look: any, key: string): Rig
	local model = template:Clone()
	model.Name = key
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.EvaluateStateMachine = false -- tanpa fisika; posisi diatur dari jadwal
	local colors = model:FindFirstChild("Body Colors")
	if colors then
		colors:Destroy()
	end
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			part.CastShadow = false
		end
	end
	root.Anchored = true

	dress(model, look)
	model:ScaleTo(look.scale)
	local height = humanoid.HipHeight + root.Size.Y / 2

	local head = model:FindFirstChild("Head") :: BasePart
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(64, 28)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 1.8, 0)
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextScaled = true
	label.Text = ""
	label.Parent = gui
	gui.Parent = head

	local animator = humanoid:FindFirstChildOfClass("Animator") :: Animator
	local tracks: { [string]: AnimationTrack } = {}
	local current = ""

	local function track(name: string): AnimationTrack
		local loaded = tracks[name]
		if not loaded then
			local animation = Instance.new("Animation")
			animation.AnimationId = Config.animations[name]
			loaded = animator:LoadAnimation(animation)
			loaded.Looped = true
			tracks[name] = loaded
		end
		return loaded :: AnimationTrack
	end

	local function pose(name: string, speed: number)
		if name == "walk" then
			track("walk"):AdjustSpeed(speed / Config.walkAnimationSpeed / look.scale)
		end
		if name == current then
			return
		end
		current = name
		for _, playing in tracks do
			playing:Stop(0.2)
		end
		if name == "lie" then
			return
		end
		if name == "work" then
			track("idle"):Play(0.2)
		end
		track(name):Play(0.2)
		if name == "walk" then
			track("walk"):AdjustSpeed(speed / Config.walkAnimationSpeed / look.scale)
		end
	end

	local held: { Part } = {}
	local holding: string? = nil
	local function prop(name: string?)
		if name == holding then
			return
		end
		holding = name
		for _, part in held do
			part:Destroy()
		end
		table.clear(held)
		local hand = model:FindFirstChild("RightHand") :: BasePart
		local s = look.scale
		-- Lengan terjulur ke depan: sumbu tangan +Z = bawah, -Y = depan
		if name == "sapu" then
			held = {
				weld(hand, Vector3.new(0.18, 0.18, 3.4) * s, CFrame.new(0, -0.1, s), "KayuJati"),
				weld(
					hand,
					Vector3.new(0.9, 0.7, 0.35) * s,
					CFrame.new(0, -0.1, 2.8 * s),
					"AlangAlang"
				),
			}
		elseif name == "gembor" then
			held = {
				weld(hand, Vector3.new(0.8, 1, 0.8) * s, CFrame.new(0, -0.1, 0.5 * s), "Tosca"),
				weld(
					hand,
					Vector3.new(0.18, 0.9, 0.18) * s,
					CFrame.new(0, -0.9 * s, 0.3 * s),
					"Tosca"
				),
			}
		end
	end

	-- Animasi duduk menjuntaikan kaki, jadi tiap yang duduk dibawakan bangku
	local stool = Instance.new("Part")
	stool.Size = Vector3.new(1.8, 0.82, 1.2) * look.scale
	stool.Color = Palette.KayuJati
	stool.Material = Enum.Material.Wood
	stool.Anchored = true
	stool.CanCollide = false
	stool.CanQuery = false
	stool.CanTouch = false
	stool.CastShadow = false

	local function place(x: number, y: number, z: number, yaw: number, name: string)
		local turn = CFrame.Angles(0, yaw, 0)
		if name == "sit" then
			stool.CFrame = CFrame.new(x, y + stool.Size.Y / 2, z) * turn
			stool.Parent = model
		else
			stool.Parent = nil
		end
		if name == "lie" then
			root.CFrame = CFrame.new(x, y + root.Size.Z * 0.6, z)
				* turn
				* CFrame.Angles(math.pi / 2, 0, 0)
		elseif name == "sit" then
			root.CFrame = CFrame.new(x, y + root.Size.Y * 1.16, z) * turn
		else
			root.CFrame = CFrame.new(x, y + height, z) * turn
		end
	end

	return {
		model = model,
		root = root,
		label = label,
		pose = pose,
		prop = prop,
		place = place,
	}
end

return NpcRig
