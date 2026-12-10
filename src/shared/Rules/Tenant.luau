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
	local days = (wait or interval()) - speed
	if days <= 0 and waiting < Tenants.maxCandidates then
		return interval(), Tenant.roll(data, rng)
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
