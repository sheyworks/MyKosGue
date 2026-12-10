--!strict
-- Mengubah data KosLayout jadi Part di workspace.Plots.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Businesses = require(ReplicatedStorage.Shared.Config.Businesses)
local Palette = require(ReplicatedStorage.Shared.Palette)
local Styles = require(ReplicatedStorage.Shared.Config.Styles)
local Tenant = require(ReplicatedStorage.Shared.Rules.Tenant)
local KosLayout = require("./KosLayout")

local PlotBuilder = {}

local function makePart(spec: KosLayout.Part, origin: Vector3): Part
	local part = Instance.new("Part")
	part.Name = spec.name
	part.Anchored = true
	part.Size = Vector3.new(spec.size[1], spec.size[2], spec.size[3])
	part.Position = origin + Vector3.new(spec.pos[1], spec.pos[2], spec.pos[3])
	part.Color = (Palette :: any)[spec.color]
	part.Material = (Enum.Material :: any)[spec.material]
	part.CanCollide = spec.collide
	for _, tag in spec.tags do
		CollectionService:AddTag(part, tag)
	end
	return part
end

local function bubble(head: Part, face: string)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(30, 30)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 2, 0)
	gui.MaxDistance = 60
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextScaled = true
	label.Text = face
	label.Parent = gui
	gui.Parent = head
end

-- Dipanggil setiap State dikirim; bangun ulang hanya kalau isi kamar berubah.
function PlotBuilder.furnish(model: Model, rooms: { any }, tenants: { [string]: any })
	local origin = model:GetAttribute("Origin") :: Vector3
	local signature = {}
	for _, room in rooms do
		local owned = {}
		for key, level in room.facilities do
			table.insert(owned, `{key}{level}`)
		end
		table.sort(owned)
		local tenant = room.tenantId and tenants[room.tenantId]
		local face = if tenant then Tenant.face(tenant.mood) else ""
		table.insert(signature, `{room.id}:{table.concat(owned)}:{room.tenantId or ""}{face}`)
	end
	local key = table.concat(signature, "|")
	if model:GetAttribute("Isi") == key then
		return
	end
	model:SetAttribute("Isi", key)

	local old = model:FindFirstChild("Isi")
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "Isi"
	for _, room in rooms do
		for _, spec in KosLayout.furnish(room.id, room.facilities, room.tenantId ~= nil) do
			local part = makePart(spec, origin)
			if spec.name == "KepalaPenghuni" then
				part.Shape = Enum.PartType.Ball
				bubble(part, Tenant.face(tenants[room.tenantId].mood))
			end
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
	board.Position = (model:GetAttribute("Origin") :: Vector3) + Vector3.new(16, 4, 50)
	board.Color = if bali then (Palette :: any).EmasPrada else (Palette :: any).KayuJati
	board.Material = Enum.Material.Wood
	board:SetAttribute("Isi", key)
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

	for _, spec in KosLayout.build(floors) do
		local part = makePart(spec, origin)
		local style = (Styles :: any)[model:GetAttribute("District") or ""]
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
