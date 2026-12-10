--!strict
-- Memilih dan menjawab event kartu. Kartu tertunda = { id, roomId? }.

local Calendar = require("../Config/Calendar")
local Kawasan = require("../Config/Events/Kawasan")
local Umum = require("../Config/Events/Umum")
local Economy = require("../Config/Economy")
local Levels = require("../Config/Levels")
local Tenants = require("../Config/Tenants")
local Business = require("./Business")
local Level = require("./Level")
local Tenant = require("./Tenant")

local Event = {}

Event.list = {} :: { any }
local byId: { [string]: any } = {}
for _, group in { Umum :: any, Kawasan :: any } do
	for _, event in group do
		table.insert(Event.list, event)
		byId[event.id] = event
	end
end

function Event.get(id: string): any?
	return byId[id]
end

local function closeCount(data: any): number
	local count = 0
	for _, tenant in data.tenants do
		if tenant.closeness > Tenants.friendCloseness then
			count += 1
		end
	end
	return count
end

-- Kamar yang penghuninya cocok jadi sasaran event.
local function targets(data: any, requires: any): { string }
	local rooms = {}
	for _, building in data.buildings do
		for _, room in building.rooms do
			local tenant = room.tenantId and data.tenants[room.tenantId]
			if
				tenant
				and (not requires.job or tenant.job == requires.job)
				and (not requires.trait or tenant.trait == requires.trait)
				and (
					not requires.troubled
					or tenant.mood < Tenants.lateMood
					or tenant.trait == "Pelupa"
				)
			then
				table.insert(rooms, room.id)
			end
		end
	end
	return rooms
end

local function eligible(data: any, requires: any, month: number): boolean
	return (not requires.level or data.level >= requires.level)
		and (not requires.district or data.district == requires.district)
		and (not requires.rainy or (Calendar.rainyMonths :: any)[month] == true)
		and (not requires.noStaff or not data.staff[requires.noStaff])
		and (not requires.business or #data.businesses > 0)
		and (not requires.freeLand or data.landSlots < Economy.businessSlots)
		and (not requires.closeTenants or closeCount(data) >= requires.closeTenants)
end

-- `cooldowns[id]` = daysPlayed saat event boleh muncul lagi.
function Event.pool(data: any, month: number, cooldowns: { [string]: number }): { any }
	local pool = {}
	for _, event in Event.list do
		if
			event.weight > 0
			and data.daysPlayed >= (cooldowns[event.id] or 0)
			and eligible(data, event.requires, month)
		then
			local rooms = if event.requires.tenant then targets(data, event.requires) else nil
			if not rooms or #rooms > 0 then
				table.insert(pool, { event = event, rooms = rooms })
			end
		end
	end
	return pool
end

function Event.roll(
	data: any,
	month: number,
	cooldowns: { [string]: number },
	rng: () -> number
): any?
	local pool = Event.pool(data, month, cooldowns)
	local total = 0
	for _, entry in pool do
		total += entry.event.weight
	end
	local left = rng() * total
	for _, entry in pool do
		left -= entry.event.weight
		if left < 0 then
			local rooms = entry.rooms
			return {
				id = entry.event.id,
				roomId = rooms and rooms[math.floor(rng() * #rooms) + 1],
			}
		end
	end
	return nil
end

local function clamp(value: number): number
	return math.clamp(value, 0, 100)
end

local function apply(data: any, effects: any, roomId: string?, rng: () -> number)
	local room = roomId and Tenant.findRoom(data, roomId)
	local target = room and room.tenantId and data.tenants[room.tenantId]

	data.cash += effects.cash or 0
	data.reputation = clamp(data.reputation + (effects.reputation or 0))
	for _, tenant in data.tenants do
		local mood = effects.moodAll or 0
		if tenant == target then
			mood += effects.mood or 0
			tenant.closeness = clamp(tenant.closeness + (effects.closeness or 0))
		else
			mood += effects.moodOthers or 0
		end
		if tenant.closeness > Tenants.friendCloseness then
			mood += effects.moodClose or 0
		end
		tenant.mood = clamp(tenant.mood + mood)
	end
	if effects.collect and roomId then
		Tenant.collectDebt(data, roomId, effects.collect, rng())
	end
	if effects.closeBusiness then
		local open = {}
		for _, business in data.businesses do
			if Business.ready(data, business) then
				table.insert(open, business)
			end
		end
		local victim = open[math.floor(rng() * #open) + 1]
		if victim then
			victim.readyDay = data.daysPlayed + effects.closeBusiness
		end
	end
end

-- Mengembalikan "ok" | "money" | "level" | "max" | "invalid", plus id event lanjutan.
function Event.resolve(data: any, pending: any, index: number, rng: () -> number): (string, string?)
	local event = byId[pending.id]
	local choice = event and event.choices[index]
	if not choice then
		return "invalid", nil
	end
	local effects = choice.effects
	if effects.cash and effects.cash < 0 and data.cash < -effects.cash then
		return "money", nil
	end
	if effects.buyLand then
		local result = Business.buyLand(data, effects.buyLand)
		if result ~= "ok" then
			return result, nil
		end
	end

	apply(data, effects, pending.roomId, rng)
	if choice.risk and rng() < choice.risk.chance then
		apply(data, choice.risk.effects, pending.roomId, rng)
	end
	Level.addXp(data, Levels.xp.event)

	local followUp = choice.followUp
	return "ok", if followUp and rng() < followUp.chance then followUp.id else nil
end

return Event
