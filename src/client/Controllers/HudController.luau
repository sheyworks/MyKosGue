--!strict
-- UI dasar: status, pilih kawasan, panel Buku Kos, dan laporan tutup buku.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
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
local AudioController = require(script.Parent.AudioController) :: any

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
local music: TextButton

local gui: ScreenGui
local chips: { [string]: TextLabel } = {}
local dock: Frame
local statusBar: Frame
local header: TextLabel
local tabBar: Frame
local tabButtons: { [string]: TextButton } = {}
local toast: TextLabel
local panel: Frame
local list: ScrollingFrame
local picker: Frame
local report: Frame
local reportText: TextLabel
local reportTitle: TextLabel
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
	-- Tombol sekunder: garis kayu jati di atas krem (GDD Visual)
	rule("TextButton.Secondary", {
		BackgroundColor3 = Palette.PanelKrem,
		TextColor3 = Palette.KayuJati,
	})
	rule("TextButton.Secondary::UIStroke", {
		Color = Palette.KayuJati,
		Thickness = 2,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
	-- Menimpa latar tembus pandang bawaan TextLabel (properti bernilai default tidak dianggap override)
	rule("TextLabel.Solid", { BackgroundTransparency = 0 })
	rule(".Card", { BackgroundColor3 = Palette.PutihKapur, BackgroundTransparency = 0 })
	rule(".Card::UICorner", { CornerRadius = UDim.new(0, 12) })
	rule(".Card::UIStroke", {
		Color = Palette.BatuParas,
		Thickness = 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
	rule(".Chip", {
		BackgroundColor3 = Palette.PanelKrem,
		BackgroundTransparency = 0,
		TextSize = 15,
		TextWrapped = false,
	})
	rule(".Chip::UICorner", { CornerRadius = UDim.new(0, 10) })
	rule(".Chip::UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) })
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
	if name == "CollectDebt" or name == "CollectAll" then
		AudioController.play("knock")
	end
	local result = remote:InvokeServer(...)
	if MESSAGES[result] then
		say(MESSAGES[result])
		AudioController.play("error")
	end
	return result
end

local function button(
	parent: Instance,
	text: string,
	width: number,
	onClick: () -> (),
	tag: string?
): TextButton
	local created =
		make("TextButton", parent, { Text = text, Size = UDim2.fromOffset(width, 44) }, tag)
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

local function card(parent: Instance, order: number): Frame
	local frame = make("Frame", parent, {
		LayoutOrder = order,
		Size = UDim2.new(1, -8, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
	}, "Card")
	make(
		"UIListLayout",
		frame,
		{ SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 6) }
	)
	make("UIPadding", frame, {
		PaddingTop = UDim.new(0, 8),
		PaddingBottom = UDim.new(0, 8),
		PaddingLeft = UDim.new(0, 10),
		PaddingRight = UDim.new(0, 2),
	})
	return frame
end

-- Status selalu warna + ikon + teks (ramah buta warna)
local STATUS_ICON: { [string]: string } =
	{ Kosong = "○", Lancar = "✔", Telat = "⏰", Nunggak = "⚠" }

local function badge(parent: Instance, order: number, kind: string, text: string)
	make("TextLabel", parent, {
		LayoutOrder = order,
		Size = UDim2.fromOffset(0, 28),
		AutomaticSize = Enum.AutomaticSize.X,
		Text = `{STATUS_ICON[kind]} {text}`,
		BackgroundColor3 = Palette.Status[kind],
		TextColor3 = if kind == "Telat" or kind == "Kosong"
			then Palette.Aspal
			else Palette.PutihKapur,
		Font = Enum.Font.BuilderSansBold,
		TextSize = 15,
	}, "Chip")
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
	chips.cash.Text = `💰 {money(state.cash)}`
	chips.level.Text = `⭐ Lv{state.level}  {state.xp}/{state.xpToNext} XP`
	chips.reputation.Text = `❤ {state.reputation}`
	chips.date.Text =
		`📅 {ReplicatedStorage:GetAttribute("Day")}/{ReplicatedStorage:GetAttribute("Month")}`
	chips.close.Text = `📒 Tutup buku {state.daysUntilClose} hari`
	chips.rent.Text = `📦 Kotak sewa {money(state.rentBox)}`
	chips.season.Text = season()
	header.Text = if focused then `Kamar {focused}` else `Buku Kos  •  {money(state.cash)}`
	tabBar.Visible = focused == nil
	list.Position = UDim2.fromOffset(12, if focused then 60 else 112)
	list.Size = UDim2.new(1, -24, 1, if focused then -70 else -122)
	for name, item in tabButtons do
		if name == tab then
			CollectionService:RemoveTag(item, "Secondary")
		else
			CollectionService:AddTag(item, "Secondary")
		end
	end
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
		local kit = {
			list = list,
			next = nextOrder,
			label = label,
			row = row,
			card = card,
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
		local box = card(list, nextOrder())
		label(
			box,
			`<b>{candidate.job}</b>  •  {candidate.trait}  •  budget {money(candidate.budget)}`,
			1
		).RichText =
			true
		local actions = row(box, 2)
		for _, room in rooms do
			if not room.tenant and room.price <= candidate.budget then
				button(actions, `Terima di {room.id}`, 130, function()
					invoke("AcceptTenant", candidate.id, room.id)
				end)
			end
		end
		button(actions, `Tukar ({Tenants.swapReputation} rep)`, 130, function()
			invoke("SwapTenant", candidate.id)
		end, "Secondary")
		button(actions, "Tolak", 80, function()
			invoke("RejectTenant", candidate.id)
		end, "Secondary")
	end

	if not focused then
		label(list, "Kamar", nextOrder(), "Title")
	end
	for _, room in rooms do
		local tenant = room.tenant
		local box = card(list, nextOrder())
		label(box, `<b>Kamar {room.id}</b>  •  sewa {money(room.price)}`, 1).RichText = true
		local kind = Formulas.roomStatus(tenant)
		badge(
			box,
			2,
			kind,
			if not tenant
				then "Kosong"
				elseif tenant.debt > 0 then `{tenant.job} nunggak {money(tenant.debt)}`
				else `{tenant.job}  •  mood {tenant.mood}`
		)

		local actions = row(box, 3)
		if tenant and tenant.debt > 0 then
			for _, method in { "halus", "tegas", "keras" } do
				button(actions, `Tagih {method}`, 110, function()
					invoke("CollectDebt", room.id, method)
				end)
			end
		end
		if tenant then
			button(actions, `Ngobrol (akrab {tenant.closeness})`, 150, function()
				invoke("ChatTenant", room.id)
			end, "Secondary")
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
				end,
				"Secondary"
			)
		end

		local upgrades = row(box, 4)
		local data = { level = state.level, buildings = { { rooms = state.rooms } } }
		local everything = Build.maxCost(data, room.id)
		if everything > 0 then
			Sections.confirm(
				{ button = button },
				upgrades,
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
				label(upgrades, `🔒 {facility.name} Lv{facility.unlock}`, 0).Size =
					UDim2.fromOffset(150, 44)
			elseif level < Economy.maxFacilityLevel then
				local cost = money(Formulas.facilityCost(key, level + 1))
				button(upgrades, `{facility.name} {level + 1} • {cost}`, 150, function()
					invoke("UpgradeRoom", room.id, key)
				end, "Secondary")
			end
		end
	end
end

-- Kartu event di kiri atas; dibangun ulang hanya kalau kartunya berganti.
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
	music.Text = if state.musicOff then "🔇\nMusik" else "🎵\nMusik"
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
	book.Text = if waiting > 0 then `📖\nBuku ({waiting})` else "📖\nBuku Kos"
	if state.report then
		local r = state.report
		reportTitle.Text = "Tutup Buku"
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

-- Ringkasan progres offline, dipasang server sebagai atribut saat join
local function showOffline()
	local earned = player:GetAttribute("OfflineCash") :: number?
	if not earned then
		return
	end
	local away = player:GetAttribute("OfflineSeconds") :: number
	reportTitle.Text = "Selamat Balik!"
	reportText.Text = `Lo pergi {away // 3600} jam {away % 3600 // 60} menit.\n`
		.. (if earned > 0
			then `Kos tetap jalan:\n+{money(earned)}`
			else "Belum ada untung.\nIsi kamar atau cek gaji staf.")
		.. `\n\nOffline dihitung {Economy.offlineEfficiency * 100}%,`
		.. ` maksimal {Economy.offlineMaxHours} jam.`
	report.Visible = true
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

local function place(roomId: string?)
	panel.AnchorPoint = Vector2.new(if roomId then 0 else 0.5, 0)
	panel.Position = if roomId then UDim2.fromOffset(8, 8) else UDim2.new(0.5, 0, 0, 8)
	panel.Size = if roomId then UDim2.new(0.42, 0, 1, -84) else UDim2.new(0.92, 0, 1, -16)
end

-- Buku penuh: menu & chip disembunyikan supaya isinya lebih tinggi di layar HP
local function syncChrome()
	local full = panel.Visible and focused == nil
	dock.Visible = not full
	statusBar.Visible = not full
end

-- roomId = kartu kamar di sisi kiri; nil = kembali ke panel penuh (tertutup)
function focus(roomId: string?) -- dideklarasikan di atas
	focused = roomId
	place(roomId)
	panel.Visible = roomId ~= nil
	syncChrome()
	if lastState then
		draw(lastState)
	end
end

local function buildStatus()
	statusBar = make("Frame", gui, {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -8, 0, 8),
		Size = UDim2.fromScale(0.55, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
	})
	make("UIListLayout", statusBar, {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Wraps = true,
		Padding = UDim.new(0, 6),
	})
	for order, name in { "cash", "level", "reputation", "date", "close", "rent", "season" } do
		chips[name] = make("TextLabel", statusBar, {
			LayoutOrder = order,
			Size = UDim2.fromOffset(0, 30),
			AutomaticSize = Enum.AutomaticSize.X,
			Text = "…",
		}, "Chip")
	end
end

-- Satu deret menu di bawah tengah: bebas dari joystick (kiri) dan tombol lompat (kanan)
local function dockButton(
	icon: string,
	name: string,
	order: number,
	onClick: () -> (),
	tag: string?
): TextButton
	local created = button(dock, `{icon}\n{name}`, 84, onClick, tag)
	created.Size = UDim2.fromOffset(84, 56)
	created.TextSize = 15
	created.LayoutOrder = order
	return created
end

local function buildUi()
	gui = make("ScreenGui", player:WaitForChild("PlayerGui"), {
		Name = "Hud",
		ResetOnSpawn = false,
		-- Jendela HUD menutupi joystick & tombol lompat, bukan sebaliknya
		DisplayOrder = 1,
		-- Instance.new default-nya Global: isi panel ber-ZIndex tinggi tertutup latarnya sendiri
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	})
	buildStyles(gui)

	buildStatus()
	dock = make("Frame", gui, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -8),
		Size = UDim2.fromOffset(0, 56),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
	})
	make("UIListLayout", dock, {
		FillDirection = Enum.FillDirection.Horizontal,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 8),
	})

	toast = make("TextLabel", gui, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 80),
		Size = UDim2.fromOffset(300, 44),
		Visible = false,
		ZIndex = 5,
	}, "Panel")

	panel = window(UDim2.fromScale(0.9, 0.7))
	panel.ZIndex = 2
	place(nil)
	header = make("TextLabel", panel, {
		Position = UDim2.fromOffset(16, 8),
		Size = UDim2.new(1, -80, 0, 40),
		Text = "Buku Kos",
		TextXAlignment = Enum.TextXAlignment.Left,
	}, "Title")
	local shut = button(panel, "X", 44, function()
		focus(nil)
	end, "Secondary")
	shut.AnchorPoint = Vector2.new(1, 0)
	shut.Position = UDim2.new(1, -8, 0, 6)
	make("Frame", panel, {
		Position = UDim2.fromOffset(12, 54),
		Size = UDim2.new(1, -24, 0, 2),
		BackgroundColor3 = Palette.EmasPrada,
		BorderSizePixel = 0,
	})
	tabBar = make("Frame", panel, {
		Position = UDim2.fromOffset(12, 62),
		Size = UDim2.new(1, -24, 0, 44),
		BackgroundTransparency = 1,
	})
	make("UIListLayout", tabBar, {
		FillDirection = Enum.FillDirection.Horizontal,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 6),
	})
	for order, name in TABS do
		local item = button(tabBar, name, 0, function()
			tab = name
			if lastState then
				draw(lastState)
			end
		end)
		item.Size = UDim2.new(1 / #TABS, -5, 1, 0)
		item.TextSize = 15
		item.LayoutOrder = order
		tabButtons[name] = item
	end
	list = make("ScrollingFrame", panel, {
		Position = UDim2.fromOffset(12, 112),
		Size = UDim2.new(1, -24, 1, -122),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 8,
	})
	make("UIListLayout", list, { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8) })

	-- Garis tepi kartu paling kiri tidak terpotong
	make("UIPadding", list, { PaddingLeft = UDim.new(0, 2), PaddingTop = UDim.new(0, 2) })

	book = dockButton("📖", "Buku Kos", 1, function()
		local show = not panel.Visible or focused ~= nil
		focus(nil)
		panel.Visible = show
	end)
	music = dockButton("🎵", "Musik", 5, function()
		invoke("SetMusic", not (lastState and lastState.musicOff))
	end, "Secondary")
	-- Dua kolom supaya kelima kawasan muat di HP kecil (tinggi UI ±280 px)
	picker = window(UDim2.new(0.92, 0, 1, -8))
	picker.ZIndex = 3
	make("UIListLayout", picker, {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Wraps = true,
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
			Size = UDim2.new(0.5, -10, 0, 52),
			TextSize = 15,
			TextWrapped = true,
		})
		choice.Activated:Connect(function()
			chooseDistrict(id, false)
		end)
	end

	eventCard = make("Frame", gui, {
		-- Kiri atas: bawah kiri dipakai joystick HP
		Position = UDim2.fromOffset(8, 84),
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
		syncChrome()
	end)

	report = window(UDim2.new(0.9, 0, 1, -8))
	local limit = report:FindFirstChildOfClass("UISizeConstraint") :: UISizeConstraint
	limit.MaxSize = Vector2.new(320, 350)
	report.ZIndex = 3
	reportTitle = make("TextLabel", report, { Size = UDim2.new(1, 0, 0, 40) }, "Title")
	reportText = make("TextLabel", report, {
		Position = UDim2.fromOffset(0, 44),
		Size = UDim2.new(1, 0, 1, -104),
		TextSize = 16,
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

function HudController.addButton(
	text: string,
	width: number,
	onClick: () -> (),
	tag: string?
): TextButton
	return button(gui, text, width, onClick, tag)
end

function HudController.addDock(
	icon: string,
	name: string,
	order: number,
	onClick: () -> ()
): TextButton
	return dockButton(icon, name, order, onClick, "Secondary")
end

function HudController.start()
	remotes = ReplicatedStorage:WaitForChild("Remotes")
	local state = remotes:WaitForChild("State") :: RemoteEvent
	state.OnClientEvent:Connect(render)
	-- Papan tanah & petak kosong di halaman sendiri
	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		local plots = workspace:FindFirstChild("Plots")
		local own = plots and plots:FindFirstChild(player:GetAttribute("PlotId") or "")
		if not own or not prompt:IsDescendantOf(own) then
			return
		end
		if prompt.Name == "BeliPetak" then
			invoke("BuyLand")
		elseif prompt.Name == "BangunUsaha" then
			tab = "Usaha"
			focus(nil)
			panel.Visible = true
			if lastState then
				draw(lastState)
			end
		end
	end)
	player:GetAttributeChangedSignal("OfflineCash"):Connect(showOffline)
	showOffline()
	while invoke("Sync") == "loading" do
		task.wait(0.5)
	end
end

return HudController
