--!strict
-- Mengubah data KosLayout jadi Part di workspace.Plots.

local AssetService = game:GetService("AssetService")
local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Businesses = require(ReplicatedStorage.Shared.Config.Businesses)
local Meshes = require(ReplicatedStorage.Shared.Config.Meshes)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Styles = require(ReplicatedStorage.Shared.Config.Styles)
local Tenant = require(ReplicatedStorage.Shared.Rules.Tenant)
local KosLayout = require("./KosLayout")
local KosMesh = require("./KosMesh")

local PlotBuilder = {}

-- Mesh perabot dimuat di latar; sebelum siap (atau kalau gagal) kamar tetap memakai part.
local templates: { [string]: MeshPart } = {}
local loadedCount = 0
for _, entry in Meshes.furniture :: any do
	for _, id in { entry.kanan, entry.kiri } do
		task.spawn(function()
			local ok, result = pcall(function()
				return AssetService:CreateMeshPartAsync(
					Content.fromUri(`rbxassetid://{id}`),
					{ CollisionFidelity = Enum.CollisionFidelity.Box }
				)
			end)
			if ok then
				templates[id] = result
				loadedCount += 1
			else
				warn(`Mesh {id} gagal dimuat: {result}`)
			end
		end)
	end
end

local function loaded(id: string): boolean
	return templates[id] ~= nil
end

local function finish(part: BasePart, spec: KosLayout.Part)
	part.CanCollide = spec.collide
	part.CanQuery = spec.collide
	part.CanTouch = false
	part.CastShadow = math.max(spec.size[1], spec.size[2], spec.size[3]) >= 2
	if spec.alpha then
		part.Transparency = spec.alpha
	end
	if spec.invisible then
		part.Transparency = 1
		part.CastShadow = false
	end
	for _, tag in spec.tags do
		CollectionService:AddTag(part, tag)
	end
end

local function makeMesh(spec: KosLayout.Part, origin: Vector3): MeshPart
	local part = templates[spec.mesh :: string]:Clone()
	part.Name = spec.name
	part.Anchored = true
	part.Size = Vector3.new(spec.size[1], spec.size[2], spec.size[3])
	-- Importer 3D Roblox memutar isi mesh 180 derajat; diputar balik di sini
	part.CFrame = CFrame.new(origin + Vector3.new(spec.pos[1], spec.pos[2], spec.pos[3]))
		* CFrame.Angles(0, math.pi, 0)
	part.TextureID = `rbxassetid://{Meshes.texture}`
	part.Material = Enum.Material.SmoothPlastic
	finish(part, spec)
	return part
end

local function makePart(spec: KosLayout.Part, origin: Vector3): Part
	local part = Instance.new("Part")
	part.Name = spec.name
	part.Anchored = true
	part.Size = Vector3.new(spec.size[1], spec.size[2], spec.size[3])
	part.Position = origin + Vector3.new(spec.pos[1], spec.pos[2], spec.pos[3])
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
	finish(part, spec)
	return part
end

-- Dipanggil setiap State dikirim; bangun ulang hanya kalau isi kamar berubah.
-- Penghuni hanya diterbitkan sebagai data (atribut "Penghuni"); NPC-nya digambar tiap klien.
function PlotBuilder.furnish(
	model: Model,
	rooms: { any },
	tenants: { [string]: any },
	owner: number
)
	local origin = model:GetAttribute("Origin") :: Vector3
	local signature = {}
	local residents = {}
	for _, room in rooms do
		local owned = {}
		for key, level in room.facilities do
			table.insert(owned, `{key}{level}`)
		end
		table.sort(owned)
		local tenant = room.tenantId and tenants[room.tenantId]
		local face = if tenant then Tenant.face(tenant.mood) else ""
		table.insert(signature, `{room.id}:{table.concat(owned)}:{room.tenantId or ""}{face}`)
		if tenant then
			table.insert(residents, {
				key = `{owner}/{room.tenantId}`,
				room = room.id,
				job = tenant.job,
				face = face,
				facilities = room.facilities,
			})
		end
	end
	-- Jumlah mesh ikut dihitung: kamar dibangun ulang begitu mesh selesai dimuat
	local key = `{table.concat(signature, "|")}|mesh{loadedCount}`
	if model:GetAttribute("Isi") == key then
		return
	end
	model:SetAttribute("Isi", key)
	model:SetAttribute("Penghuni", HttpService:JSONEncode(residents))

	local old = model:FindFirstChild("Isi")
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "Isi"
	for _, room in rooms do
		local parts = KosLayout.furnish(room.id, room.facilities)
		for _, spec in KosMesh(Meshes, room.id, room.facilities, parts, loaded) do
			local part: BasePart = if spec.mesh
				then makeMesh(spec, origin)
				else makePart(spec, origin)
			part.Parent = folder
		end
	end
	folder.Parent = model
end

local function sign(part: Part, text: string)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(150, 36)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 4, 0)
	gui.MaxDistance = 150
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = (Palette :: any).PanelKrem
	label.TextColor3 = (Palette :: any).Aspal
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.Text = text
	label.Parent = gui
	gui.Parent = part
end

-- Papan nama di depan plot. `bali` = edisi Bali (hadiah Paspor Dewata lengkap).
function PlotBuilder.nameboard(model: Model, name: string, bali: boolean)
	local key = `{name}|{bali}`
	local old = model:FindFirstChild("PapanNama")
	if old and old:GetAttribute("Isi") == key then
		return
	end
	if old then
		old:Destroy()
	end
	if name == "" and not bali then
		return
	end
	local board = Instance.new("Part")
	board.Name = "PapanNama"
	board.Anchored = true
	board.Size = Vector3.new(8, 3, 0.6)
	board.Position = (model:GetAttribute("Origin") :: Vector3) + Vector3.new(20, 4, 50)
	board.Color = if bali then (Palette :: any).EmasPrada else (Palette :: any).KayuJati
	board.Material = Enum.Material.Wood
	board:SetAttribute("Isi", key)
	for _, x in { -3, 3 } do
		local leg = Instance.new("Part")
		leg.Anchored = true
		leg.Size = Vector3.new(0.5, 2.2, 0.5)
		leg.Position = board.Position + Vector3.new(x, -2.5, 0)
		leg.Color = (Palette :: any).KayuJati
		leg.Material = Enum.Material.Wood
		leg.Parent = board
	end
	sign(board, if name == "" then "Kos Dewata" else name)
	board.Parent = model
end

-- Petak lahan & usaha; bangun ulang hanya kalau berubah.
function PlotBuilder.lands(model: Model, slots: number, businesses: { any }, daysPlayed: number)
	local signature = { tostring(slots) }
	for _, business in businesses do
		local ready = daysPlayed >= business.readyDay
		table.insert(signature, `{business.id}{business.level}{ready}`)
	end
	local key = table.concat(signature, "|")
	if model:GetAttribute("Usaha") == key then
		return
	end
	model:SetAttribute("Usaha", key)

	local old = model:FindFirstChild("Usaha")
	if old then
		old:Destroy()
	end
	local origin = model:GetAttribute("Origin") :: Vector3
	local folder = Instance.new("Folder")
	folder.Name = "Usaha"
	for slot = 1, slots do
		local business = businesses[slot]
		local ready = business ~= nil and daysPlayed >= business.readyDay
		local specs =
			KosLayout.land(slot, business and business.id, business and business.level, ready)
		for _, spec in specs do
			local part = makePart(spec, origin)
			if spec.name == "PapanUsaha" then
				sign(part, `{(Businesses.list :: any)[business.id].name} Lv{business.level}`)
			end
			part.Parent = folder
		end
	end
	folder.Parent = model
end

-- Bangun (ulang) isi plot kalau jumlah lantai berubah.
function PlotBuilder.setFloors(model: Model, floors: number)
	if model:GetAttribute("Floors") == floors then
		return
	end
	local origin = model:GetAttribute("Origin") :: Vector3
	model:ClearAllChildren()
	model:SetAttribute("Isi", nil)
	model:SetAttribute("Usaha", nil)
	model:SetAttribute("Floors", floors)
	local roof = Instance.new("Model")
	roof.Name = "Atap"
	roof.Parent = model
	CollectionService:AddTag(roof, "Roof")

	local style = (Styles :: any)[model:GetAttribute("District") or ""]
	for _, spec in KosLayout.build(floors, style and style.flatRoof) do
		local part = makePart(spec, origin)
		local skin = style and style[spec.name]
		if skin then
			part.Color = (Palette :: any)[skin[1]]
			part.Material = (Enum.Material :: any)[skin[2]]
		end
		if spec.invisible then
			part.Transparency = 1
			part.CanTouch = false
			part.CastShadow = false
			part.CanQuery = spec.name == "RoomHitbox"
		end
		if spec.roomId then
			part:SetAttribute("RoomId", spec.roomId)
		end
		-- Interior tertutup atap: tanpa lampu kamar jadi gelap
		if spec.name == "LampuPlafon" then
			local light = Instance.new("PointLight")
			light.Range = 18
			light.Brightness = 0.7
			light.Shadows = false
			light.Parent = part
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
end

function PlotBuilder.build(plotId: string, district: string, origin: Vector3, floors: number): Model
	local model = Instance.new("Model")
	model.Name = plotId
	model:SetAttribute("Origin", origin)
	model:SetAttribute("District", district)
	PlotBuilder.setFloors(model, floors)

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
