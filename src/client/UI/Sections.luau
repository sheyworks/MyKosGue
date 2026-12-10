--!strict
-- Isi tab Buku Kos selain "Kamar". `kit` = pembuat elemen milik HudController.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared") :: any
local Businesses = require(Shared.Config.Businesses) :: any
local Economy = require(Shared.Config.Economy) :: any
local Formulas = require(Shared.Formulas) :: any
local Landmarks = require(Shared.Config.Landmarks) :: any
local Levels = require(Shared.Config.Levels) :: any
local Build = require(Shared.Rules.Build) :: any
local Facilities = require(Shared.Config.Facilities) :: any
local Level = require(Shared.Rules.Level) :: any

local money = Formulas.formatRupiah
local STAFF_ORDER = { "wifi", "cleaning", "parkiran", "penjaga", "satpam" }
local BUSINESS_ORDER = {
	"angkringan",
	"parkir",
	"warmindo",
	"fotokopi",
	"laundry",
	"rental_ps",
	"futsal",
	"coworking",
}

local FACILITY_ORDER = { "kasur", "lemari", "meja", "ac", "kamarMandi" }

local Sections = {}

-- Tombol berbiaya besar: tekan pertama menampilkan total, tekan kedua membeli.
function Sections.confirm(kit: any, parent: Instance, caption: string, cost: number, run: () -> ())
	local created: TextButton
	created = kit.button(parent, caption, 260, function()
		if created.Text == caption then
			created.Text = `Yakin? Total {money(cost)}`
		else
			run()
		end
	end)
end

local function title(kit: any, text: string)
	kit.label(kit.list, text, kit.next(), "Title")
end

local function text(kit: any, content: string)
	kit.label(kit.list, content, kit.next())
end

-- Salinan kit yang menulis ke dalam satu kartu
local function boxed(kit: any): any
	local inner = table.clone(kit)
	inner.list = kit.card(kit.list, kit.next())
	return inner
end

local function action(kit: any, caption: string, remote: string, ...: any)
	local args = table.pack(...)
	kit.button(kit.row(kit.list, kit.next()), caption, 260, function()
		kit.invoke(remote, table.unpack(args, 1, args.n))
	end)
end

function Sections.building(kit: any, state: any)
	title(kit, `{Level.title(state.level)} • Lv{state.level}`)
	local target = Level.nextRequirement(state.level)
	if target then
		local need = Levels.requirements[target]
		local floors = if state.floors >= need.floors then "✔" else "🔒"
		local assets = if state.assets >= need.assets then "✔" else "🔒"
		text(kit, `Syarat Lv{target}: {floors} {need.floors} lantai`)
		text(kit, `{assets} aset {money(need.assets)} (sekarang {money(state.assets)})`)
	end

	title(kit, "Upgrade massal (semua kamar +1)")
	local data = { level = state.level, buildings = { { rooms = state.rooms } } }
	for _, id in FACILITY_ORDER do
		local info = Facilities[id]
		local cost = Build.massCost(data, id)
		if state.level >= info.unlock and cost > 0 then
			Sections.confirm(
				kit,
				kit.row(kit.list, kit.next()),
				`{info.name} semua kamar`,
				cost,
				function()
					kit.invoke("MassUpgrade", id)
				end
			)
		end
	end

	title(kit, "Gedung")
	local nextFloor = state.floors + 1
	if state.floors >= Economy.maxFloors then
		text(kit, "Lantai sudah maksimal")
	elseif state.level < Levels.floorUnlocks[nextFloor] then
		text(kit, `🔒 Lantai {nextFloor} terbuka di Lv{Levels.floorUnlocks[nextFloor]}`)
	else
		local cost = money(Formulas.floorCost(nextFloor))
		action(kit, `Bangun lantai {nextFloor} • {cost}`, "AddFloor")
	end

	title(kit, "Staf & fasilitas bersama")
	for _, id in STAFF_ORDER do
		local info = Economy.staff[id]
		local box = boxed(kit)
		local detail = `{info.name} • {money(info.monthly)}/bulan`
		if state.staff[id] then
			text(box, `✔ {detail}`)
			action(box, `Berhentikan {info.name}`, "FireStaff", id)
		elseif state.level < info.unlock then
			text(box, `🔒 {detail} • Lv{info.unlock}`)
		else
			text(box, detail)
			local price = if info.price > 0 then ` • pasang {money(info.price)}` else ""
			action(box, `Sewa {info.name}{price}`, "HireStaff", id)
		end
	end

	title(kit, "Brosur")
	if state.adDays > 0 then
		text(kit, `✔ Aktif {state.adDays} hari lagi`)
	else
		action(kit, `Pasang brosur • {money(Economy.ads.brosur)}`, "BuyAd")
	end
end

function Sections.business(kit: any, state: any)
	title(kit, "Lahan")
	if state.level < Businesses.unlock then
		text(kit, `🔒 Lahan & usaha terbuka di Lv{Businesses.unlock}`)
		return
	end
	text(kit, `Petak dimiliki: {state.landSlots}/{Economy.businessSlots}`)
	if state.landSlots < Economy.businessSlots then
		action(kit, `Beli petak • {money(state.landPrice)}`, "BuyLand")
	end

	title(kit, "Usaha")
	for _, id in BUSINESS_ORDER do
		local info = Businesses.list[id]
		local owned = state.businesses[id]
		local box = boxed(kit)
		if not owned then
			text(
				box,
				`{info.name} • ±{money(info.income)}/bulan • rawat {money(info.upkeep)}`
					.. ` • bangun {info.buildDays} hari`
			)
			action(box, `Bangun • {money(info.capital)}`, "BuildBusiness", id)
		elseif owned.daysLeft > 0 then
			text(box, `🚧 {info.name} • selesai {owned.daysLeft} hari lagi`)
		else
			text(box, `✔ {info.name} Lv{owned.level} • ±{money(owned.income)}/bulan`)
			if owned.level < Businesses.maxLevel then
				local cost = money(Formulas.businessUpgradeCost(id, owned.level))
				action(box, `Upgrade {info.name} • {cost}`, "UpgradeBusiness", id)
			end
		end
	end
end

function Sections.finance(kit: any, state: any)
	title(kit, "Pinjaman aktif")
	if #state.loans == 0 then
		text(kit, "Tidak ada")
	end
	for _, loan in state.loans do
		local name = if loan.kind == "bank" then "Bank" else "Pinjol"
		text(kit, `{name} • cicilan {money(loan.installment)} • sisa {loan.monthsLeft} bulan`)
	end

	local bank, pinjol = Economy.loans.bank, Economy.loans.pinjol
	title(kit, "Ajukan pinjaman")
	text(kit, `Bank: bunga {bank.monthlyRate * 100}%/bulan, {bank.months} bulan`)
	action(kit, `Pinjam bank • {money(state.bankLimit)}`, "TakeLoan", "bank")
	text(
		kit,
		`Pinjol: bunga {pinjol.monthlyRate * 100}%/bulan, {pinjol.months} bulan. Telat = diteror!`
	)
	action(kit, `Pinjol • {money(pinjol.amount)}`, "TakeLoan", "pinjol")
end

-- Pengaturan di atas daftar calon.
function Sections.tenantTools(kit: any, state: any)
	local row = kit.row(kit.list, kit.next())
	local door = if state.closed then "Pendaftaran: TUTUP" else "Pendaftaran: buka"
	kit.button(row, door, 170, function()
		kit.invoke("ToggleClosed")
	end)
	local steps = { [0] = 50, [50] = 80, [80] = 100, [100] = 0 }
	local label = if state.filter == 0 then "mati" else `{state.filter}%`
	kit.button(row, `Filter budget: {label}`, 170, function()
		kit.invoke("SetFilter", steps[state.filter] or 0)
	end)

	for _, room in state.rooms do
		if room.tenant and room.tenant.debt > 0 then
			local collect = kit.row(kit.list, kit.next())
			for _, method in { "halus", "tegas", "keras" } do
				kit.button(collect, `Tagih semua ({method})`, 170, function()
					kit.invoke("CollectAll", method)
				end)
			end
			break
		end
	end
end

function Sections.passport(kit: any, state: any)
	local ids = {}
	for id in Landmarks.list do
		table.insert(ids, id)
	end
	table.sort(ids)
	title(kit, "Paspor Dewata")
	text(kit, `Datangi landmark: {money(Landmarks.stampCash)} + XP per stempel baru.`)
	text(kit, "10 stempel = papan nama kos edisi Bali.")
	for _, id in ids do
		local mark = if state.passport[id] then "✔" else "○"
		text(kit, `{mark} {Landmarks.list[id].name}`)
	end
	local harvest = if state.passport.panen then "✔" else "○"
	text(kit, `{harvest} Stempel panen (sawah, bulan 4 & 9)`)
end

return Sections
