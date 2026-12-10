--!strict
-- Geometri jalan, halte, dan aturan skuter.

local City = require("../Config/City")
local Landmarks = require("../Config/Landmarks")

local Travel = {}

local SACRED_MARGIN = 24 -- halaman luar pura ikut tanpa skuter

export type Rect = { x: number, z: number, w: number, d: number }

local rects: { Rect } = {}
local function addRoad(points: { { number } })
	for index = 2, #points do
		local a, b = points[index - 1], points[index]
		table.insert(rects, {
			x = (a[1] + b[1]) / 2,
			z = (a[2] + b[2]) / 2,
			-- diperpanjang setengah lebar supaya sudutnya tersambung
			w = math.abs(b[1] - a[1]) + City.roadWidth,
			d = math.abs(b[2] - a[2]) + City.roadWidth,
		})
	end
end
for _, link in City.links do
	addRoad(link.points)
end
for _, street in City.streets do
	addRoad(street)
end

function Travel.roadRects(): { Rect }
	return rects
end

local function inside(rect: Rect, x: number, z: number, margin: number): boolean
	return math.abs(x - rect.x) <= rect.w / 2 + margin
		and math.abs(z - rect.z) <= rect.d / 2 + margin
end

function Travel.onRoad(x: number, z: number, margin: number?): boolean
	for _, rect in rects do
		if inside(rect, x, z, margin or 0) then
			return true
		end
	end
	return false
end

function Travel.inSacred(x: number, z: number): boolean
	for _, landmark in Landmarks.list do
		if landmark.sacred and inside(landmark, x, z, SACRED_MARGIN) then
			return true
		end
	end
	return false
end

function Travel.nearStop(x: number, z: number): string?
	for _, stop in City.stops do
		if math.sqrt((x - stop.x) ^ 2 + (z - stop.z) ^ 2) <= City.stopRadius then
			return stop.id
		end
	end
	return nil
end

-- "ok" | "nyepi" | "sacred" | "road" (panggil di jalan)
function Travel.canRide(x: number, z: number, nyepi: boolean): string
	if nyepi then
		return "nyepi"
	end
	if Travel.inSacred(x, z) then
		return "sacred"
	end
	return if Travel.onRoad(x, z, 4) then "ok" else "road"
end

return Travel
