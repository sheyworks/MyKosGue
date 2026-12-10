-- Jalankan: lune run tests/npc
local fs = require("@lune/fs")
local City = require("../src/shared/Config/City")
local Config = require("../src/shared/Config/Npc")
local Landmarks = require("../src/shared/Config/Landmarks")
local Npc = require("../src/shared/Rules/Npc")
local Tenants = require("../src/shared/Config/Tenants")
local Travel = require("../src/shared/Rules/Travel")
local KosLayout = require("../src/server/KosLayout")
local CityLayout = require("../src/server/CityLayout")

local passed, failed = 0, 0
local function check(name: string, actual: any, expected: any)
	if actual == expected then
		passed += 1
	else
		failed += 1
		print(`GAGAL {name}: dapat {actual}, harusnya {expected}`)
	end
end

local palette = fs.readFile("src/shared/Palette.luau")
local function inPalette(name: string): boolean
	return palette:find(`{name} = hex`, 1, true) ~= nil
end

-- Penampilan
for _, job in Tenants.jobs do
	check(`{job} punya busana`, Config.roles[job] ~= nil, true)
end
check("benih stabil", Npc.seed("denpasar_1/t1"), Npc.seed("denpasar_1/t1"))
check("benih beda", Npc.seed("denpasar_1/t1") ~= Npc.seed("denpasar_1/t2"), true)

local seen = { skin = {}, hair = {}, shirt = {} }
local lowest, highest = math.huge, 0
for n = 1, 300 do
	local seed = Npc.seed(`orang{n}`)
	local look = Npc.look(seed, "warga")
	seen.skin[look.skin], seen.hair[look.hair], seen.shirt[look.shirt] = true, true, true
	lowest, highest = math.min(lowest, look.scale), math.max(highest, look.scale)
	check("penampilan tetap", Npc.look(seed, "warga").shirt, look.shirt)
	-- Warna kulit tidak boleh terkait pekerjaan
	check("kulit lepas dari pekerjaan", Npc.look(seed, "Pegawai bank").skin, look.skin)
	for _, color in { look.skin, look.hairColor, look.shirt, look.pants, look.shoes } do
		check(`warna {color} ada di Palette`, inPalette(color), true)
	end
end
local function size(set): number
	local n = 0
	for _ in set do
		n += 1
	end
	return n
end
check("semua warna kulit muncul", size(seen.skin), #Config.skins)
check("semua gaya rambut muncul", size(seen.hair), #Config.hairStyles)
check("baju beragam", size(seen.shirt) >= 5, true)
check("ada yang pendek", lowest < 0.9, true)
check("ada yang tinggi", highest > 1.08, true)

-- Aktivitas penghuni
local full = { kasur = 2, lemari = 1, meja = 1, ac = 1, kamarMandi = 1 }
local function ids(list): { [string]: boolean }
	local set = {}
	for _, spot in list do
		set[spot.id] = true
	end
	return set
end
local bare = ids(Npc.activities("1-1", {}, false))
check("tanpa kasur tidak tidur", bare.tidur, nil)
check("tanpa meja tidak belajar", bare.belajar, nil)
local rich = ids(Npc.activities("1-1", full, false))
for _, id in
	{ "tidur", "belajar", "lemari", "mandi", "nyapu", "siram", "bangku", "olahraga", "ngobrol" }
do
	check(`lantai 1 bisa {id}`, rich[id], true)
end
for _, spot in Npc.activities("1-1", full, false) do
	if spot.pose == "sit" then
		-- Bangku digambar oleh rig, jadi titik duduk = lantai
		check(`{spot.id} duduk dari lantai`, spot.y, if spot.zone == "yard" then 0.4 else 0.4 + 1)
	end
end
local upstairs = ids(Npc.activities("2-1", full, false))
check("lantai 2 tidak ke halaman", upstairs.nyapu, nil)
check("lantai 2 tetap jalan di lorong", upstairs.lorong, true)
local quiet = ids(Npc.activities("1-1", full, true))
check("Nyepi tidak keluar", quiet.nyapu or quiet.olahraga or quiet.ngobrol or quiet.lorong, nil)

-- Rute tidak menembus tembok
local walls = {}
for _, part in KosLayout.build(2) do
	if part.name == "DindingLuar" or part.name == "DindingDalam" then
		table.insert(walls, part)
	end
end
local function inWall(x: number, y: number, z: number): boolean
	for _, wall in walls do
		if
			math.abs(x - wall.pos[1]) < wall.size[1] / 2 + 0.5
			and math.abs(z - wall.pos[3]) < wall.size[3] / 2 + 0.5
			and math.abs(y + 2 - wall.pos[2]) < wall.size[2] / 2
		then
			return true
		end
	end
	return false
end
for _, roomId in { "1-1", "1-2", "1-3", "1-4", "2-1", "2-2", "2-3", "2-4" } do
	local list = Npc.activities(roomId, full, false)
	for _, from in list do
		for _, to in list do
			local path, hit = Npc.route(from, to), false
			for index = 2, #path do
				local a, b = path[index - 1], path[index]
				for step = 0, 40 do
					local t = step / 40
					if
						inWall(
							a[1] + (b[1] - a[1]) * t,
							a[2] + (b[2] - a[2]) * t,
							a[3] + (b[3] - a[3]) * t
						)
					then
						hit = true
					end
				end
			end
			check(`{roomId} {from.id} ke {to.id} lewat pintu`, hit, false)
		end
	end
end

-- Tidur tepat di atas kasur yang digambar, untuk tiap level
for level = 1, 5 do
	local top = 0
	for _, part in KosLayout.furnish("1-1", { kasur = level }) do
		if part.name == "Kasur" then
			top = math.max(top, part.pos[2] + part.size[2] / 2)
		end
	end
	for _, spot in Npc.activities("1-1", { kasur = level }, false) do
		if spot.id == "tidur" then
			check(`kasur Lv{level} setinggi titik tidur`, math.abs(spot.y - top) < 0.001, true)
		end
	end
end

-- Penghuni di halaman tidak menembus pagar, tiang, atau perabot halaman
local yardParts = KosLayout.build(1)
for room = 1, 4 do
	local list = Npc.activities(`1-{room}`, full, false)
	for _, from in list do
		for _, to in list do
			local path, hit = Npc.route(from, to), nil :: string?
			for index = 2, #path do
				local a, b = path[index - 1], path[index]
				for step = 0, 40 do
					local t = step / 40
					local x, z = a[1] + (b[1] - a[1]) * t, a[3] + (b[3] - a[3]) * t
					for _, part in yardParts do
						if
							part.collide
							and z > 20
							and part.pos[2] + part.size[2] / 2 > 1.6
							and part.pos[2] - part.size[2] / 2 < 5
							and math.abs(x - part.pos[1]) < part.size[1] / 2 + 0.5
							and math.abs(z - part.pos[3]) < part.size[3] / 2 + 0.5
						then
							hit = part.name
						end
					end
				end
			end
			check(`1-{room} {from.id} ke {to.id} tidak menabrak`, hit, nil)
		end
	end
end

-- Jadwal
local spots = Npc.activities("1-3", full, false)
local walking, doing, jumps = 0, {}, 0
local cache = {}
local previous = Npc.tenantState(spots, 77, 1000, cache)
for tick = 1, 4000 do
	local state = Npc.tenantState(spots, 77, 1000 + tick * 0.1, cache)
	if state.pose == "walk" then
		walking += 1
	else
		doing[state.pose] = true
	end
	if math.abs(state.x - previous.x) + math.abs(state.z - previous.z) > 3 then
		jumps += 1
	end
	previous = state
end
check("kadang berjalan", walking > 0, true)
check("kadang tidur", doing.lie, true)
check("kadang duduk", doing.sit, true)
check("tidak pernah loncat posisi", jumps, 0)
local once, again = Npc.tenantState(spots, 77, 5000), Npc.tenantState(spots, 77, 5000, {})
check(
	"sama di semua klien",
	once.x == again.x and once.z == again.z and once.pose == again.pose,
	true
)

-- Warga kota
local people = Npc.people(City.banjar, Landmarks.list, Travel.roadRects())
local roles = {}
local keys = {}
for _, person in people do
	check("kunci unik", keys[person.key], nil)
	keys[person.key] = true
	roles[person.role] = true
	check(`{person.role} dikenal`, Config.roles[person.role] ~= nil, true)
	for _, point in person.points do
		check(`{person.key} tidak di area pura`, Travel.inSacred(point[1], point[3]), false)
	end
end
for _, role in { "warga", "turis", "pedagang", "petani", "pelancong", "pelari", "peselancar" } do
	check(`ada {role}`, roles[role], true)
end
local moved, still = false, false
for _, person in people do
	local a, b = Npc.personState(person, 100), Npc.personState(person, 103)
	if #person.points > 1 then
		moved = moved or a.x ~= b.x or a.z ~= b.z
	else
		still = still or (a.x == b.x and a.z == b.z)
	end
end
check("pejalan bergerak", moved, true)
check("yang diam tetap di tempat", still, true)

-- Warga menapak di permukaan dan tidak menembus benda (geometri kota yang sebenarnya)
local solids = {}
for _, group in CityLayout.build(City.stops, Landmarks.list, Travel.roadRects()) do
	for _, part in group.parts do
		table.insert(solids, part)
	end
end
for _, part in CityLayout.dressing(City.banjar, City.gates).parts do
	table.insert(solids, part)
end
local function over(part, x: number, z: number): boolean
	return math.abs(x - part.pos[1]) <= part.size[1] / 2
		and math.abs(z - part.pos[3]) <= part.size[3] / 2
end
for _, person in people do
	local float, inside = nil :: string?, nil :: string?
	local points = person.points
	for index = 1, math.max(#points - 1, 1) do
		local a, b = points[index], points[index + 1] or points[index]
		local steps = math.max(1, math.ceil(math.abs(b[1] - a[1]) + math.abs(b[3] - a[3])))
		for step = 0, steps do
			local t = step / steps
			local x, y, z = a[1] + (b[1] - a[1]) * t, a[2], a[3] + (b[3] - a[3]) * t
			local surface = 0
			for _, part in solids do
				local top = part.pos[2] + part.size[2] / 2
				local bottom = part.pos[2] - part.size[2] / 2
				if over(part, x, z) then
					if top <= y + 1.2 then
						surface = math.max(surface, top)
					elseif bottom < y + 4 and part.collide then
						inside = `{part.name} di {math.floor(x)},{math.floor(z)}`
					end
				end
			end
			if math.abs(surface - y) > 0.6 then
				float = `y={y} permukaan={surface} di {math.floor(x)},{math.floor(z)}`
			end
		end
	end
	check(`{person.key} {person.pose} menapak`, float, nil)
	if person.pose ~= "sit" and person.pose ~= "lie" then
		check(`{person.key} tidak menembus benda`, inside, nil)
	end
end

print(`{passed} lulus, {failed} gagal`)
if failed > 0 then
	error("test gagal")
end
