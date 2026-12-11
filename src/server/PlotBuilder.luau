--!strict
-- Mengubah data KosLayout jadi Part di workspace.Plots.

local AssetService = game:GetService("AssetService")
local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Businesses = require(ReplicatedStorage.Shared.Config.Businesses)
local Meshes = require(ReplicatedStorage.Shared.Config.Meshes)
local Economy = require(ReplicatedStorage.Shared.Config.Economy)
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
	elseif spec.shape == "Oval" then
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = part
	end
	if spec.rot then
		local rot = spec.rot
		part.CFrame = CFrame.new(part.Position)
			* CFrame.fromOrientation(math.rad(rot[1]), math.rad(rot[2]), math.rad(rot[3]))
			* part.CFrame.Rotation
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

local function sign(part: Part, text: string, distance: number?)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(150, 36)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 4, 0)
	gui.MaxDistance = distance or 150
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

-- Nama kos di atas jendela loket. `bali` = edisi Bali (hadiah Paspor Dewata lengkap).
function PlotBuilder.nameboard(model: Model, name: string, bali: boolean)
	local board = model:FindFirstChild("PapanLoket")
	if not board or not board:IsA("BasePart") then
		return
	end
	local key = `{name}|{bali}`
	if board:GetAttribute("Isi") == key then
		return
	end
	board:SetAttribute("Isi", key)
	board.Color = if bali then (Palette :: any).EmasPrada else (Palette :: any).KayuJati

	local old = board:FindFirstChildOfClass("SurfaceGui")
	if old then
		old:Destroy()
	end
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back -- sisi +Z, menghadap gerbang
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(0.94, 0.9)
	label.Position = UDim2.fromScale(0.03, 0.05)
	label.BackgroundTransparency = 1
	label.TextColor3 = if bali then (Palette :: any).Aspal else (Palette :: any).PanelKrem
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.Text = if name == "" then "Kos Dewata" else name
	label.Parent = gui
	gui.Parent = board
end

local function addPrompt(
	part: BasePart,
	name: string,
	action: string,
	object: string,
	distance: number
): ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = name
	prompt.ActionText = action
	prompt.ObjectText = object
	prompt.MaxActivationDistance = distance
	prompt.RequiresLineOfSight = false
	prompt.Parent = part
	return prompt
end

-- Enam petak selalu kelihatan: usaha, petak milik sendiri, atau tanah dijual.
-- shortcut: petak dibeli berurutan, ganti kalau pemain harus bisa memilih petaknya.
function PlotBuilder.lands(
	model: Model,
	slots: number,
	businesses: { any },
	daysPlayed: number,
	price: string,
	unlock: number?
)
	local signature = { tostring(slots), price, tostring(unlock) }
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
	local seed = KosLayout.seed(model.Name)
	for slot = 1, Economy.businessSlots do
		local owned = slot <= slots
		local business = businesses[slot]
		local ready = business ~= nil and daysPlayed >= business.readyDay
		local specs = if owned
			then KosLayout.land(
				slot,
				business and business.id,
				business and business.level,
				ready,
				seed
			)
			else KosLayout.vacant(slot, seed)
		for _, spec in specs do
			local part = makePart(spec, origin)
			if spec.name == "PapanUsaha" then
				sign(part, `{(Businesses.list :: any)[business.id].name} Lv{business.level}`)
			elseif spec.name == "Petak" and owned and not business then
				sign(part, "Petak lo — kosong", 45)
				addPrompt(part, "BangunUsaha", "Bangun Usaha", "Petak Kosong", 14)
			elseif spec.name == "PapanDijual" then
				local isNext = slot == slots + 1
				sign(
					part,
					if not isNext
						then "TANAH KOSONG"
						elseif unlock then `DIJUAL {price} (Lv{unlock})`
						else `DIJUAL {price}`,
					if isNext then 150 else 30
				)
				if isNext then
					local buy = addPrompt(part, "BeliPetak", "Beli Tanah", price, 12)
					buy.HoldDuration = 1 -- tahan sebentar supaya tidak kebeli tak sengaja
				end
			end
			part.Parent = folder
		end
	end
	folder.Parent = model
end

-- Motor terparkir muncul selama Parkiran disewa
function PlotBuilder.parking(model: Model, owned: boolean)
	local folder = model:FindFirstChild("Parkiran")
	if (folder ~= nil) == owned then
		return
	end
	if folder then
		folder:Destroy()
		return
	end
	local origin = model:GetAttribute("Origin") :: Vector3
	local lot = Instance.new("Folder")
	lot.Name = "Parkiran"
	for _, spec in KosLayout.parking() do
		makePart(spec, origin).Parent = lot
	end
	lot.Parent = model
end

-- Pintu kamar: siapa saja boleh buka-tutup, supaya tidak ada yang terkunci di dalam.
-- shortcut: langsung berganti posisi tanpa ayunan; keadaan pintu tidak disimpan.
local function addDoor(model: Model, roomId: string, closed: BasePart)
	local leaves: { [string]: { BasePart } } = { open = {}, closed = { closed } }
	for _, part in model:GetChildren() do
		if not part:IsA("BasePart") then
			continue
		end
		-- Pasangan daun terbuka dikenali dari sisi lorong dan jaraknya ke ambang
		local near = math.abs(part.Position.Y - closed.Position.Y) < 2
			and math.abs(part.Position.Z - closed.Position.Z) < 3
			and math.sign(part.Position.X - model:GetAttribute("Origin").X)
				== math.sign(closed.Position.X - model:GetAttribute("Origin").X)
		if near and (part.Name == "PintuKamar" or part.Name == "Gagang") then
			table.insert(leaves.open, part)
		elseif near and part.Name == "GagangTertutup" then
			table.insert(leaves.closed, part)
		end
	end
	for _, part in leaves.closed do
		CollectionService:AddTag(part, "PintuTertutup")
	end

	local prompt = addPrompt(closed, "Pintu", "Tutup Pintu", `Kamar {roomId}`, 6) -- jarak pendek: pintu seberang tidak ikut ditawarkan
	prompt.Triggered:Connect(function(player)
		local character = player.Character
		if not character or (character:GetPivot().Position - closed.Position).Magnitude > 12 then
			return
		end
		local shut = closed:GetAttribute("Tertutup") ~= true
		closed:SetAttribute("Tertutup", shut)
		prompt.ActionText = if shut then "Buka Pintu" else "Tutup Pintu"
		for _, part in leaves.open do
			part.Transparency = if shut then 1 else 0
		end
		for _, part in leaves.closed do
			part.Transparency = if shut then 0 else 1
		end
		closed.CanCollide = shut
	end)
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
	local doors: { [string]: BasePart } = {}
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
			addPrompt(part, "AmbilSewa", "Ambil Sewa", "Kotak Sewa", 8)
		elseif spec.name == "BukuNama" then
			-- Tombol berbeda supaya tidak berebut dengan "Ambil Sewa" di sebelahnya
			local prompt = addPrompt(part, "GantiNama", "Ganti Nama", "Buku Kos", 8)
			prompt.KeyboardKeyCode = Enum.KeyCode.R
			prompt.GamepadKeyCode = Enum.KeyCode.ButtonY
		elseif spec.name == "KacaLampu" then
			local light = Instance.new("PointLight")
			light.Range = 12
			light.Brightness = 0.6
			light.Shadows = false
			light.Parent = part
		end
		if spec.name == "PintuTertutup" then
			doors[spec.roomId :: string] = part
		end
		part.Parent = if table.find(spec.tags, "Roof") then roof else model
	end
	for roomId, closed in doors do
		addDoor(model, roomId, closed)
	end
	local neighbours = Instance.new("Folder")
	neighbours.Name = "Tetangga"
	for _, spec in KosLayout.houses(KosLayout.seed(model.Name)) do
		makePart(spec, origin).Parent = neighbours
	end
	neighbours.Parent = model
end

function PlotBuilder.build(plotId: string, district: string, origin: Vector3, floors: number): Model
	local model = Instance.new("Model")
	model.Name = plotId
	model:SetAttribute("Origin", origin)
	model:SetAttribute("Center", origin + Vector3.new(0, 0, KosLayout.shiftZ))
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
