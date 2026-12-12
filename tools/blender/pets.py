"""Cute pet-sim pet meshes in Blender. Run: python tools/blender/pets.py <pet> <outdir>   (needs `pip install bpy`)
Builds a pet from smooth glossy primitives, renders a preview PNG and exports OBJ+texture-baked FBX for MeshParts."""
import bpy, sys, math, os
from mathutils import Vector

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)

def mat(name, col, rough=0.35, emit=0.0, coat=0.5):
    m = bpy.data.materials.new(name); m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*col, 1)
    b.inputs["Roughness"].default_value = rough
    for k in ("Coat Weight",):
        if k in b.inputs: b.inputs[k].default_value = coat
    if emit:
        b.inputs["Emission Color"].default_value = (*col, 1); b.inputs["Emission Strength"].default_value = emit
    return m

def sphere(name, loc, scale, m, seg=48):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=seg//2, location=loc)
    o = bpy.context.object; o.name = name; o.scale = scale
    bpy.ops.object.shade_smooth(); o.data.materials.append(m); return o

def cone(name, loc, r, h, m, rot=(0,0,0)):
    bpy.ops.mesh.primitive_cone_add(radius1=r, radius2=0.0, depth=h, location=loc, rotation=rot, vertices=32)
    o = bpy.context.object; o.name = name; bpy.ops.object.shade_smooth(); o.data.materials.append(m); return o

def face(y, z, eyeScale=1.0, m_eye=None, m_pupil=None, m_mouth=None, cheeks=None):
    m_cheek_t = cheeks
    for sx in (-1, 1):
        sphere("eye", (sx*0.26, y, z), (0.2*eyeScale, 0.08, 0.26*eyeScale), m_eye)
        sphere("pupil", (sx*0.26, y-0.05, z-0.02), (0.11*eyeScale, 0.05, 0.16*eyeScale), m_pupil)
        sphere("shine", (sx*0.26+0.04, y-0.09, z+0.06), (0.04, 0.02, 0.05), m_eye)
        if cheeks: sphere("cheek", (sx*0.42, y+0.02, z-0.2), (0.12, 0.04, 0.08), cheeks)
    sphere("mouth", (0, y-0.2, z-0.22), (0.13, 0.05, 0.08), m_mouth)
    sphere("tongue", (0, y-0.24, z-0.25), (0.07, 0.03, 0.035), m_cheek_t)

def poop():
    brown = mat("poop", (0.22, 0.09, 0.03), 0.25, coat=0.9)
    hi = mat("poop2", (0.30, 0.13, 0.05), 0.25, coat=0.9)
    white = mat("eye", (1, 1, 1), 0.2); black = mat("pupil", (0.02, 0.02, 0.03), 0.1)
    mouth = mat("mouth", (0.15, 0.03, 0.03), 0.4); pink = mat("cheek", (1, 0.45, 0.5), 0.5)
    sphere("base", (0, 0, 0.42), (0.8, 0.8, 0.46), brown)
    sphere("mid", (0, 0, 0.92), (0.58, 0.58, 0.36), hi)
    sphere("top", (0, 0, 1.3), (0.38, 0.38, 0.28), brown)
    cone("tip", (0.04, 0, 1.68), 0.2, 0.42, hi, (0, math.radians(8), 0))
    face(-0.50, 0.85, 1.0, white, black, mouth, pink)
    for i,(x,z,s) in enumerate([(0.5,1.1,0.07),(-0.55,0.55,0.06)]):
        pass
    return "poop_emoji"

BUILD = {"poop": poop}

def scene_setup():
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"; sc.cycles.samples = 40; sc.cycles.device = "CPU"
    sc.render.resolution_x = sc.render.resolution_y = 640
    sc.render.film_transparent = False; sc.view_settings.view_transform = "Standard"
    w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True
    bg = w.node_tree.nodes["Background"]; bg.inputs[0].default_value = (0.75, 0.88, 1.0, 1); bg.inputs[1].default_value = 1.0
    bpy.ops.object.light_add(type="AREA", location=(-2, -4, 4)); l = bpy.context.object; l.data.energy = 600; l.data.size = 4
    bpy.ops.object.light_add(type="AREA", location=(3, -2, 2)); l = bpy.context.object; l.data.energy = 200; l.data.size = 3
    bpy.ops.mesh.primitive_plane_add(size=20); p = bpy.context.object; p.data.materials.append(mat("floor", (0.9, 0.85, 0.7), 0.8, coat=0))
    bpy.ops.object.camera_add(location=(0, -4.6, 1.5), rotation=(math.radians(82), 0, 0)); sc.camera = bpy.context.object

def main():
    pet, out = sys.argv[-2], sys.argv[-1]
    os.makedirs(out, exist_ok=True); reset()
    name = BUILD[pet]()
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    for o in meshes: o.select_set(True)
    bpy.ops.export_scene.fbx(filepath=os.path.join(out, name + ".fbx"), use_selection=True, global_scale=1.0)
    scene_setup()
    bpy.context.scene.render.filepath = os.path.join(out, name + ".png")
    bpy.ops.render.render(write_still=True)
main()
