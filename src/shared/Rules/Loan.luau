--!strict
-- Pinjaman bank & pinjol. Bunga flat dari pokok awal; satu pinjaman aktif per jenis.

local Config = require("../Config/Economy")

local Loan = {}

local function find(data: any, kind: string): any?
	for _, loan in data.loans do
		if loan.kind == kind then
			return loan
		end
	end
	return nil
end

-- shortcut: rata-rata sepanjang masa, bukan beberapa bulan terakhir.
function Loan.bankLimit(data: any): number
	if data.closes == 0 then
		return 0
	end
	local average = (data.stats.totalEarned - data.monthIncome) / data.closes
	return math.floor(average * Config.loans.bank.incomeMultiple / 100_000) * 100_000
end

-- "ok" | "active" | "limit" | "invalid"
function Loan.take(data: any, kind: string): string
	local info = (Config.loans :: any)[kind]
	if not info then
		return "invalid"
	end
	if find(data, kind) then
		return "active"
	end
	local amount = if kind == "bank" then Loan.bankLimit(data) else info.amount
	if amount <= 0 then
		return "limit"
	end
	data.cash += amount
	table.insert(data.loans, { kind = kind, principal = amount, monthsLeft = info.months })
	return "ok"
end

function Loan.installment(loan: any): number
	local info = (Config.loans :: any)[loan.kind]
	return math.floor(loan.principal / info.months + loan.principal * info.monthlyRate + 0.5)
end

-- Sisa pokok semua pinjaman.
function Loan.outstanding(data: any): number
	local total = 0
	for _, loan in data.loans do
		total += loan.principal * loan.monthsLeft / (Config.loans :: any)[loan.kind].months
	end
	return math.floor(total)
end

-- Satu bulan cicilan semua pinjaman. Mengembalikan total dan apakah ada pinjol.
function Loan.payMonth(data: any): (number, boolean)
	local total, online = 0, false
	for index = #data.loans, 1, -1 do
		local loan = data.loans[index]
		total += Loan.installment(loan)
		online = online or loan.kind == "pinjol"
		loan.monthsLeft -= 1
		if loan.monthsLeft <= 0 then
			table.remove(data.loans, index)
		end
	end
	return total, online
end

return Loan
