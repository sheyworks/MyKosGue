--!strict
-- Calon penghuni, penerimaan, dan tagih hutang. `rng` mengembalikan angka [0, 1).

local Economy = require("../Config/Economy")
local Levels = require("../Config/Levels")
local Tenants = require("../Config/Tenants")
local Formulas = require("../Formulas")
local Level = require("./Level")
local Staff = require("./Staff")

local Tenant = {}

function Tenant.findRoom(data: any, roomId: string): any?
	for _, building in data.buildings do
		for _, room in building.rooms do
			if room.id == roomId then
				return room
			end
		end
	end
	return nil
end

local function pick(list: { string }, rng: () -> number): string
	return list[math.floor(rng() * #list) + 1]
end

function Tenant.roll(data: any, rng: () -> number): any
	local job = pick(Tenants.jobs, rng)
	local range = (Tenants.budgets :: any)[job]
	local steps = (range.max - range.min) / Tenants.budgetStep + 1
	local id = `t{data.nextTenantId}`
	data.nextTenantId += 1
	return {
		id = id,
		job = job,
		trait = pick(Tenants.traits, rng),
		budget = range.min + math.floor(rng() * steps) * Tenants.budgetStep,
	}
end

-- Wajah di atas kepala penghuni.
function Tenant.face(mood: number): string
	return if mood >= Economy.startMood
		then "😊"
		elseif mood >= Tenants.lateMood then "😐"
		else "😠"
end

-- Filter otomatis: budget minimal `data.filter`% dari kamar kosong termurah.
function Tenant.passes(data: any, candidate: any): boolean
	if data.filter == 0 then
		return true
	end
	local cheapest = math.huge
	for _, building in data.buildings do
		for _, room in building.rooms do
			if not room.tenantId then
				cheapest =
					math.min(cheapest, Formulas.roomMarketPrice(room.facilities, data.district))
			end
		end
	end
	return cheapest == math.huge or candidate.budget >= cheapest * data.filter / 100
end

-- "ok" | "invalid". 0 = mati, selain itu 10–100 kelipatan 10.
function Tenant.setFilter(data: any, percent: number): string
	if percent < 0 or percent > 100 or percent % 10 ~= 0 then
		return "invalid"
	end
	data.filter = percent
	return "ok"
end

-- "ok" | "invalid"
function Tenant.swap(data: any, candidates: { any }, index: number, rng: () -> number): string
	if not candidates[index] then
		return "invalid"
	end
	data.reputation = math.clamp(data.reputation + Tenants.swapReputation, 0, 100)
	candidates[index] = Tenant.roll(data, rng)
	return "ok"
end

-- Penghuni yang sudah akrab membawa satu teman, sekali saja.
function Tenant.friend(data: any, waiting: number, rng: () -> number): any?
	if data.closed or waiting >= Tenants.maxCandidates then
		return nil
	end
	for _, tenant in data.tenants do
		if tenant.closeness > Tenants.friendCloseness and not tenant.broughtFriend then
			tenant.broughtFriend = true
			local candidate = Tenant.roll(data, rng)
			local range = (Tenants.budgets :: any)[tenant.job]
			candidate.job = tenant.job
			candidate.budget = math.clamp(candidate.budget, range.min, range.max)
			return candidate
		end
	end
	return nil
end

-- Satu hari berlalu di papan calon. Mengembalikan sisa hari dan calon baru (kalau ada).
function Tenant.arrive(
	data: any,
	wait: number?,
	waiting: number,
	month: number,
	rng: () -> number,
	day: number?
): (number, any?)
	local function interval(): number
		return math.floor(rng() * Tenants.candidateDaysMax) + 1
	end
	local speed = (if data.adDays > 0 then 2 else 1) * Formulas.demand(data.district, month, day)
	if data.closed then
		return wait or interval(), nil
	end
	local days = (wait or interval()) - speed
	if days <= 0 and waiting < Tenants.maxCandidates then
		local candidate = Tenant.roll(data, rng)
		return interval(), if Tenant.passes(data, candidate) then candidate else nil
	end
	return days, nil
end

-- "ok" | "occupied" | "budget" | "invalid"
function Tenant.accept(data: any, candidate: any, roomId: string): string
	local room = Tenant.findRoom(data, roomId)
	if not room or not data.district then
		return "invalid"
	end
	if room.tenantId then
		return "occupied"
	end
	if candidate.budget < Formulas.roomMarketPrice(room.facilities, data.district) then
		return "budget"
	end
	room.tenantId = candidate.id
	data.tenants[candidate.id] = {
		id = candidate.id,
		job = candidate.job,
		trait = candidate.trait,
		budget = candidate.budget,
		mood = math.min(Economy.startMood + Staff.moodBonus(data), 100),
		closeness = 0,
		debt = 0,
		lateDays = 0,
		lastCollect = -1,
	}
	Level.addXp(data, Levels.xp.newTenant)
	return "ok"
end

-- "paid" | "refused" | "wait" (sudah ditagih hari ini) | "invalid"
function Tenant.collectDebt(data: any, roomId: string, method: string, roll: number): string
	local room = Tenant.findRoom(data, roomId)
	local tenant = room and room.tenantId and data.tenants[room.tenantId]
	local style = (Tenants.collect :: any)[method]
	if not tenant or not style or tenant.debt <= 0 then
		return "invalid"
	end
	if tenant.lastCollect == data.daysPlayed then
		return "wait"
	end
	tenant.lastCollect = data.daysPlayed
	tenant.mood = math.clamp(tenant.mood + style.mood, 0, 100)
	data.reputation = math.clamp(data.reputation + style.reputation, 0, 100)
	if roll >= style.chance then
		return "refused"
	end
	data.cash += tenant.debt
	data.monthIncome += tenant.debt
	data.stats.totalEarned += tenant.debt
	tenant.debt = 0
	tenant.lateDays = 0
	return "paid"
end

-- "ok" | "invalid" (tidak ada yang bisa ditagih)
function Tenant.collectAll(data: any, method: string, rng: () -> number): string
	local result = "invalid"
	for _, building in data.buildings do
		for _, room in building.rooms do
			local outcome = Tenant.collectDebt(data, room.id, method, rng())
			if outcome == "paid" or outcome == "refused" then
				result = "ok"
			end
		end
	end
	return result
end

-- "ok" | "locked" (belum cukup sering nunggak) | "invalid". Hutangnya hangus.
function Tenant.evict(data: any, roomId: string): string
	local room = Tenant.findRoom(data, roomId)
	local tenant = room and room.tenantId and data.tenants[room.tenantId]
	if not room or not tenant then
		return "invalid"
	end
	if (tenant.missed or 0) < Tenants.evictAfterMissed then
		return "locked"
	end
	data.tenants[room.tenantId] = nil
	room.tenantId = nil
	data.reputation = math.clamp(data.reputation + Tenants.evictReputation, 0, 100)
	return "ok"
end

-- "ok" | "wait" (sudah ngobrol hari ini) | "invalid"
function Tenant.chat(data: any, roomId: string): string
	local room = Tenant.findRoom(data, roomId)
	local tenant = room and room.tenantId and data.tenants[room.tenantId]
	if not tenant then
		return "invalid"
	end
	if tenant.lastChat == data.daysPlayed then
		return "wait"
	end
	tenant.lastChat = data.daysPlayed
	tenant.closeness = math.min(tenant.closeness + Tenants.chatCloseness, 100)
	Level.addXp(data, Levels.xp.chat)
	return "ok"
end

return Tenant
