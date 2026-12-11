--!strict
-- NPC di sekitar pemain: penghuni kos (data dari atribut plot) dan warga kota.
-- Hanya hiasan lokal; jadwalnya dihitung dari jam server (Rules/Npc) sehingga sama di semua klien.

local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared") :: any
local City = require(Shared.Config.City) :: any
local Config = require(Shared.Config.Npc) :: any
local Landmarks = require(Shared.Config.Landmarks) :: any
local Npc = require(Shared.Rules.Npc) :: any
local Travel = require(Shared.Rules.Travel) :: any
local NpcRig = require("../NpcRig")

local REFRESH = 0.3
local NEW_PER_REFRESH = 4

local player = Players.LocalPlayer

type Candidate = {
	key: string,
	role: string,
	seed: number,
	score: number,
	origin: Vector3,
	state: (now: number) -> any,
	face: string?, -- penghuni: gelembung mood
}

local active: { [string]: { rig: NpcRig.Rig, who: Candidate } } = {}
local residents: { [string]: any } = {} -- cache per penghuni
local decoded: { [Model]: { raw: string, list: { any } } } = setmetatable({}, { __mode = "k" }) :: any

local NpcController = {}

local function around(): Vector3?
	if player:GetAttribute("Denah") then
		return workspace.CurrentCamera.Focus.Position
	end
	local character = player.Character
	return character and character:GetPivot().Position
end

local function tenants(list: { Candidate }, focus: Vector3, now: number, nyepi: boolean)
	local plots = workspace:FindFirstChild("Plots")
	if not plots then
		return
	end
	for _, plot in plots:GetChildren() do
		local origin = plot:GetAttribute("Origin") :: Vector3?
		local raw = plot:GetAttribute("Penghuni") :: string?
		if not plot:IsA("Model") or not origin or not raw then
			continue
		end
		if (origin - focus).Magnitude > Config.radius + 64 then
			continue
		end
		local entry = decoded[plot]
		if not entry or entry.raw ~= raw then
			entry = { raw = raw, list = HttpService:JSONDecode(raw) }
			decoded[plot] = entry
		end
		-- Mode Denah menyembunyikan lantai di atas yang sedang dilihat
		local shown = if player:GetAttribute("DenahPlot") == plot.Name
			then player:GetAttribute("DenahLantai") :: number?
			else nil
		for _, resident in (entry :: any).list do
			if shown and (tonumber(resident.room:match("^%d+")) :: number) > shown then
				continue
			end
			local signature = `{resident.room}{HttpService:JSONEncode(resident.facilities)}{nyepi}`
			local memo = residents[resident.key]
			if not memo or memo.signature ~= signature then
				memo = {
					signature = signature,
					spots = Npc.activities(resident.room, resident.facilities, nyepi),
					route = {},
					seed = Npc.seed(resident.key),
				}
				residents[resident.key] = memo
			end
			local kept = memo
			local function state(at: number): any
				return Npc.tenantState(kept.spots, kept.seed, at, kept.route)
			end
			local current = state(now)
			local distance = (origin + Vector3.new(current.x, current.y, current.z) - focus).Magnitude
			if distance <= Config.radius then
				table.insert(list, {
					key = resident.key,
					role = resident.job,
					seed = kept.seed,
					score = distance / 2, -- penghuni didahulukan
					origin = origin,
					state = state,
					face = resident.face,
				})
			end
		end
	end
end

local function citizens(list: { Candidate }, people: { any }, focus: Vector3, now: number)
	local tourist = ReplicatedStorage:GetAttribute("Tourist")
	local turis = 0
	for _, person in people do
		if person.role == "turis" then
			turis += 1
			-- Di luar musim liburan, turis hanya separuh
			if not tourist and turis % 2 == 0 then
				continue
			end
		end
		local function state(at: number): any
			return Npc.personState(person, at)
		end
		local current = state(now)
		local distance = (Vector3.new(current.x, current.y, current.z) - focus).Magnitude
		if distance <= Config.radius then
			table.insert(list, {
				key = person.key,
				role = person.role,
				seed = person.seed,
				score = distance,
				origin = Vector3.zero,
				state = state,
			})
		end
	end
end

local function refresh(folder: Folder, templates: Instance, people: { any })
	local focus = around()
	local list: { Candidate } = {}
	if focus then
		local now = workspace:GetServerTimeNow()
		local nyepi = ReplicatedStorage:GetAttribute("Nyepi") == true
		tenants(list, focus, now, nyepi)
		if not nyepi then -- Nyepi: jalan kosong
			citizens(list, people, focus, now)
		end
	end
	table.sort(list, function(a, b)
		return a.score < b.score
	end)

	local wanted: { [string]: Candidate } = {}
	for index = 1, math.min(#list, Config.maxActive) do
		wanted[list[index].key] = list[index]
	end
	for key, entry in active do
		if not wanted[key] then
			entry.rig.model:Destroy()
			active[key] = nil
		end
	end
	local created = 0
	for key, who in wanted do
		local entry = active[key]
		if entry then
			entry.who = who
		elseif created < NEW_PER_REFRESH then
			local look = Npc.look(who.seed, who.role)
			local template = templates:FindFirstChild(`Rig{look.build}`)
			if template and template:IsA("Model") then
				local rig = NpcRig.new(template, look, key)
				local state = who.state(workspace:GetServerTimeNow())
				rig.place(
					who.origin.X + state.x,
					who.origin.Y + state.y,
					who.origin.Z + state.z,
					state.yaw,
					state.pose
				)
				rig.model.Parent = folder
				active[key] = { rig = rig, who = who }
				created += 1
			end
		end
	end
end

local faded: { [BasePart]: number } = {} -- nilai sebelum disembunyikan (Mode Denah)

local function passDoors()
	for _, door in CollectionService:GetTagged("PintuTertutup") do
		if not door:IsA("BasePart") then
			continue
		end
		local near = false
		for _, entry in active do
			if (entry.rig.model:GetPivot().Position - door.Position).Magnitude < 4.5 then
				near = true
				break
			end
		end
		if near ~= (faded[door] ~= nil) then
			local before = faded[door]
			faded[door] = if near then door.LocalTransparencyModifier else nil
			door.LocalTransparencyModifier = if near then 1 else before
		end
	end
end

local function animate()
	local now = workspace:GetServerTimeNow()
	for _, entry in active do
		local rig, who = entry.rig, entry.who
		local state = who.state(now)
		local yaw = state.yaw
		if state.pose == "work" then
			yaw += math.sin(now * 3) * 0.35 -- gerakan menyapu / menyiram
		end
		rig.place(
			who.origin.X + state.x,
			who.origin.Y + state.y,
			who.origin.Z + state.z,
			yaw,
			state.pose
		)
		rig.pose(state.pose, state.speed)
		rig.prop(state.prop)
		local text = if who.face
			then `{who.face}{state.icon}`
			elseif state.pose == "walk" then ""
			else state.icon
		if rig.label.Text ~= text then
			rig.label.Text = text
			local gui = rig.label.Parent :: BillboardGui
			gui.MaxDistance = if who.face then 100 else 45
		end
	end
end

function NpcController.start()
	local templates = ReplicatedStorage:WaitForChild("NpcRigs")
	local people = Npc.people(City.banjar, Landmarks.list, Travel.roadRects())
	local folder = Instance.new("Folder")
	folder.Name = "Npc"
	folder.Parent = workspace

	RunService.PreSimulation:Connect(animate)
	while true do
		refresh(folder, templates, people)
		passDoors()
		task.wait(REFRESH)
	end
end

return NpcController
