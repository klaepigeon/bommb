"""The PC build's people, from MakeHuman (MPFB2 in Blender; CC0 base mesh, skins, hair, clothes).

  blender -b --python tools/people_pc/make_people.py -- out=assets/people_pc [names...]

Each person: MakeHuman macros (gender, age, weight, muscle, height), a skin, eyes, eyebrows,
eyelashes, hair, clothes, the game_engine rig, exported as <name>.glb (skinned, textures
embedded). Marta's coral and what grows on people are added in the game, not here.
Needs MPFB installed and the MakeHuman system assets in MPFB's user data (docs/PEOPLE_PC.md)."""
import bpy, sys, os

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = "assets/people_pc"
names = []
for a in argv:
    if a.startswith("out="): OUT = a[4:]
    else: names.append(a)

from bl_ext.user_default.mpfb.services.humanservice import HumanService
from bl_ext.user_default.mpfb.services.locationservice import LocationService

D = LocationService.get_user_data()

def asset(kind, name, ext):
    p = os.path.join(D, kind, name, name + "." + ext)
    return p if os.path.exists(p) else ""

import importlib.util
_sp = importlib.util.spec_from_file_location("specs", os.path.join(os.path.dirname(os.path.abspath(__file__)), "people_specs.py"))
_m = importlib.util.module_from_spec(_sp); _sp.loader.exec_module(_m)
PEOPLE = _m.PEOPLE

def clear():
    bpy.ops.wm.read_factory_settings(use_empty=True)

def make(name, spec):
    clear()
    info = HumanService._create_default_human_info_dict()
    ph = info["phenotype"]
    for k, v in spec["phenotype"].items(): ph[k] = v
    info["rig"] = "game_engine"
    info["skin_mhmat"] = asset("skins", spec["skin"], "mhmat")
    info["skin_material_type"] = "MAKESKIN"
    info["eyes"] = asset("eyes", "high-poly", "mhclo") or os.path.join(D, "eyes", "high-poly", "high-poly.mhclo")
    info["eyebrows"] = asset("eyebrows", spec["eyebrows"], "mhclo")
    info["eyelashes"] = asset("eyelashes", "eyelashes01", "mhclo")
    info["teeth"] = asset("teeth", "teeth_base", "mhclo")
    info["tongue"] = asset("tongue", "tongue01", "mhclo")
    info["hair"] = asset("hair", spec["hair"], "mhclo")
    info["clothes"] = [asset("clothes", c, "mhclo") for c in spec["clothes"] if asset("clothes", c, "mhclo")]
    settings = HumanService.get_default_deserialization_settings()
    settings["subdiv_levels"] = 0
    settings["load_clothes"] = True
    basemesh = HumanService.deserialize_from_dict(info, settings)
    # apply the shape keys (the macros) so the export carries the body, not the sliders
    for ob in list(bpy.data.objects):
        if ob.type == "MESH" and ob.data.shape_keys:
            bpy.context.view_layer.objects.active = ob
            ob.select_set(True)
            bpy.ops.object.shape_key_add(from_mix=True)
            for kb in list(ob.data.shape_keys.key_blocks)[:-1]: ob.shape_key_remove(kb)
            ob.shape_key_remove(ob.data.shape_keys.key_blocks[0])
            ob.select_set(False)
    os.makedirs(OUT, exist_ok=True)
    path = os.path.abspath(os.path.join(OUT, name + ".glb"))
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_apply=True, export_skins=True,
                              export_animations=False, export_image_format="JPEG", export_jpeg_quality=90)
    print("MADE", name, path)

for n, s in PEOPLE.items():
    if names and n not in names: continue
    make(n, s)
