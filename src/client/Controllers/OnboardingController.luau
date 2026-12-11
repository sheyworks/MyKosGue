--!strict
-- Pemandu pemain baru: garis penunjuk bandara -> landmark -> kos, nama kos, dan petunjuk.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared") :: any
local Landmarks = require(Shared.Config.Landmarks) :: any
local Onboarding = require(Shared.Rules.Onboarding) :: any
local Palette = require(Shared.Palette) :: any
local Plots = require(Shared.Config.Plots) :: any
local HudController = require("./HudController")

local HINTS = {
	tenant = "Buka Buku Kos, terima penghuni pertama",
	collect = "Ambil sewa di Kotak Sewa depan kos",
	close = "Rawat penghuni sampai tutup buku pertama",
}

local player = Players.LocalPlayer

local OnboardingController = {}

local function make(className: string, parent: Instance, props: { [string]: any }): any
	local instance = Instance.new(className) :: any
	for key, value in props do
		instance[key] = value
	end
	instance.Parent = parent
	return instance
end

-- Garis dari karakter ke target berikutnya.
local function guide(hint: TextLabel)
	local plot: any = nil
	for _, candidate in Plots do
		if candidate.id == player:GetAttribute("PlotId") then
			plot = candidate
		end
	end
	if not plot then
		return
	end
	local via = Landmarks.list[Onboarding.landmarkFor(plot, Landmarks.list)]
	local targets = {
		{ x = via.x, z = via.z, reach = math.max(via.w, via.d) / 2 + 30, name = via.name },
		{ x = plot.x, z = plot.z + 54, reach = 20, name = "kos lo" },
	}

	local marker = make("Part", workspace, {
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		Transparency = 1,
		Size = Vector3.one,
	})
	local goal = make("Attachment", marker, {})
	local beam = make("Beam", marker, {
		Attachment1 = goal,
		Color = ColorSequence.new(Palette.EmasPrada),
		Width0 = 1,
		Width1 = 1,
		FaceCamera = true,
	})

	local step = 1
	local connection: RBXScriptConnection
	connection = RunService.Heartbeat:Connect(function()
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not root then
			return
		end
		local target = targets[step]
		marker.Position = Vector3.new(target.x, 6, target.z)
		local start: any = root:FindFirstChild("Pemandu")
		if not start then
			start = make("Attachment", root, { Name = "Pemandu" })
		end
		beam.Attachment0 = start
		hint.Text = `Ikuti garis emas ke {target.name} (pakai 🛵 Skuter)`
		hint.Visible = true
		if
			Vector2.new(root.Position.X - target.x, root.Position.Z - target.z).Magnitude
			<= target.reach
		then
			step += 1
			if step > #targets then
				connection:Disconnect()
				marker:Destroy()
				start:Destroy()
				player:SetAttribute("Arrival", nil)
			end
		end
	end)
end

-- Mengembalikan form dan fungsi pembuka yang mengisi nama & panggilan saat ini
local function profileForm(gui: Instance): (Frame, (string?, string?) -> ())
	local form = make("Frame", gui, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(300, 220),
		Visible = false,
		ZIndex = 4,
	})
	form:AddTag("Panel")
	make("TextLabel", form, { Text = "Nama kos lo", Size = UDim2.new(1, 0, 0, 36) }):AddTag("Title")
	local input = make("TextBox", form, {
		Position = UDim2.fromOffset(20, 40),
		Size = UDim2.new(1, -40, 0, 40),
		PlaceholderText = "3-20 huruf",
		Text = "",
		TextSize = 18,
		ClearTextOnFocus = false,
	})
	local title = "Papi"
	local choices: { [string]: TextButton } = {}
	for index, name in { "Mami", "Papi" } do
		local choice = make("TextButton", form, {
			Position = UDim2.fromOffset(20 + (index - 1) * 134, 90),
			Size = UDim2.fromOffset(126, 44),
		})
		choices[name] = choice
	end
	local function mark()
		for name, choice in choices do
			choice.Text = (if name == title then "● " else "") .. name
		end
	end
	for name, choice in choices do
		choice.Activated:Connect(function()
			title = name
			mark()
		end)
	end
	mark()
	local save = make("TextButton", form, {
		Position = UDim2.fromOffset(20, 148),
		Size = UDim2.fromOffset(126, 44),
		Text = "Simpan",
	})
	save.Activated:Connect(function()
		if HudController.invoke("SetProfile", title, input.Text) == "ok" then
			form.Visible = false
		end
	end)
	local later = make("TextButton", form, {
		Position = UDim2.fromOffset(154, 148),
		Size = UDim2.fromOffset(126, 44),
		Text = "Nanti",
	})
	later.Activated:Connect(function()
		form.Visible = false
	end)
	local function open(current: string?, currentTitle: string?)
		title = currentTitle or title
		input.Text = current or ""
		mark()
		form.Visible = true
	end
	return form, open
end

function OnboardingController.start()
	local gui = player:WaitForChild("PlayerGui"):WaitForChild("Hud")
	-- Tengah bawah: di antara joystick dan tombol lompat
	local hint = make("TextLabel", gui, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -72),
		Size = UDim2.fromOffset(420, 36),
		Visible = false,
	})
	hint:AddTag("Panel")
	local form, openForm = profileForm(gui)
	local asked = false
	local kosName, kosTitle = "", "Papi"
	-- Buku di loket: hanya pemilik kos yang bisa mengganti nama
	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		local plots = workspace:FindFirstChild("Plots")
		local own = plots and plots:FindFirstChild(player:GetAttribute("PlotId") or "")
		if prompt.Name == "GantiNama" and own and prompt:IsDescendantOf(own) then
			openForm(kosName, kosTitle)
		end
	end)

	player:GetAttributeChangedSignal("Arrival"):Connect(function()
		if player:GetAttribute("Arrival") then
			guide(hint)
		end
	end)

	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local state = remotes:WaitForChild("State") :: RemoteEvent
	state.OnClientEvent:Connect(function(data)
		if not data.district then
			return
		end
		kosName, kosTitle = data.kosName, data.title
		if data.kosName == "" and not asked then
			asked = true
			form.Visible = true
		end
		if player:GetAttribute("Arrival") then
			return -- petunjuk jalan sedang tampil
		end
		local tenants = 0
		for _, room in data.rooms do
			if room.tenant then
				tenants += 1
			end
		end
		local step = Onboarding.step(data.closes, tenants, data.totalEarned, data.rentBox)
		hint.Visible = step ~= nil
		if step then
			hint.Text = HINTS[step]
		end
	end);
	(remotes:WaitForChild("Sync") :: RemoteFunction):InvokeServer() -- urutan start() tidak dijamin
end

return OnboardingController
