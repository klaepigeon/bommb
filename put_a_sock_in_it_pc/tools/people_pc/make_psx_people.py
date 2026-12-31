"""The PC build's people at PlayStation budgets (docs/PEOPLE_PC.md).

  blender -b --python tools/people_pc/make_psx_people.py -- out=assets/people_psx [size=128] [names...]

The way a 1997 artist made a character for RE or Silent Hill: a body of about 1,400 triangles
(MakeHuman's CC0 proxy741: 741 vertices, 730 quads), skinned to a small rig, wearing one small
texture page with the clothes, the face, the eyes and the hair painted into it. Here the
painting is a bake: the full-detail MakeHuman person (people from make_people.py: skin, eyes,
brows, hair, clothes) is projected onto the proxy's UVs with Cycles, then cut to 15-bit colour.
The game samples it unfiltered on shaders/ps1.gdshader (vertex snap, affine warp)."""
import bpy, sys, os
import numpy as np

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = "assets/people_psx"; SIZE = 128
names = []
for a in argv:
    if a.startswith("out="): OUT = a[4:]
    elif a.startswith("size="): SIZE = int(a[5:])
    else: names.append(a)
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import importlib.util
spec_ = importlib.util.spec_from_file_location("mp", os.path.join(os.path.dirname(os.path.abspath(__file__)), "people_specs.py"))
mp = importlib.util.module_from_spec(spec_); spec_.loader.exec_module(mp)

from bl_ext.user_default.mpfb.services.humanservice import HumanService
from bl_ext.user_default.mpfb.services.locationservice import LocationService
D = LocationService.get_user_data()

def asset(kind, name, ext):
    p = os.path.join(D, kind, name, name + "." + ext)
    return p if os.path.exists(p) else ""

def info_for(spec, proxy):
    info = HumanService._create_default_human_info_dict()
    for k, v in spec["phenotype"].items(): info["phenotype"][k] = v
    info["skin_mhmat"] = asset("skins", spec["skin"], "mhmat")
    info["skin_material_type"] = "MAKESKIN"
    if proxy:
        info["rig"] = "game_engine"
        info["proxy"] = os.path.join(D, "proxymeshes", "proxy741", "proxy741.proxy")
    else:
        info["eyes"] = asset("eyes", "high-poly", "mhclo")
        info["eyebrows"] = asset("eyebrows", spec["eyebrows"], "mhclo")
        info["eyelashes"] = asset("eyelashes", "eyelashes01", "mhclo")
        info["hair"] = asset("hair", spec["hair"], "mhclo")
        info["clothes"] = [asset("clothes", c, "mhclo") for c in spec["clothes"] if asset("clothes", c, "mhclo")]
    return info

def bake_shapes(ob):
    if not ob.data.shape_keys: return
    bpy.context.view_layer.objects.active = ob
    ob.shape_key_add(name="mix", from_mix=True)
    for kb in list(ob.data.shape_keys.key_blocks)[:-1]: ob.shape_key_remove(kb)
    ob.shape_key_remove(ob.data.shape_keys.key_blocks[0])

def make(name, spec):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    st = HumanService.get_default_deserialization_settings()
    st["subdiv_levels"] = 0; st["load_clothes"] = True
    hi_base = HumanService.deserialize_from_dict(info_for(spec, False), st)
    hi = [o for o in bpy.data.objects if o.type == "MESH"]
    for o in hi: bake_shapes(o)
    # the low body, in the same place
    lo_base = HumanService.deserialize_from_dict(info_for(spec, True), st)
    lo_objs = [o for o in bpy.data.objects if o.type == "MESH" and o not in hi]
    proxy = [o for o in lo_objs if "proxy741" in o.name.lower()]
    proxy = proxy[0] if proxy else None
    assert proxy, [o.name for o in lo_objs]
    for o in lo_objs: bake_shapes(o)
    # apply the proxy's mask modifiers etc., keep the armature
    for m in list(proxy.modifiers):
        if m.type != "ARMATURE":
            bpy.context.view_layer.objects.active = proxy
            bpy.ops.object.modifier_apply(modifier=m.name)
    lo_base.hide_render = True; lo_base.hide_set(True)
    for o in hi:
        if o == hi_base:
            # the bare body under the clothes: keep it (it shows at the neck, hands, face)
            pass
    # Cycles diffuse-colour bake, selected (hi) to active (proxy)
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"; sc.cycles.device = "CPU"; sc.cycles.samples = 4
    img = bpy.data.images.new(name + "_page", SIZE * 4, SIZE * 4)
    mat = bpy.data.materials.new(name + "_psx"); mat.use_nodes = True
    nt = mat.node_tree
    tn = nt.nodes.new("ShaderNodeTexImage"); tn.image = img
    nt.nodes.active = tn
    proxy.data.materials.clear(); proxy.data.materials.append(mat)
    bpy.ops.object.select_all(action="DESELECT")
    for o in hi: o.select_set(True)
    proxy.select_set(True); bpy.context.view_layer.objects.active = proxy
    bk = sc.render.bake
    bk.use_selected_to_active = True; bk.cage_extrusion = 0.03; bk.max_ray_distance = 0.1
    bk.use_pass_direct = False; bk.use_pass_indirect = False; bk.use_pass_color = True
    bk.margin = 4
    hair = [o for o in hi if spec["hair"] in o.name.lower()]
    body = [o for o in hi if o not in hair]

    def bake_from(objs, kind, image):
        tn.image = image
        bpy.ops.object.select_all(action="DESELECT")
        for o in objs: o.select_set(True)
        for o in hi: o.hide_render = o not in objs
        proxy.select_set(True); bpy.context.view_layer.objects.active = proxy
        bpy.ops.object.bake(type=kind)
        return np.array(image.pixels[:], dtype=np.float32).reshape(SIZE * 4, SIZE * 4, 4)

    # pass 1: skin, eyes, brows, clothes. pass 2: the hair's colour. pass 3: the hair's coverage
    px = bake_from(body, "DIFFUSE", img)
    if hair:
        himg = bpy.data.images.new(name + "_hair", SIZE * 4, SIZE * 4)
        hc = bake_from(hair, "DIFFUSE", himg)
        for m in hair[0].data.materials:
            ht = m.node_tree; out = [n for n in ht.nodes if n.type == "OUTPUT_MATERIAL"][0]
            bs = [n for n in ht.nodes if n.type == "BSDF_PRINCIPLED"]
            src = bs[0].inputs["Alpha"].links[0].from_socket if bs and bs[0].inputs["Alpha"].links else None
            em = ht.nodes.new("ShaderNodeEmission")
            if src: ht.links.new(src, em.inputs["Color"])
            ht.links.new(em.outputs["Emission"], out.inputs["Surface"])
        aimg = bpy.data.images.new(name + "_hair_a", SIZE * 4, SIZE * 4)
        ha = bake_from(hair, "EMIT", aimg)[..., :1]
        if os.environ.get("PSX_DEBUG"): np.save(os.environ["PSX_DEBUG"] + "/" + name + "_hc.npy", hc); np.save(os.environ["PSX_DEBUG"] + "/" + name + "_ha.npy", ha)
        ha = np.clip((ha - 0.45) * 4.0, 0, 1)   # hard-edged hanks, the way they were painted (soft edges smear dark over the face)
        px[..., :3] = px[..., :3] * (1 - ha) + hc[..., :3] * ha
    # down to a PlayStation page: SIZE px, 15-bit colour, ordered dither
    sm = px.reshape(SIZE, 4, SIZE, 4, 4).mean(axis=(1, 3))
    rgb = np.clip(sm[..., :3], 0, 1) ** (1 / 2.2)
    bay = (np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) + 0.5) / 16.0 - 0.5
    d = np.tile(bay, (SIZE // 4, SIZE // 4))[..., None]
    q = np.floor(np.clip(rgb + d / 31.0, 0, 1) * 31 + 0.5) / 31
    q = q ** 2.2
    page = bpy.data.images.new(name + "_psx", SIZE, SIZE)
    out = np.ones((SIZE, SIZE, 4), np.float32); out[..., :3] = q
    page.pixels[:] = out.ravel()
    os.makedirs(OUT, exist_ok=True)
    page.filepath_raw = os.path.abspath(os.path.join(OUT, name + ".png")); page.file_format = "PNG"; page.save()
    tn.image = page
    tn.interpolation = "Closest"
    bsdf = nt.nodes.get("Principled BSDF")
    nt.links.new(tn.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 1.0
    # keep only the proxy and its rig
    for o in list(bpy.data.objects):
        if o not in (proxy, lo_base) and o.type == "MESH": bpy.data.objects.remove(o)
    rig = proxy.find_armature() or proxy.parent
    for o in list(bpy.data.objects):
        if o not in (proxy, rig): bpy.data.objects.remove(o)
    tris = sum(len(p.vertices) - 2 for p in proxy.data.polygons)
    path = os.path.abspath(os.path.join(OUT, name + ".glb"))
    bpy.ops.object.select_all(action="DESELECT")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_skins=True, export_animations=False,
                              export_image_format="AUTO")
    print("MADE", name, "tris", tris, "bones", len(rig.data.bones) if rig else 0, path)

for n, s in mp.PEOPLE.items():
    if names and n not in names: continue
    make(n, s)
