--!strict
-- State per pemain yang tidak disimpan (calon penghuni), cek jarak, dan kiriman State.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Plots = require(ReplicatedStorage.Shared.Config.Plots)
local Businesses = require(ReplicatedStorage.Shared.Config.Businesses)
local Formulas = require(ReplicatedStorage.Shared.Formulas)
local PlotBuilder = require("./PlotBuilder")
local Net = require(ReplicatedStorage.Shared.Net)
local Economy = require(ReplicatedStorage.Shared.Rules.Economy)
local Level = require(ReplicatedStorage.Shared.Rules.Level)
local Loan = require(ReplicatedStorage.Shared.Rules.Loan)
local Passport = require(ReplicatedStorage.Shared.Rules.Passport)
local Business = require(ReplicatedStorage.Shared.Rules.Business)
local Event = require(ReplicatedStorage.Shared.Rules.Event)
local DataService = require("./Services/DataService")

local MAX_PLOT_DISTANCE = 80
local HALF_PLOT = 64

local stateEvent = Net.event("State")

local Session = {}

Session.candidates = {} :: { [Player]: { any } }
Session.events = {} :: { [Player]: any } -- kartu yang menunggu jawaban

Players.PlayerRemoving:Connect(function(player)
	Session.candidates[player] = nil
	Session.events[player] = nil
end)

local function nearOwnPlot(player: Player): boolean
	local character = player.Character
	local plotId = player:GetAttribute("PlotId")
	if not character or not plotId then
		return false
	end
	local position = character:GetPivot().Position
	for _, plot in Plots do
		if plot.id == plotId then
			local dx = math.max(math.abs(position.X - plot.x) - HALF_PLOT, 0)
			local dz = math.max(math.abs(position.Z - plot.z) - HALF_PLOT, 0)
			return Vector2.new(dx, dz).Magnitude <= MAX_PLOT_DISTANCE
		end
	end
	return false
end

local function card(data: any, pending: any): any?
	if not pending then
		return nil
	end
	local event = Event.get(pending.id) :: any
	local job = "penghuni"
	for _, building in data.buildings do
		for _, room in building.rooms do
			if room.id == pending.roomId and room.tenantId then
				job = data.tenants[room.tenantId].job
			end
		end
	end
	local choices = {}
	for _, choice in event.choices do
		table.insert(choices, { label = choice.label, cash = choice.effects.cash })
	end
	return {
		id = event.id,
		title = event.title,
		text = (event.text:gsub("{job}", job)),
		choices = choices,
	}
end

function Session.push(player: Player, report: any?, stamps: { string }?)
	local data = DataService.get(player)
	if not data then
		return
	end
	local plots = workspace:FindFirstChild("Plots")
	local model = plots and plots:FindFirstChild(player:GetAttribute("PlotId") or "")
	if model and model:IsA("Model") then
		PlotBuilder.setFloors(model, data.buildings[1].floors)
		PlotBuilder.furnish(model, data.buildings[1].rooms, data.tenants, player.UserId)
		if data.district then
			PlotBuilder.lands(
				model,
				data.landSlots,
				data.businesses,
				data.daysPlayed,
				Formulas.formatRupiah(Business.landPrice(data)),
				if data.level < Businesses.unlock then Businesses.unlock else nil
			)
		end
		PlotBuilder.parking(model, data.staff.parkiran == true)
	end

	if model and model:IsA("Model") then
		PlotBuilder.nameboard(model, player:GetAttribute("KosName") or "", Passport.complete(data))
	end

	local rooms = {}
	if data.district then
		for _, room in data.buildings[1].rooms do
			table.insert(rooms, {
				id = room.id,
				facilities = room.facilities,
				price = Formulas.roomMarketPrice(room.facilities, data.district),
				tenant = room.tenantId and data.tenants[room.tenantId],
			})
		end
	end
	local loans = {}
	for _, loan in data.loans do
		table.insert(loans, {
			kind = loan.kind,
			monthsLeft = loan.monthsLeft,
			installment = Loan.installment(loan),
		})
	end
	local month = ReplicatedStorage:GetAttribute("Month") :: number
	local businesses = {}
	for _, business in data.businesses do
		businesses[business.id] = {
			level = business.level,
			daysLeft = math.max(business.readyDay - data.daysPlayed, 0),
			income = Business.monthlyIncome(data, business, month),
		}
	end
	player:SetAttribute("Level", data.level) -- dibaca peta kota pemain lain
	stateEvent:FireClient(player, {
		landSlots = data.landSlots,
		landPrice = data.district and Business.landPrice(data),
		businesses = businesses,
		staff = data.staff,
		event = card(data, Session.events[player]),
		adDays = data.adDays,
		filter = data.filter,
		closed = data.closed,
		loans = loans,
		bankLimit = Loan.bankLimit(data),
		district = data.district,
		cash = data.cash,
		reputation = data.reputation,
		level = data.level,
		xp = data.xp,
		xpToNext = Formulas.xpToNext(data.level),
		rentBox = data.rentBox,
		daysUntilClose = Economy.daysUntilClose(data),
		floors = data.buildings[1].floors,
		rooms = rooms,
		candidates = Session.candidates[player] or {},
		report = report,
		passport = data.passportStamps,
		stamps = stamps,
		kosName = data.kosName,
		title = data.title,
		musicOff = data.musicOff,
		closes = data.closes,
		assets = Level.assets(data),
		totalEarned = data.stats.totalEarned,
	})
end

-- Pembungkus semua aksi kamar: data dimuat, punya plot, dan cukup dekat.
function Session.action(name: string, run: (Player, any, ...any) -> string)
	Net.handle(name, function(player: Player, ...: any): string
		local data = DataService.get(player)
		if not data then
			return "loading"
		end
		if not nearOwnPlot(player) then
			return "far"
		end
		local result = run(player, data, ...)
		Session.push(player)
		return result
	end)
end

return Session
