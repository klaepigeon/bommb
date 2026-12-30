"""Builds the DEAD RAT (MEAT PARTY's prize) in Blender and exports it as glTF.
blender -b -P tools_mp/make_dead_rat.py -- <out.glb>"""
import bpy, sys, math
out = sys.argv[sys.argv.index('--') + 1]
bpy.ops.wm.read_factory_settings(use_empty=True)

def mat(name, col, rough=0.8, metal=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value = (*col, 1)
    b.inputs['Roughness'].default_value = rough
    b.inputs['Metallic'].default_value = metal
    return m
FUR = mat('fur', (0.32, 0.27, 0.24), 0.95)
BELLY = mat('belly', (0.55, 0.47, 0.42), 0.9)
PINK = mat('pink', (0.85, 0.48, 0.5), 0.6)
INK = mat('ink', (0.02, 0.01, 0.01), 0.5)
BLOOD = mat('blood', (0.35, 0.01, 0.02), 0.15)

def obj(m, mat_, loc, scale=(1, 1, 1), rot=(0, 0, 0), smooth=True):
    o = bpy.context.active_object
    o.location = loc
    o.scale = scale
    o.rotation_euler = rot
    o.data.materials.append(mat_)
    if smooth:
        bpy.ops.object.shade_smooth()
    return o

# the body, on its back (belly up: +Z), head toward -Y
bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=10, radius=1)
obj(None, FUR, (0, 0, 0.32), (0.32, 0.5, 0.3))
bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=10, radius=1)
obj(None, BELLY, (0, 0.02, 0.45), (0.24, 0.4, 0.18))
# head
bpy.ops.mesh.primitive_uv_sphere_add(segments=14, ring_count=8, radius=1)
obj(None, FUR, (0, -0.55, 0.3), (0.2, 0.3, 0.2))
bpy.ops.mesh.primitive_cone_add(vertices=12, radius1=0.15, depth=0.3)
obj(None, FUR, (0, -0.85, 0.3), (1, 1, 1), (math.radians(90), 0, 0))
bpy.ops.mesh.primitive_uv_sphere_add(segments=8, ring_count=6, radius=0.05)
obj(None, PINK, (0, -1.0, 0.3))
# ears
for x in (-0.15, 0.15):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=10, ring_count=6, radius=1)
    obj(None, PINK, (x, -0.45, 0.48), (0.1, 0.03, 0.1), (math.radians(20), 0, 0))
# X eyes
for x in (-0.09, 0.09):
    for a in (45, -45):
        bpy.ops.mesh.primitive_cube_add(size=1)
        obj(None, INK, (x, -0.72, 0.44), (0.012, 0.075, 0.012), (0, 0, math.radians(a)), False)
# legs in the air
for x, y in ((-0.2, -0.25), (0.2, -0.25), (-0.2, 0.25), (0.2, 0.25)):
    bpy.ops.mesh.primitive_cylinder_add(vertices=8, radius=0.045, depth=0.35)
    obj(None, PINK, (x * 1.05, y, 0.62), (1, 1, 1), (math.radians(12 * (1 if y > 0 else -1)), math.radians(15 * (1 if x > 0 else -1)), 0))
    bpy.ops.mesh.primitive_uv_sphere_add(segments=8, ring_count=6, radius=0.06)
    obj(None, PINK, (x * 1.25, y * 1.12, 0.8))
# the tail: a curve, made a mesh
bpy.ops.curve.primitive_bezier_curve_add()
c = bpy.context.active_object
c.data.bevel_depth = 0.03
c.data.bevel_resolution = 2
pts = c.data.splines[0].bezier_points
pts[0].co = (0, 0.45, 0.25); pts[0].handle_left = (0, 0.3, 0.25); pts[0].handle_right = (0.1, 0.7, 0.2)
pts[1].co = (0.35, 1.0, 0.08); pts[1].handle_left = (0.15, 0.9, 0.1); pts[1].handle_right = (0.5, 1.1, 0.06)
c.data.materials.append(PINK)
bpy.ops.object.convert(target='MESH')
# the puddle
bpy.ops.mesh.primitive_cylinder_add(vertices=20, radius=0.55, depth=0.02)
obj(None, BLOOD, (0.05, -0.2, 0.01), (1.0, 1.25, 1), (0, 0, 0), False)
# the whole rat at board scale, origin at the floor
for o in bpy.context.scene.objects:
    o.select_set(True)
bpy.context.view_layer.objects.active = bpy.context.scene.objects[0]
bpy.ops.object.join()
r = bpy.context.active_object
r.name = 'DeadRat'
r.scale = (0.42, 0.42, 0.42)
bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
bpy.ops.export_scene.gltf(filepath=out, export_format='GLB', export_yup=True)
print('RAT OK', out)
