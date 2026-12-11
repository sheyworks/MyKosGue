--!strict
-- Memilih bunyi dari perubahan State yang dikirim server. Nama = kunci di AudioIds.sfx.

local Sound = {}

local function totals(state: any): (number, number)
	local tenants, upgrades = 0, state.floors or 0
	for _, room in state.rooms or {} do
		if room.tenant then
			tenants += 1
		end
		for _, level in room.facilities do
			upgrades += level
		end
	end
	return tenants, upgrades
end

function Sound.cues(before: any?, state: any): { string }
	local cues: { string } = {}
	if not before then
		return cues
	end
	local oldTenants, oldUpgrades = totals(before)
	local tenants, upgrades = totals(state)

	if state.level > before.level then
		table.insert(cues, "levelUp")
	end
	if tenants ~= oldTenants then
		table.insert(cues, if tenants > oldTenants then "tenantIn" else "tenantOut")
	end
	if state.stamps and #state.stamps > 0 then
		table.insert(cues, "stamp")
	end
	if state.event and (not before.event or before.event.id ~= state.event.id) then
		table.insert(cues, "card")
	end
	if upgrades > oldUpgrades then
		table.insert(cues, "upgrade")
	end
	if state.report then
		table.insert(cues, if state.report.profit >= 0 then "profit" else "loss")
	elseif state.cash > before.cash and state.rentBox < before.rentBox then
		table.insert(cues, "collect")
	elseif state.cash < before.cash and upgrades == oldUpgrades then
		table.insert(cues, "pay")
	end
	return cues
end

return Sound
