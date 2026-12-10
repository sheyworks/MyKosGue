--!strict
-- Isi tab Buku Kos selain "Kamar". `kit` = pembuat elemen milik HudController.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared") :: any
local Economy = require(Shared.Config.Economy) :: any
local Formulas = require(Shared.Formulas) :: any
local Levels = require(Shared.Config.Levels) :: any

local money = Formulas.formatRupiah
local STAFF_ORDER = { "wifi", "cleaning", "parkiran", "penjaga", "satpam" }

local Sections = {}

local function title(kit: any, text: string)
	kit.label(kit.list, text, kit.next(), "Title")
end

local function text(kit: any, content: string)
	kit.label(kit.list, content, kit.next())
end

local function action(kit: any, caption: string, remote: string, ...: any)
	local args = table.pack(...)
	kit.button(kit.row(kit.list, kit.next()), caption, 260, function()
		kit.invoke(remote, table.unpack(args, 1, args.n))
	end)
end

function Sections.building(kit: any, state: any)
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
		local detail = `{info.name} • {money(info.monthly)}/bulan`
		if state.staff[id] then
			text(kit, `✔ {detail}`)
			action(kit, `Berhentikan {info.name}`, "FireStaff", id)
		elseif state.level < info.unlock then
			text(kit, `🔒 {detail} • Lv{info.unlock}`)
		else
			text(kit, detail)
			local price = if info.price > 0 then ` • pasang {money(info.price)}` else ""
			action(kit, `Sewa {info.name}{price}`, "HireStaff", id)
		end
	end

	title(kit, "Brosur")
	if state.adDays > 0 then
		text(kit, `✔ Aktif {state.adDays} hari lagi`)
	else
		action(kit, `Pasang brosur • {money(Economy.ads.brosur)}`, "BuyAd")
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

return Sections
