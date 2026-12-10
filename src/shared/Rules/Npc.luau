--!strict
-- NPC sebagai fungsi murni dari benih & jam server: semua klien melihat orang yang sama
-- melakukan hal yang sama, tanpa kiriman jaringan.

local Config = require("../Config/Npc")

export type Point = { number } -- { x, y kaki, z }
export type Spot = {
	id: string,
	icon: string,
	zone: string, -- "room" | "corridor" | "yard"
	x: number,
	y: number,
	z: number,
	yaw: number,
	pose: string, -- "idle" | "sit" | "lie" | "wave" | "dance" | "work"
	prop: string?,
	hub: Point?, -- titik tengah kamar
}
export type State = {
	x: number,
	y: number,
	z: number,
	yaw: number,
	pose: string,
	icon: string,
	prop: string?,
	speed: number,
}
export type Person = {
	key: string,
	role: string,
	seed: number,
	points: { Point },
	pose: string,
	icon: string,
	yaw: number,
	prop: string?,
	speed: number,
	pause: number, -- detik berhenti di tiap ujung
	loop: boolean?,
}

local MODULUS = 2147483647
local GROUND = 0.4 -- sama dengan KosLayout
local FLOOR_HEIGHT = 14

local Npc = {}

function Npc.seed(text: string): number
	local hash = 7
	for index = 1, #text do
		hash = (hash * 131 + string.byte(text, index)) % MODULUS
	end
	return hash
end

local function stream(seed: number): () -> number
	local state = seed % (MODULUS - 1) + 1
	local function next(): number
		state = (state * 48271) % MODULUS
		return state / MODULUS
	end
	-- Benih berdekatan baru terpisah setelah beberapa putaran
	next()
	next()
	next()
	return next
end

local function pick<T>(list: { T }, roll: number): T
	return list[math.floor(roll * #list) + 1]
end

function Npc.look(seed: number, role: string)
	local random = stream(seed)
	local outfit: Config.Role = (Config.roles :: any)[role] or {}
	-- Urutan undian tetap, supaya ciri tubuh tidak ikut berubah karena pekerjaan
	local skin = pick(Config.skins, random())
	local hair = pick(Config.hairStyles, random())
	local hairColor = pick(Config.hairColors, random())
	local scale = Config.scaleMin + (Config.scaleMax - Config.scaleMin) * random()
	local build = math.floor(random() * #Config.builds) + 1
	local shirt, pants, shoes = random(), random(), random()
	local sleeves, legs = random(), random()
	return {
		skin = skin,
		hair = hair,
		hairColor = hairColor,
		scale = scale,
		build = build,
		shirt = pick(outfit.shirts or Config.shirts, shirt),
		pants = pick(outfit.pants or Config.pants, pants),
		shoes = pick(Config.shoes, shoes),
		longSleeves = outfit.longSleeves or sleeves < 0.25,
		longPants = outfit.longPants or legs < 0.5,
		items = outfit.items or {},
	}
end

local function yawTo(dx: number, dz: number): number
	return math.atan2(-dx, -dz)
end

-- Aktivitas yang bisa dilakukan penghuni satu kamar (koordinat relatif ke pusat plot).
function Npc.activities(roomId: string, facilities: { [string]: number }, nyepi: boolean): { Spot }
	local floorText, indexText = roomId:match("^(%d+)-(%d+)$")
	local floor, index = tonumber(floorText) :: number, tonumber(indexText) :: number
	local side = if index % 2 == 1 then -1 else 1
	local roomZ = if index <= 2 then 12 else -4
	local ground = GROUND + (floor - 1) * FLOOR_HEIGHT + 1
	local hub = { side * 13, ground, roomZ }
	local list: { Spot } = {}

	local function add(
		id: string,
		icon: string,
		zone: string,
		x: number,
		y: number,
		z: number,
		yaw: number,
		pose: string,
		prop: string?
	)
		table.insert(list, {
			id = id,
			icon = icon,
			zone = zone,
			x = x,
			y = y,
			z = z,
			yaw = yaw,
			pose = pose,
			prop = prop,
			hub = if zone == "room" then hub else nil,
		})
	end

	add("hp", "📱", "room", side * 13, ground, roomZ + 1.5, yawTo(-side, 0), "idle")
	add("santai", "🍜", "room", side * 15, ground, roomZ - 1, yawTo(-side, 0), "sit")
	if (facilities.kasur or 0) > 0 then
		local top = ground + Config.bedTop[facilities.kasur]
		add("tidur", "💤", "room", side * 21, top, roomZ - 3.5, 0, "lie")
	end
	if (facilities.meja or 0) > 0 then
		add("belajar", "📚", "room", side * 15, ground, roomZ + 3.5, yawTo(0, 1), "sit")
	end
	if (facilities.lemari or 0) > 0 then
		add("lemari", "👕", "room", side * 18.5, ground, roomZ + 5, yawTo(side, 0), "idle")
	end
	if (facilities.kamarMandi or 0) > 0 then
		add("mandi", "🚿", "room", side * 10, ground, roomZ - 1.5, yawTo(0, -1), "idle")
	end
	if nyepi then
		return list -- Nyepi: tinggal di kamar
	end

	add("lorong", "🚶", "corridor", side * 2.5, ground, roomZ, yawTo(-side, 0), "idle")
	if floor == 1 then
		-- Geser per kamar supaya tidak menumpuk di titik yang sama
		local nudge = (index - 2.5) * 1.6
		add("nyapu", "🧹", "yard", side * 18, GROUND, 28 + index * 2, yawTo(0, 1), "work", "sapu")
		add("siram", "🌱", "yard", 16 + nudge, GROUND, 34, yawTo(0, 1), "work", "gembor")
		add("bangku", "🪑", "yard", -14 + nudge, GROUND, 34, yawTo(0, 1), "sit")
		add("olahraga", "💪", "yard", side * 8 + nudge, GROUND, 42, yawTo(0, 1), "dance")
		add("ngobrol", "💬", "yard", side * 2.5, GROUND, 28 + index, yawTo(-side, 0), "wave")
	end
	return list
end

local function spotPoint(spot: Spot): Point
	return { spot.x, spot.y, spot.z }
end

-- Titik-titik dari sebuah tempat ke lorong tengah, lewat pintu.
local function toCorridor(spot: Spot): { Point }
	local path = { spotPoint(spot) }
	if spot.zone == "room" then
		local hub = spot.hub :: Point
		local side = if hub[1] < 0 then -1 else 1
		table.insert(path, hub)
		table.insert(path, { side * 6.25, hub[2], hub[3] })
		table.insert(path, { 0, hub[2], hub[3] })
	elseif spot.zone == "corridor" then
		table.insert(path, { 0, spot.y, spot.z })
	else
		table.insert(path, { spot.x, GROUND, 25 })
		table.insert(path, { 0, GROUND, 24 }) -- depan pintu
		table.insert(path, { 0, GROUND + 1, 16 }) -- dalam
	end
	return path
end

function Npc.route(from: Spot, to: Spot): { Point }
	-- Satu ruang yang sama: tidak perlu lewat pintu
	if from.zone == "yard" and to.zone == "yard" then
		return { spotPoint(from), { from.x, GROUND, 26 }, { to.x, GROUND, 26 }, spotPoint(to) }
	end
	if from.zone == "room" and to.zone == "room" then
		return { spotPoint(from), from.hub :: Point, spotPoint(to) }
	end
	local path = toCorridor(from)
	local back = toCorridor(to)
	for index = #back, 1, -1 do
		table.insert(path, back[index])
	end
	return path
end

local function length(path: { Point }): number
	local total = 0
	for index = 2, #path do
		local a, b = path[index - 1], path[index]
		total += math.sqrt((b[1] - a[1]) ^ 2 + (b[3] - a[3]) ^ 2)
	end
	return total
end

-- Posisi & arah setelah berjalan `distance` sepanjang jalur.
local function along(path: { Point }, distance: number): (number, number, number, number)
	local yaw = 0
	for index = 2, #path do
		local a, b = path[index - 1], path[index]
		local step = math.sqrt((b[1] - a[1]) ^ 2 + (b[3] - a[3]) ^ 2)
		if step > 0 then
			yaw = yawTo(b[1] - a[1], b[3] - a[3])
			if distance <= step then
				local t = distance / step
				return a[1] + (b[1] - a[1]) * t,
					a[2] + (b[2] - a[2]) * t,
					a[3] + (b[3] - a[3]) * t,
					yaw
			end
			distance -= step
		end
	end
	local last = path[#path]
	return last[1], last[2], last[3], yaw
end

-- `cache` (opsional) menyimpan rute selama satu slot supaya tidak dihitung tiap frame.
function Npc.tenantState(spots: { Spot }, seed: number, now: number, cache: any?): State
	local shifted = now + seed % Config.slotSeconds
	local slot = math.floor(shifted / Config.slotSeconds)
	local elapsed = shifted - slot * Config.slotSeconds
	local memo: any = cache or {}
	if memo.slot ~= slot then
		local function choose(at: number): Spot
			return pick(spots, stream((seed % 1000003) * 1009 + at)())
		end
		memo.slot = slot
		memo.spot = choose(slot)
		memo.path = Npc.route(choose(slot - 1), memo.spot)
		memo.length = length(memo.path)
	end
	local spot: Spot = memo.spot
	local duration = math.min(memo.length / Config.walkSpeed, Config.slotSeconds * 0.7)
	if elapsed < duration and memo.length > 0.5 then
		local x, y, z, yaw = along(memo.path, memo.length * elapsed / duration)
		return {
			x = x,
			y = y,
			z = z,
			yaw = yaw,
			pose = "walk",
			icon = spot.icon,
			speed = memo.length / duration,
		}
	end
	return {
		x = spot.x,
		y = spot.y,
		z = spot.z,
		yaw = spot.yaw,
		pose = spot.pose,
		icon = spot.icon,
		prop = spot.prop,
		speed = 0,
	}
end

-- Warga, turis, dan pekerja di kota (koordinat dunia). Pura sengaja tanpa NPC.
function Npc.people(
	banjar: { { number } },
	landmarks: { [string]: any },
	roads: { any }
): { Person }
	local list: { Person } = {}

	local function add(
		role: string,
		points: { Point },
		pose: string,
		icon: string,
		options: {
			yaw: number?,
			speed: number?,
			pause: number?,
			loop: boolean?,
			prop: string?,
		}?
	)
		local extra = options or {}
		local key = `{role}{#list}`
		table.insert(list, {
			key = key,
			role = role,
			seed = Npc.seed(key),
			points = points,
			pose = pose,
			icon = icon,
			yaw = extra.yaw or 0,
			speed = extra.speed or 5,
			pause = extra.pause or 0,
			loop = extra.loop,
			prop = extra.prop,
		})
	end
	local function stay(
		role: string,
		x: number,
		y: number,
		z: number,
		faceX: number,
		faceZ: number,
		pose: string,
		icon: string,
		prop: string?
	)
		add(role, { { x, y, z } }, pose, icon, { yaw = yawTo(faceX, faceZ), prop = prop })
	end

	-- Warga nongkrong di bale banjar
	for _, spot in banjar do
		local x, z = spot[1], spot[2]
		stay("warga", x - 3, 2, z, 1, 0, "sit", "☕")
		stay("warga", x + 3, 2, z, -1, 0, "sit", "💬")
		stay("warga", x, 2, z + 4, 0, -1, "wave", "👋")
	end

	local pasar = landmarks.pasar
	for _, stall in { { -27, -19.5 }, { 12, -19.5 }, { -12, 1.5 }, { 27, 1.5 } } do
		stay("pedagang", pasar.x + stall[1], 1, pasar.z + stall[2], 0, 1, "wave", "🛒")
	end
	for _, dx in { -3, 3 } do
		add(
			if dx < 0 then "warga" else "turis",
			{ { pasar.x + dx, 1, pasar.z + 26 }, { pasar.x + dx, 1, pasar.z - 20 } },
			"idle",
			"🧺",
			{ speed = 3 + dx / 6, pause = 6 }
		)
	end

	local beach = landmarks.pantai_kuta
	for _, chair in { { -4, 24 }, { 22, 48 } } do
		stay("turis", beach.x + chair[1], 1.6, beach.z + chair[2], 0, -1, "lie", "😎")
	end
	stay("turis", beach.x - 20, 0.4, beach.z + 36, -1, 0, "idle", "📷")
	add(
		"peselancar",
		{ { beach.x - 28, 0.4, beach.z - 60 }, { beach.x - 28, 0.4, beach.z + 60 } },
		"wave",
		"🏄",
		{ pause = 5 }
	)

	local airport = landmarks.bandara
	local tx, tz = airport.x - 40, airport.z - 20
	add(
		"pelancong",
		{ { tx - 30, 0.5, tz + 14 }, { tx + 30, 0.5, tz + 14 } },
		"idle",
		"🧳",
		{ pause = 4 }
	)
	add(
		"pelancong",
		{ { tx, 0.5, tz + 24 }, { tx, 0.5, tz - 8 } },
		"wave",
		"✈️",
		{ speed = 4, pause = 6 }
	)
	stay("pelancong", tx - 18, 0.5, tz - 6, 0, 1, "sit", "📱")
	stay("warga", tx - 22, 0.5, tz - 18, 0, 1, "wave", "🎫")

	local park = landmarks.monumen
	local loop: { Point } = {}
	for _, corner in
		{
			{ 38, 32 },
			{ 32, 38 },
			{ -32, 38 },
			{ -38, 32 },
			{ -38, -32 },
			{ -32, -38 },
			{ 32, -38 },
			{ 38, -32 },
		}
	do
		table.insert(loop, { park.x + corner[1], 1, park.z + corner[2] })
	end
	table.insert(loop, loop[1])
	add("pelari", loop, "idle", "🏃", { speed = 9, loop = true })
	add("pelari", loop, "idle", "🏃", { speed = 7, loop = true })
	stay("turis", park.x, 1, park.z + 34, 0, -1, "idle", "📷")

	local rice = landmarks.sawah_subak
	stay("petani", rice.x, 2.2, rice.z + 45, 0, -1, "work", "🌾", "sapu")
	stay("petani", rice.x - 44, 3, rice.z + 23, 0, -1, "work", "🌾", "sapu")
	add(
		"petani",
		{ { rice.x - 60, 0.4, rice.z + 62 }, { rice.x + 40, 0.4, rice.z + 62 } },
		"idle",
		"💧",
		{ speed = 4, pause = 5 }
	)

	local forest = landmarks.hutan_wanara
	add(
		"turis",
		{ { forest.x - 2, 0.5, forest.z - 70 }, { forest.x - 2, 0.5, forest.z + 24 } },
		"idle",
		"📷",
		{ speed = 4, pause = 7 }
	)
	stay("turis", forest.x + 3, 0.5, forest.z + 10, 1, 0, "wave", "🐒")

	local puri = landmarks.puri_agung
	stay("turis", puri.x, 1, puri.z + 22, 0, -1, "idle", "📷")
	add(
		"warga",
		{ { puri.x - 30, 1, puri.z + 14 }, { puri.x + 30, 1, puri.z + 14 } },
		"idle",
		"🌼",
		{ speed = 3, pause = 8 }
	)

	local hill = landmarks.garuda_bukit
	stay("turis", hill.x + 10, 0, hill.z + 49, 0, -1, "idle", "📷")

	-- Pejalan kaki di tepi jalan, bolak-balik
	for number, road in roads do
		local alongX = road.w >= road.d
		local half = math.max(road.w, road.d) / 2
		local edge = math.min(road.w, road.d) / 2 - 2
		for walker = 1, math.floor(half / 55) do
			local side = if (number + walker) % 2 == 0 then edge else -edge
			local a = if alongX
				then { road.x - half + 6, 0.2, road.z + side }
				else { road.x + side, 0.2, road.z - half + 6 }
			local b = if alongX
				then { road.x + half - 6, 0.2, road.z + side }
				else { road.x + side, 0.2, road.z + half - 6 }
			local role = if walker % 3 == 0 then "turis" else "warga"
			add(role, { a, b }, "idle", "🚶", { speed = 4 + (walker % 3), pause = 3 })
		end
	end
	return list
end

function Npc.personState(person: Person, now: number): State
	local path = person.points
	local function result(x: number, y: number, z: number, yaw: number, walking: boolean): State
		return {
			x = x,
			y = y,
			z = z,
			yaw = yaw,
			pose = if walking then "walk" else person.pose,
			icon = person.icon,
			prop = if walking then nil else person.prop,
			speed = if walking then person.speed else 0,
		}
	end
	if #path == 1 then
		return result(path[1][1], path[1][2], path[1][3], person.yaw, false)
	end
	local total = length(path)
	local walk = total / person.speed
	if person.loop then
		local x, y, z, yaw = along(path, ((now + person.seed % 997) % walk) * person.speed)
		return result(x, y, z, yaw, true)
	end
	-- jalan - berhenti - balik - berhenti
	local cycle = 2 * (walk + person.pause)
	local t = (now + person.seed % 997) % cycle
	local forward = t < walk + person.pause
	if not forward then
		t -= walk + person.pause
	end
	local distance = math.min(t * person.speed, total)
	local x, y, z, yaw = along(path, if forward then distance else total - distance)
	if not forward then
		yaw += math.pi
	end
	return result(x, y, z, yaw, t < walk)
end

return Npc
