"""Cut a detailed CC0 model (Poly Haven glTF) down to a PlayStation prop.

  blender -b --python tools/assets/psx_model.py -- in=assets/models/<id>/<id>.gltf out=assets/psx_props/<name> [tris=300] [size=64]

The way a 1997 prop was made: a few hundred triangles, one small page with its colour, its
shading and its wear painted in. Here: join, decimate to the budget, unwrap afresh, bake the
original's colour (and its ambient occlusion, as painted shading) onto the page with Cycles, cut
it to 15-bit colour with an ordered dither, export <name>.glb (unfiltered page, no normals maps,
no roughness: the game lights it per vertex on shaders/ps1.gdshader)."""
import bpy, sys, os
import numpy as np

args = dict(a.split("=", 1) for a in (sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []) if "=" in a)
SRC = args["in"]; OUT = args["out"]; TRIS = int(args.get("tris", 300)); SIZE = int(args.get("size", 64))
name = os.path.basename(OUT.rstrip("/"))

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=os.path.abspath(SRC))
hi = [o for o in bpy.data.objects if o.type == "MESH"]
# the original, joined and kept for the bake
bpy.ops.object.select_all(action="DESELECT")
for o in hi: o.select_set(True)
bpy.context.view_layer.objects.active = hi[0]
bpy.ops.object.join()
src = bpy.context.view_layer.objects.active
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
# the low copy
lo = src.copy(); lo.data = src.data.copy(); bpy.context.collection.objects.link(lo)
lo.name = name
tris0 = sum(len(p.vertices) - 2 for p in lo.data.polygons)
bpy.ops.object.select_all(action="DESELECT"); lo.select_set(True); bpy.context.view_layer.objects.active = lo
bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.mesh.remove_doubles(threshold=0.002); bpy.ops.object.mode_set(mode="OBJECT")
def ntris(o): return sum(len(p.vertices) - 2 for p in o.data.polygons)
def decimate(o, budget):
    for _ in range(4):
        t = ntris(o)
        if t <= budget: break
        m = o.modifiers.new("d", "DECIMATE"); m.ratio = max(0.001, budget / t); m.use_collapse_triangulate = True
        bpy.ops.object.modifier_apply(modifier="d")
if tris0 > TRIS: decimate(lo, TRIS)
# a second, gentler planar pass cleans flat faces the collapse left
m = lo.modifiers.new("p", "DECIMATE"); m.decimate_type = "DISSOLVE"; m.angle_limit = 0.035
bpy.ops.object.modifier_apply(modifier="p")
if ntris(lo) > TRIS * 1.5:
    # many loose parts the collapse can't merge (a bed's springs, a plant's leaves): one closed
    # shell first, the way a 1997 modeller would have built it, then down to budget
    print("PSX remesh", name, ntris(lo))
    m = lo.modifiers.new("r", "REMESH"); m.mode = "VOXEL"; m.voxel_size = max(src.dimensions) / float(args.get("voxels", 48))
    bpy.ops.object.modifier_apply(modifier="r")
    decimate(lo, TRIS)
bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.mesh.quads_convert_to_tris()
while lo.data.uv_layers: lo.data.uv_layers.remove(lo.data.uv_layers[0])
lo.data.uv_layers.new(name="UV")
bpy.ops.uv.smart_project(angle_limit=1.15, island_margin=0.02)
bpy.ops.object.mode_set(mode="OBJECT")
lo.data.materials.clear()
mat = bpy.data.materials.new(name + "_psx"); mat.use_nodes = True; nt = mat.node_tree
img = bpy.data.images.new(name + "_bake", SIZE * 4, SIZE * 4)
tn = nt.nodes.new("ShaderNodeTexImage"); tn.image = img; nt.nodes.active = tn
lo.data.materials.append(mat)
sc = bpy.context.scene; sc.render.engine = "CYCLES"; sc.cycles.device = "CPU"; sc.cycles.samples = 16
bk = sc.render.bake; bk.use_selected_to_active = True; bk.margin = 4
dim = max(src.dimensions); bk.cage_extrusion = dim * 0.03; bk.max_ray_distance = dim * 0.08
bpy.ops.object.select_all(action="DESELECT"); src.select_set(True); lo.select_set(True); bpy.context.view_layer.objects.active = lo
bk.use_pass_direct = False; bk.use_pass_indirect = False; bk.use_pass_color = True
bpy.ops.object.bake(type="DIFFUSE")
col = np.array(img.pixels[:], dtype=np.float32).reshape(SIZE * 4, SIZE * 4, 4)[..., :3].copy()
# ambient occlusion of the original, painted in as shading
img2 = bpy.data.images.new(name + "_ao", SIZE * 4, SIZE * 4); tn.image = img2
bpy.ops.object.select_all(action="DESELECT"); lo.select_set(True); bpy.context.view_layer.objects.active = lo
bk.use_selected_to_active = False
sc.world = bpy.data.worlds.new("w")
bpy.ops.object.bake(type="AO")
ao = np.array(img2.pixels[:], dtype=np.float32).reshape(SIZE * 4, SIZE * 4, 4)[..., :1]
col *= 0.45 + 0.55 * ao
sm = col.reshape(SIZE, 4, SIZE, 4, 3).mean(axis=(1, 3))
rgb = np.clip(sm, 0, 1) ** (1 / 2.2)
bay = (np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) + 0.5) / 16.0 - 0.5
q = np.floor(np.clip(rgb + np.tile(bay, (SIZE // 4, SIZE // 4))[..., None] / 31.0, 0, 1) * 31 + 0.5) / 31
page = bpy.data.images.new(name, SIZE, SIZE)
o4 = np.ones((SIZE, SIZE, 4), np.float32); o4[..., :3] = q ** 2.2; page.pixels[:] = o4.ravel()
os.makedirs(OUT, exist_ok=True)
page.filepath_raw = os.path.abspath(os.path.join(OUT, name + ".png")); page.file_format = "PNG"; page.save()
tn.image = page; tn.interpolation = "Closest"
nt.links.new(tn.outputs["Color"], nt.nodes["Principled BSDF"].inputs["Base Color"])
bpy.data.objects.remove(src)
for o in list(bpy.data.objects):
    if o != lo: bpy.data.objects.remove(o)
bpy.ops.export_scene.gltf(filepath=os.path.abspath(os.path.join(OUT, name + ".glb")), export_format="GLB", export_image_format="AUTO")
print("PSX", name, "tris", tris0, "->", sum(len(p.vertices) - 2 for p in lo.data.polygons), "page", SIZE)
