--!strict
-- Bentuk dasar sebagai data, dipakai kit kos dan landmark. Warna = nama di Palette.

-- `size` selalu ukuran sumbu dunia; silinder berdiri tegak.
export type Part = {
	name: string,
	size: { number },
	pos: { number },
	color: string,
	material: string,
	collide: boolean,
	tags: { string },
	roomId: string?,
	invisible: boolean?,
	shape: string?, -- "Cylinder" | "Ball" | "Oval"
	rot: { number }?, -- derajat, diputar di tempat; hanya untuk hiasan tanpa tabrakan
	alpha: number?, -- transparansi (kaca)
	mesh: string?, -- ID aset MeshPart (Config/Meshes)
}

local Shapes = {}

-- Blok yang alasnya di ketinggian `y`
function Shapes.block(
	name: string,
	x: number,
	y: number,
	z: number,
	sx: number,
	sy: number,
	sz: number,
	color: string,
	material: string?
): Part
	return {
		name = name,
		size = { sx, sy, sz },
		pos = { x, y + sy / 2, z },
		color = color,
		material = material or "SmoothPlastic",
		collide = true,
		tags = {},
	}
end

function Shapes.tube(
	name: string,
	x: number,
	y: number,
	z: number,
	width: number,
	height: number,
	color: string,
	material: string?
): Part
	local piece = Shapes.block(name, x, y, z, width, height, width, color, material)
	piece.shape = "Cylinder"
	return piece
end

function Shapes.ball(
	name: string,
	x: number,
	y: number,
	z: number,
	width: number,
	color: string,
	material: string?
): Part
	local piece = Shapes.block(name, x, y, z, width, width, width, color, material)
	piece.shape = "Ball"
	return piece
end

-- Lonjong (daun, kelopak), berpusat di (x, y, z)
function Shapes.oval(
	name: string,
	x: number,
	y: number,
	z: number,
	sx: number,
	sy: number,
	sz: number,
	color: string,
	rot: { number }?
): Part
	local piece = Shapes.block(name, x, y - sy / 2, z, sx, sy, sz, color)
	piece.shape = "Oval"
	piece.rot = rot
	piece.collide = false
	return piece
end

return Shapes
