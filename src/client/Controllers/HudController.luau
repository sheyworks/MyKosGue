--!strict
-- UI dasar: status, pilih kawasan, panel Buku Kos, dan laporan tutup buku.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared") :: any
local Districts = require(Shared.Config.Districts) :: any
local Economy = require(Shared.Config.Economy) :: any
local Facilities = require(Shared.Config.Facilities) :: any
local Formulas = require(Shared.Formulas) :: any
local Build = require(Shared.Rules.Build) :: any
local Level = require(Shared.Rules.Level) :: any
local Landmarks = require(Shared.Config.Landmarks) :: any
local Tenants = require(Shared.Config.Tenants) :: any
local Palette = require(Shared.Palette) :: any

local Sections = require(script.Parent.Parent.UI.Sections) :: any

local player = Players.LocalPlayer
local money = Formulas.formatRupiah

local MESSAGES: { [string]: string } = {
	far = "Dekati kos lo dulu",
	budget = "Budget calon tidak cukup",
	money = "Uang tidak cukup",
	level = "Level belum cukup",
	max = "Sudah level maksimum",
	occupied = "Kamar sudah terisi",
	wait = "Tunggu besok",
	paid = "Hutang lunas!",
	refused = "Belum mau bayar",
	full = "Kawasan ini penuh",
	limited = "Pelan-pelan",
	road = "Panggil skuter di jalan",
	nyepi = "Nyepi: skuter istirahat dulu",
	sacred = "Area pura: jalan kaki ya",
	stop = "Dekati halte dulu",
	liked = "Sudah kasih like hari ini",
	name = "Nama harus 3-20 huruf",
	cooldown = "Tunggu semenit sebelum ganti nama lagi",
	filter = "Nama belum bisa dicek, coba lagi",
	locked = "Bisa diusir kalau sudah lebih dari 2 kali nunggak",
	owned = "Sudah aktif",
	active = "Pinjaman itu masih berjalan",
	land = "Beli lahan dulu",
	building = "Masih dibangun",
	limit = "Belum ada plafon, tunggu tutup buku pertama",
}

local TABS = { "Kamar", "Gedung", "Usaha", "Keuangan", "Paspor" }
local tab = "Kamar"

local gui: ScreenGui
local status: TextLabel
local toast: TextLabel
local panel: Frame
local list: ScrollingFrame
local picker: Frame
local report: Frame
local reportText: TextLabel
local eventCard: Frame
local shownEvent: string? = nil

local remotes: Instance
local focus: (roomId: string?) -> ()
local draw: (state: any) -> ()

local lastState: any = nil
local focused: string? = nil -- kamar yang sedang dipilih di Mode Denah

local function make(
	className: string,
	parent: Instance,
	props: { [string]: any }?,
	tag: string?
): any
	local instance = Instance.new(className) :: any
	for key, value in props or {} do
		instance[key] = value
	end
	if tag then
		CollectionService:AddTag(instance, tag)
	end
	instance.Parent = parent
	return instance
end

local function buildStyles(target: ScreenGui)
	local sheet = make("StyleSheet", ReplicatedStorage, { Name = "HudStyle" })
	local function rule(selector: string, props: { [string]: any })
		local styleRule = make("StyleRule", sheet, { Selector = selector })
		styleRule:SetProperties(props)
	end
	rule("TextLabel", {
		Font = Enum.Font.BuilderSans,
		TextSize = 18,
		TextColor3 = Palette.Aspal,
		BackgroundTransparency = 1,
		TextWrapped = true,
	})
	rule("TextButton", {
		Font = Enum.Font.BuilderSansBold,
		TextSize = 17,
		TextColor3 = Palette.PutihKapur,
		BackgroundColor3 = Palette.OranyeSenja,
		BorderSizePixel = 0,
		TextWrapped = true,
	})
	rule("TextButton::UICorner", { CornerRadius = UDim.new(0, 10) })
	rule(".Panel", { BackgroundColor3 = Palette.PanelKrem, BackgroundTransparency = 0 })
	rule(".Panel::UICorner", { CornerRadius = UDim.new(0, 16) })
	rule(
		".Panel::UIStroke",
		{ Color = Palette.EmasPrada, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }
	)
	rule(".Title", { Font = Enum.Font.FredokaOne, TextSize = 22 })
	rule("ScrollingFrame", { BackgroundTransparency = 1, BorderSizePixel = 0 })
	make("StyleLink", target, { StyleSheet = sheet })
end

local function say(text: string)
	toast.Text = text
	toast.Visible = true
	task.delay(2.5, function()
		if toast.Text == text then
			toast.Visible = false
		end
	end)
end

local function invoke(name: string, ...: any): string
	local remote = remotes:WaitForChild(name) :: RemoteFunction
	local result = remote:InvokeServer(...)
	if MESSAGES[result] then
		say(MESSAGES[result])
	end
	return result
end

local function button(parent: Instance, text: string, width: number, onClick: () -> ()): TextButton
	local created = make("TextButton", parent, { Text = text, Size = UDim2.fromOffset(width, 44) })
	created.Activated:Connect(onClick)
	return created
end

local function label(parent: Instance, text: string, order: number, tag: string?): TextLabel
	return make("TextLabel", parent, {
		Text = text,
		LayoutOrder = order,
		Size = UDim2.new(1, -8, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, tag)
end

local function row(parent: Instance, order: number): Frame
	local frame = make("Frame", parent, {
		LayoutOrder = order,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -8, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
	})
	make("UIListLayout", frame, {
		FillDirection = Enum.FillDirection.Horizontal,
		Wraps = true,
		Padding = UDim.new(0, 6),
	})
	return frame
end

local HOLIDAYS = {
	nyepi = "Hari Nyepi: kota hening",
	pengerupukan = "Malam pengerupukan",
	galungan = "Galungan & Kuningan",
}

local function season(): string
	local holiday = ReplicatedStorage:GetAttribute("Holiday")
	if holiday then
		return HOLIDAYS[holiday]
	elseif ReplicatedStorage:GetAttribute("Tourist") then
		return if ReplicatedStorage:GetAttribute("Rainy")
			then "Hujan & ramai turis"
			else "Musim turis"
	end
	return if ReplicatedStorage:GetAttribute("Rainy") then "Musim hujan" else "Kemarau"
end

function draw(state: any) -- dideklarasikan di atas
	status.Text = `{money(state.cash)}  •  Lv{state.level} ({state.xp}/{state.xpToNext} XP)  •  Reputasi {state.reputation}`
		.. `\nTanggal {ReplicatedStorage:GetAttribute("Day")}/{ReplicatedStorage:GetAttribute(
			"Month"
		)}`
		.. `  •  Tutup buku {state.daysUntilClose} hari  •  Kotak sewa {money(state.rentBox)}`
		.. `\n{season()}`
	picker.Visible = player:GetAttribute("PlotId") == nil

	for _, child in list:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	local order = 0
	local function nextOrder(): number
		order += 1
		return order
	end

	if not focused then
		local tabs = row(list, nextOrder())
		for _, name in TABS do
			button(tabs, (if name == tab then "● " else "") .. name, 100, function()
				tab = name
				draw(lastState)
			end)
		end
		local kit = {
			list = list,
			next = nextOrder,
			label = label,
			row = row,
			button = button,
			invoke = invoke,
		}
		if tab == "Gedung" then
			Sections.building(kit, state)
			return
		elseif tab == "Usaha" then
			Sections.business(kit, state)
			return
		elseif tab == "Keuangan" then
			Sections.finance(kit, state)
			return
		elseif tab == "Paspor" then
			Sections.passport(kit, state)
			return
		end
	end

	-- Kartu kamar: hanya kamar itu; calon ditampilkan kalau kamarnya kosong
	local rooms, candidates = state.rooms, state.candidates
	if focused then
		rooms = {}
		for _, room in state.rooms do
			if room.id == focused then
				table.insert(rooms, room)
			end
		end
		if rooms[1] and rooms[1].tenant then
			candidates = {}
		end
	end

	local showCandidates = not focused or (rooms[1] ~= nil and not rooms[1].tenant)
	if showCandidates then
		label(list, "Calon Penghuni", nextOrder(), "Title")
		if not focused then
			Sections.tenantTools({
				list = list,
				next = nextOrder,
				row = row,
				button = button,
				invoke = invoke,
			}, state)
		end
		if #candidates == 0 then
			label(list, "Belum ada calon. Tunggu beberapa hari.", nextOrder())
		end
	end
	for _, candidate in candidates do
		label(
			list,
			`{candidate.job} • {candidate.trait} • budget {money(candidate.budget)}`,
			nextOrder()
		)
		local actions = row(list, nextOrder())
		for _, room in rooms do
			if not room.tenant and room.price <= candidate.budget then
				button(actions, `Terima di {room.id}`, 130, function()
					invoke("AcceptTenant", candidate.id, room.id)
				end)
			end
		end
		button(actions, `Tukar ({Tenants.swapReputation} rep)`, 120, function()
			invoke("SwapTenant", candidate.id)
		end)
		button(actions, "Tolak", 80, function()
			invoke("RejectTenant", candidate.id)
		end)
	end

	label(list, "Kamar", nextOrder(), "Title")
	for _, room in rooms do
		local tenant = room.tenant
		local info = "○ Kosong"
		if tenant and tenant.debt > 0 then
			info = `⚠ {tenant.job} nunggak {money(tenant.debt)} • mood {tenant.mood}`
		elseif tenant then
			info = `✔ {tenant.job} • mood {tenant.mood}`
		end
		label(list, `Kamar {room.id} • sewa {money(room.price)}\n{info}`, nextOrder())

		local actions = row(list, nextOrder())
		if tenant then
			button(actions, `Ngobrol (akrab {tenant.closeness})`, 150, function()
				invoke("ChatTenant", room.id)
			end)
		end
		if tenant then
			local missed = tenant.missed or 0
			local unlocked = missed >= Tenants.evictAfterMissed
			local evict: TextButton
			evict = button(
				actions,
				if unlocked then "Usir" else `🔒 Usir ({missed}/{Tenants.evictAfterMissed})`,
				130,
				function()
					-- Tekan dua kali supaya tidak kepencet
					if unlocked and evict.Text == "Usir" then
						evict.Text = `Yakin? Reputasi {Tenants.evictReputation}`
						return
					end
					invoke("EvictTenant", room.id)
				end
			)
		end
		if tenant and tenant.debt > 0 then
			for _, method in { "halus", "tegas", "keras" } do
				button(actions, `Tagih {method}`, 110, function()
					invoke("CollectDebt", room.id, method)
				end)
			end
		end
		local data = { level = state.level, buildings = { { rooms = state.rooms } } }
		local everything = Build.maxCost(data, room.id)
		if everything > 0 then
			Sections.confirm(
				{ button = button },
				actions,
				"Maksimalkan kamar",
				everything,
				function()
					invoke("MaximizeRoom", room.id)
				end
			)
		end
		for _, key in { "kasur", "lemari", "meja", "ac", "kamarMandi" } do
			local facility = Facilities[key]
			local level = room.facilities[key] or 0
			if state.level < facility.unlock then
				label(actions, `🔒 {facility.name} Lv{facility.unlock}`, 0).Size =
					UDim2.fromOffset(150, 44)
			elseif level < Economy.maxFacilityLevel then
				local cost = money(Formulas.facilityCost(key, level + 1))
				button(actions, `{facility.name} {level + 1} • {cost}`, 150, function()
					invoke("UpgradeRoom", room.id, key)
				end)
			end
		end
	end
end

-- Kartu event di bawah layar; dibangun ulang hanya kalau kartunya berganti.
local function showEvent(event: any)
	local id = event and event.id
	if id == shownEvent then
		return
	end
	shownEvent = id
	eventCard.Visible = event ~= nil and not panel.Visible
	for _, child in eventCard:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	if not event then
		return
	end
	label(eventCard, event.title, 1, "Title")
	label(eventCard, event.text, 2)
	local actions = row(eventCard, 3)
	for index, choice in event.choices do
		local cost = if choice.cash
			then ` ({if choice.cash > 0 then "+" else ""}{money(choice.cash)})`
			else ""
		button(actions, choice.label .. cost, 190, function()
			invoke("ChooseEvent", event.id, index)
		end)
	end
end

local lastLevel: number? = nil
local book: TextButton

local function render(state: any)
	lastState = state
	draw(state)
	showEvent(state.event)
	if state.stamps then
		local names = {}
		for _, id in state.stamps do
			local landmark = Landmarks.list[id]
			table.insert(names, if landmark then landmark.name else "Panen sawah")
		end
		say(`Stempel baru: {table.concat(names, ", ")}`)
	end
	if lastLevel and state.level > lastLevel then
		say(`Naik ke Lv{state.level}! Gelar: {Level.title(state.level)}`)
	end
	lastLevel = state.level
	local waiting = #state.candidates
	for _, room in state.rooms do
		if room.tenant and room.tenant.debt > 0 then
			waiting += 1
		end
	end
	book.Text = if waiting > 0 then `📖 Buku Kos ({waiting})` else "📖 Buku Kos"
	if state.report then
		local r = state.report
		reportText.Text = `Pemasukan {money(r.income)}\nListrik & air {money(r.utility)}`
			.. `\nPerawatan {money(r.maintenance)}\nGaji {money(r.salaries)}\nCicilan {money(
				r.installments
			)}`
			.. `\nLaba {money(r.profit)}\nKas {money(r.cash)}`
			.. (if r.seized then `\n⚠ Disita bank: {r.seized}` else "")
		report.Visible = true
		if r.terror then
			say("Diteror penagih pinjol! Reputasi turun")
		elseif r.cash < 0 then
			say("Awas, kas minus!")
		end
	end
end

local function chooseDistrict(district: string, acceptFallback: boolean)
	local result = invoke("RequestPlot", district, acceptFallback)
	if result == "ok" then
		picker.Visible = false
		invoke("Sync")
	elseif result == "full" and not acceptFallback then
		local confirm = make("TextButton", picker, {
			Text = "Penuh. Pakai plot cadangan di kawasan lain?",
			Size = UDim2.new(1, -16, 0, 44),
		})
		confirm.Activated:Connect(function()
			confirm:Destroy()
			chooseDistrict(district, true)
		end)
	end
end

local function window(size: UDim2): Frame
	local frame = make("Frame", gui, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = size,
		Visible = false,
	}, "Panel")
	make("UISizeConstraint", frame, { MaxSize = Vector2.new(560, 520) })
	return frame
end

-- roomId = kartu kamar di sisi kiri; nil = kembali ke panel penuh (tertutup)
function focus(roomId: string?) -- dideklarasikan di atas
	focused = roomId
	panel.AnchorPoint = Vector2.new(if roomId then 0 else 0.5, 0.5)
	panel.Position = if roomId then UDim2.new(0, 8, 0.55, 0) else UDim2.fromScale(0.5, 0.5)
	panel.Size = if roomId then UDim2.fromScale(0.38, 0.7) else UDim2.fromScale(0.9, 0.7)
	panel.Visible = roomId ~= nil
	if lastState then
		draw(lastState)
	end
end

local function buildUi()
	gui = make("ScreenGui", player:WaitForChild("PlayerGui"), {
		Name = "Hud",
		ResetOnSpawn = false,
		-- Instance.new default-nya Global: isi panel ber-ZIndex tinggi tertutup latarnya sendiri
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	})
	buildStyles(gui)

	status = make("TextLabel", gui, {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -8, 0, 8),
		Size = UDim2.new(0.5, 0, 0, 78),
		Text = "Memuat data...",
	}, "Panel")

	toast = make("TextLabel", gui, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 80),
		Size = UDim2.fromOffset(300, 44),
		Visible = false,
		ZIndex = 5,
	}, "Panel")

	panel = window(UDim2.fromScale(0.9, 0.7))
	list = make("ScrollingFrame", panel, {
		Position = UDim2.fromOffset(12, 12),
		Size = UDim2.new(1, -24, 1, -24),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 8,
	})
	make("UIListLayout", list, { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8) })

	book = button(gui, "📖 Buku Kos", 140, function()
		local show = not panel.Visible or focused ~= nil
		focus(nil)
		panel.Visible = show
	end)
	book.AnchorPoint = Vector2.new(1, 1)
	book.Position = UDim2.new(1, -16, 1, -110)

	picker = window(UDim2.fromScale(0.9, 0.8))
	make("UIListLayout", picker, {
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Padding = UDim.new(0, 6),
	})
	make(
		"TextLabel",
		picker,
		{ Text = "Pilih kawasan (sekali saja)", Size = UDim2.new(1, 0, 0, 36) },
		"Title"
	)
	for _, id in { "denpasar", "kuta", "canggu", "ubud", "jimbaran" } do
		local district = Districts[id]
		local choice = make("TextButton", picker, {
			Text = `{district.name} • sewa ×{district.rent} • lahan ×{district.land}\n{district.tenants}`,
			Size = UDim2.new(1, -16, 0, 56),
		})
		choice.Activated:Connect(function()
			chooseDistrict(id, false)
		end)
	end

	eventCard = make("Frame", gui, {
		-- Kiri atas: bawah kiri dipakai joystick HP
		Position = UDim2.fromOffset(8, 72),
		Size = UDim2.fromOffset(410, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Visible = false,
		ZIndex = 2,
	}, "Panel")
	make(
		"UIListLayout",
		eventCard,
		{ SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 6) }
	)
	make("UIPadding", eventCard, {
		PaddingTop = UDim.new(0, 10),
		PaddingBottom = UDim.new(0, 10),
		PaddingLeft = UDim.new(0, 12),
	})

	-- Sembunyikan kartu selama Buku Kos / kartu kamar terbuka
	panel:GetPropertyChangedSignal("Visible"):Connect(function()
		eventCard.Visible = shownEvent ~= nil and not panel.Visible
	end)

	report = window(UDim2.fromOffset(320, 350))
	report.ZIndex = 3
	make("TextLabel", report, { Text = "Tutup Buku", Size = UDim2.new(1, 0, 0, 40) }, "Title")
	reportText = make("TextLabel", report, {
		Position = UDim2.fromOffset(0, 44),
		Size = UDim2.new(1, 0, 1, -104),
	})
	local closeButton = button(report, "Oke", 120, function()
		report.Visible = false
	end)
	closeButton.AnchorPoint = Vector2.new(0.5, 1)
	closeButton.Position = UDim2.new(0.5, 0, 1, -8)
end

local HudController = {}

function HudController.init()
	buildUi()
end

function HudController.focus(roomId: string?)
	focus(roomId)
end

function HudController.invoke(name: string, ...: any): string
	return invoke(name, ...)
end

function HudController.addButton(text: string, width: number, onClick: () -> ()): TextButton
	return button(gui, text, width, onClick)
end

function HudController.start()
	remotes = ReplicatedStorage:WaitForChild("Remotes")
	local state = remotes:WaitForChild("State") :: RemoteEvent
	state.OnClientEvent:Connect(render)
	while invoke("Sync") == "loading" do
		task.wait(0.5)
	end
end

return HudController
