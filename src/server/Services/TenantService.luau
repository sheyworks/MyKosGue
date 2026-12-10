--!strict
-- Calon penghuni, terima/tolak, dan tagih hutang.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Tenants = require(ReplicatedStorage.Shared.Config.Tenants)
local Tenant = require(ReplicatedStorage.Shared.Rules.Tenant)
local Formulas = require(ReplicatedStorage.Shared.Formulas)
local Session = require("../Session")

local random = Random.new()
local function rng(): number
	return random:NextNumber()
end

local waiting: { [Player]: number } = {} -- hari sampai calon berikutnya

local TenantService = {}

local function list(player: Player): { any }
	local candidates = Session.candidates[player] or {}
	Session.candidates[player] = candidates
	return candidates
end

local function find(player: Player, candidateId: string): number?
	for index, candidate in list(player) do
		if candidate.id == candidateId then
			return index
		end
	end
	return nil
end

-- Pemain tanpa penghuni langsung dapat satu calon.
function TenantService.welcome(player: Player, data: any)
	if data.district and next(data.tenants) == nil and #list(player) == 0 then
		table.insert(list(player), Tenant.roll(data, rng))
	end
end

function TenantService.tick(player: Player, data: any, nyepi: boolean)
	if nyepi then
		return
	end
	-- Brosur aktif: calon datang 2x lebih sering
	local month = ReplicatedStorage:GetAttribute("Month") :: number
	local speed = (if data.adDays > 0 then 2 else 1) * Formulas.demand(data.district, month)
	local days = (waiting[player] or random:NextInteger(1, Tenants.candidateDaysMax)) - speed
	if days <= 0 and #list(player) < Tenants.maxCandidates then
		table.insert(list(player), Tenant.roll(data, rng))
		days = random:NextInteger(1, Tenants.candidateDaysMax)
	end
	waiting[player] = days
end

function TenantService.init()
	Players.PlayerRemoving:Connect(function(player)
		waiting[player] = nil
	end)
	Session.action("AcceptTenant", function(player, data, candidateId, roomId)
		local index = find(player, candidateId)
		if not index then
			return "invalid"
		end
		local result = Tenant.accept(data, list(player)[index], roomId)
		if result == "ok" then
			table.remove(list(player), index)
		end
		return result
	end)
	Session.action("RejectTenant", function(player, _, candidateId)
		local index = find(player, candidateId)
		if not index then
			return "invalid"
		end
		table.remove(list(player), index)
		return "ok"
	end)
	Session.action("ChatTenant", function(_, data, roomId)
		return Tenant.chat(data, roomId)
	end)
	Session.action("CollectDebt", function(_, data, roomId, method)
		return Tenant.collectDebt(data, roomId, method, rng())
	end)
end

return TenantService
