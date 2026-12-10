"""Bangun mesh low-poly dari JSON dump_kit.luau.

blender -b --factory-startup -P assets/models/build_kit.py -- kit.json assets/models/kit/furniture

Satu mesh per fasilitas-level, warna lewat satu atlas Palette bersama.
Bagian tembus pandang dipisah ke mesh *_Kaca; *_Kiri = cermin untuk kamar sisi kiri.
"""

import json
import math
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector

STUDS_PER_METRE = 1 / 0.28
CELL, GRID = 32, 8  # atlas 256 x 256
SOFT = {"Bantal", "Kasur", "Selimut", "Baju"}
LEGS = {"Kursi", "KakiMeja", "KakiRanjang"}

source, out = sys.argv[sys.argv.index("--") + 1 :]
data = json.loads(Path(source).read_text())
out = Path(out).resolve()  # Blender membaca path relatif dari akar drive
out.mkdir(parents=True, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene

names = sorted(data["palette"])
atlas = bpy.data.images.new("Palette", CELL * GRID, CELL * GRID, alpha=False)
pixels = [0.0] * (len(atlas.pixels))
for index, name in enumerate(names):
    rgb = [int(data["palette"][name][i : i + 2], 16) / 255 for i in (0, 2, 4)]
    col, row = index % GRID, index // GRID
    for y in range(row * CELL, (row + 1) * CELL):
        for x in range(col * CELL, (col + 1) * CELL):
            pixels[(y * CELL * GRID + x) * 4 : (y * CELL * GRID + x) * 4 + 4] = [*rgb, 1.0]
atlas.pixels = pixels
atlas.filepath_raw = str(out / "palette.png")
atlas.file_format = "PNG"
atlas.save()

material = bpy.data.materials.new("Palette")
material.use_nodes = True
texture = material.node_tree.nodes.new("ShaderNodeTexImage")
texture.image = atlas
material.node_tree.links.new(
    texture.outputs["Color"], material.node_tree.nodes["Principled BSDF"].inputs["Base Color"]
)


def add_box(bm, centre, size, bevel=0.06):
    """Balok bersudut tumpul ditambahkan ke bm."""
    part = bmesh.new()
    bmesh.ops.create_cube(part, size=1)
    bmesh.ops.scale(part, vec=Vector(size), verts=part.verts)
    width = min(bevel, min(size) * 0.3)
    bmesh.ops.bevel(part, geom=part.edges[:], offset=width, segments=1, affect="EDGES", clamp_overlap=True)
    bmesh.ops.translate(part, vec=Vector(centre), verts=part.verts)
    join(bm, part)


def join(bm, other):
    temp = bpy.data.meshes.new("temp")
    other.to_mesh(temp)
    other.free()
    bm.from_mesh(temp)
    bpy.data.meshes.remove(temp)


# Bentuk khusus: tetap di dalam kotak ukuran part, supaya tata letak dan NPC tidak berubah.
def fan(bm, size):
    """Kepala kipas menghadap -X: cincin, poros, dan empat bilah."""
    depth, width, _ = size
    radius, segments = width / 2, 16
    rings = []
    for x, r in ((-depth / 2, radius), (-depth / 2, radius * 0.82), (depth / 2, radius * 0.82), (depth / 2, radius)):
        rings.append(
            [
                bm.verts.new((x, r * math.cos(2 * math.pi * i / segments), r * math.sin(2 * math.pi * i / segments)))
                for i in range(segments)
            ]
        )
    for a, b in zip(rings, rings[1:] + rings[:1]):
        for i in range(segments):
            j = (i + 1) % segments
            bm.faces.new((a[i], a[j], b[j], b[i]))
    for quarter in range(4):
        blade = bmesh.new()
        bmesh.ops.create_cube(blade, size=1)
        bmesh.ops.scale(blade, vec=Vector((0.08, radius * 0.45, radius * 0.7)), verts=blade.verts)
        bmesh.ops.translate(blade, vec=Vector((0, 0, radius * 0.45)), verts=blade.verts)
        bmesh.ops.rotate(blade, matrix=Matrix.Rotation(math.pi / 2 * quarter + 0.4, 3, "X"), verts=blade.verts)
        join(bm, blade)


def toilet(bm, size):
    """Mangkuk bulat telur yang mengecil ke bawah, plus dudukan."""
    sx, sy, sz = size
    for height, bottom, top, z in ((sz * 0.82, 0.3, 0.5, -sz * 0.09), (sz * 0.18, 0.52, 0.52, sz * 0.41)):
        part = bmesh.new()
        bmesh.ops.create_cone(part, cap_ends=True, segments=14, radius1=bottom, radius2=top, depth=height)
        bmesh.ops.scale(part, vec=Vector((sx * 0.96, sy * 0.96, 1)), verts=part.verts)
        bmesh.ops.translate(part, vec=Vector((0, 0, z)), verts=part.verts)
        join(bm, part)


def headboard(bm, size):
    """Sandaran dengan puncak melengkung."""
    sx, sy, sz = size
    profile = [(-sx / 2, -sz / 2), (sx / 2, -sz / 2)]
    profile += [(sx / 2 * math.cos(a), sz * 0.42 + sz * 0.08 * math.sin(a)) for a in (math.pi * i / 10 for i in range(11))]
    front = [bm.verts.new((x, -sy / 2, z)) for x, z in profile]
    back = [bm.verts.new((x, sy / 2, z)) for x, z in profile]
    bm.faces.new(front)
    bm.faces.new(back[::-1])
    for i in range(len(profile)):
        j = (i + 1) % len(profile)
        bm.faces.new((front[j], front[i], back[i], back[j]))


def chair_back(bm, size):
    sx, sy, sz = size
    for side in (-1, 1):
        add_box(bm, (side * (sx / 2 - 0.1), 0, 0), (0.2, sy, sz))
    for z, height in ((sz / 2 - 0.25, 0.5), (0, 0.22)):
        add_box(bm, (0, 0, z), (sx - 0.4, sy * 0.7, height))


def cabinet(bm, size):
    """Badan lemari dengan dua daun pintu timbul di sisi -X."""
    sx, sy, sz = size
    add_box(bm, (0.04, 0, 0), (sx - 0.08, sy, sz), 0.1)
    for side in (-1, 1):
        add_box(bm, (-sx / 2 + 0.05, side * sy / 4, 0), (0.1, sy / 2 - 0.25, sz - 0.5), 0.04)


def special(part, size):
    name, (sx, sy, sz) = part["name"], size
    if part.get("shape"):
        return None
    if name in ("Kipas", "KipasDinding") and sy == sz and sy > 1.5:
        return fan
    if name == "Kloset" and sz > 1 and sy > 1.5:
        return toilet
    if name == "Sandaran":
        return headboard
    if name == "Kursi" and sy < 0.3 and sz > 1:
        return chair_back
    if name == "Lemari":
        return cabinet
    return None


def piece(part):
    """Satu part data -> bmesh sementara (Z ke atas, satuan stud)."""
    sx, sy, sz = part["size"]
    size = Vector((sx, sz, sy))
    bm = bmesh.new()
    shape = part.get("shape")
    custom = special(part, size)
    if custom:
        custom(bm, size)
    elif shape == "Ball":
        bmesh.ops.create_icosphere(bm, subdivisions=2, radius=sx / 2)
    elif shape == "Cylinder":
        # Ember & gayung mengecil ke bawah, kap lampu mengecil ke atas
        bottom = 0.75 if part["name"] in ("Ember", "Gayung") else 1
        top = 0.65 if part["name"] == "Lampu" and sx > 1 else 1
        bmesh.ops.create_cone(
            bm, cap_ends=True, segments=12, radius1=sx / 2 * bottom, radius2=sx / 2 * top, depth=sy
        )
    else:
        bmesh.ops.create_cube(bm, size=1)
        bmesh.ops.scale(bm, vec=size, verts=bm.verts)
        if part["name"] in LEGS and sy > max(sx, sz):  # kaki meruncing
            for vert in bm.verts:
                if vert.co.z < 0:
                    vert.co.x *= 0.65
                    vert.co.y *= 0.65
        soft = part["name"] in SOFT
        width = min(size) * (0.45 if soft else 0.22)
        width = min(width, 0.35 if soft else 0.12)
        if width > 0.02:
            bmesh.ops.bevel(
                bm,
                geom=bm.edges[:],
                offset=width,
                offset_type="OFFSET",
                segments=3 if soft else 1,
                profile=0.5,
                affect="EDGES",
                clamp_overlap=True,
            )
    x, y, z = part["pos"]
    bmesh.ops.translate(bm, vec=Vector((x, -z, y)), verts=bm.verts)

    # Semua UV menunjuk tengah kotak warnanya di atlas
    index = names.index(part["color"])
    uv = Vector(((index % GRID + 0.5) / GRID, (index // GRID + 0.5) / GRID))
    layer = bm.loops.layers.uv.get("UVMap") or bm.loops.layers.uv.new("UVMap")
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    for face in bm.faces:
        face.smooth = shape == "Ball"
        for loop in face.loops:
            loop[layer].uv = uv
    return bm


def mesh_object(name, parts):
    merged = bmesh.new()
    merged.loops.layers.uv.new("UVMap")
    for part in parts:
        bm = piece(part)
        temp = bpy.data.meshes.new("temp")
        bm.to_mesh(temp)
        bm.free()
        merged.from_mesh(temp)
        bpy.data.meshes.remove(temp)
    # Pivot di tengah kotak batas, sama seperti MeshPart Roblox
    low = Vector(min(v.co[i] for v in merged.verts) for i in range(3))
    high = Vector(max(v.co[i] for v in merged.verts) for i in range(3))
    centre = (low + high) / 2
    bmesh.ops.translate(merged, vec=-centre, verts=merged.verts)
    mesh = bpy.data.meshes.new(name)
    merged.to_mesh(mesh)
    merged.free()
    mesh.materials.append(material)
    obj = bpy.data.objects.new(name, mesh)
    obj.location = centre
    scene.collection.objects.link(obj)
    return obj


objects, report = {}, {}
for model in data["models"]:
    for suffix, glass in (("", False), ("_Kaca", True)):
        parts = [p for p in model["parts"] if (p.get("alpha", 0) > 0.3) == glass]  # cermin tetap pekat
        if not parts:
            continue
        obj = mesh_object(model["name"] + suffix, parts)
        objects.setdefault(model["name"].removesuffix("_Bawah"), []).append(obj)
        obj.data.calc_loop_triangles()
        report[obj.name] = {
            "triangles": len(obj.data.loop_triangles),
            "wall": model["wall"],
            "alpha": max(p.get("alpha", 0) for p in parts) if glass else 0,
            "centre": [obj.location.x, obj.location.z, -obj.location.y],
            "size": [obj.dimensions.x, obj.dimensions.z, obj.dimensions.y],
        }

# Kamar kiri adalah cermin sumbu X (rotasi 180 derajat akan ikut membalik Z)
mirrored = []
for obj in list(scene.collection.objects):
    mesh = obj.data.copy()
    mesh.transform(Matrix.Scale(-1, 4, (1, 0, 0)))
    mesh.flip_normals()
    copy = bpy.data.objects.new(obj.name + "_Kiri", mesh)
    mesh.name = copy.name
    copy.location = Vector((-obj.location.x, obj.location.y, obj.location.z))
    scene.collection.objects.link(copy)
    mirrored.append(copy)

# Ekspor dalam meter supaya ukuran stud benar setelah diimpor
for obj in scene.collection.objects:
    obj.select_set(True)
scene.unit_settings.scale_length = 1
for obj in scene.collection.objects:
    obj.data.transform(Matrix.Scale(1 / STUDS_PER_METRE, 4))
    obj.location /= STUDS_PER_METRE
bpy.ops.export_scene.gltf(filepath=str(out / "kos_furniture.glb"), export_format="GLB", use_selection=True)
for obj in scene.collection.objects:
    obj.data.transform(Matrix.Scale(STUDS_PER_METRE, 4))
    obj.location *= STUDS_PER_METRE
(out / "kos_furniture.json").write_text(json.dumps(report, indent=1))
for obj in mirrored:
    bpy.data.objects.remove(obj)

# Pratinjau: baris = fasilitas, kolom = level
rows = ["Kasur", "Lemari", "Meja", "AC", "KamarMandi"]
SPACING_X, SPACING_Y = 11, 12
for name, group in objects.items():
    facility, level = name.split("_Lv")
    cell = Vector((int(level) * SPACING_X, -rows.index(facility) * SPACING_Y, 0))
    low = min(o.location.z - o.dimensions.z / 2 for o in group)
    middle = Vector((0, 0, 0))
    for obj in group:
        middle += obj.location / len(group)
    turn = Matrix.Rotation(math.pi / 2, 3, "Z")
    for obj in group:
        obj.location = cell + turn @ (obj.location - Vector((middle.x, middle.y, low)))
        obj.rotation_euler = (0, 0, math.pi / 2)

ink = bpy.data.materials.new("Tinta")
ink.diffuse_color = (0.02, 0.02, 0.02, 1)


def label(text, position, size):
    curve = bpy.data.curves.new(text, "FONT")
    curve.body, curve.size, curve.align_x = text, size, "CENTER"
    curve.materials.append(ink)
    obj = bpy.data.objects.new(text, curve)
    obj.location = position
    obj.rotation_euler = (math.radians(55), 0, 0)
    scene.collection.objects.link(obj)


for level in range(6):
    label(f"Lv{level}", (level * SPACING_X, 9, 0), 2.4)
for row, facility in enumerate(rows):
    label(facility, (-10, -row * SPACING_Y, 0), 1.8)

camera = bpy.data.cameras.new("cam")
camera.type, camera.ortho_scale = "ORTHO", 88
cam = bpy.data.objects.new("cam", camera)
target = Vector((SPACING_X * 2.1, -SPACING_Y * 1.8, 1))
direction = Vector((-0.3, -1, 0.8)).normalized()
cam.location = target + direction * 200
cam.rotation_euler = (-direction).to_track_quat("-Z", "Y").to_euler()
scene.collection.objects.link(cam)
scene.camera = cam
scene.render.engine = "BLENDER_WORKBENCH"
scene.display.shading.light = "STUDIO"
scene.display.shading.color_type = "TEXTURE"
scene.display.shading.show_cavity = True
scene.display.shading.show_shadows = True
scene.view_settings.view_transform = "Standard"
scene.view_settings.exposure = 0.35
world = bpy.data.worlds.new("w")
world.color = (0.55, 0.62, 0.7)
scene.world = world
scene.display.shading.background_type = "WORLD"
scene.render.resolution_x, scene.render.resolution_y = 1800, 1500
scene.render.filepath = str(out / "pratinjau.png")
bpy.ops.render.render(write_still=True)

total = sum(r["triangles"] for r in report.values())
print(f"HASIL mesh={len(report)} cermin={len(mirrored)} segitiga={total} terbesar={max(r['triangles'] for r in report.values())}")
