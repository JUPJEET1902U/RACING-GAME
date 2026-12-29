"""Coastal limestone modules. Run blender -b -P art/headlands.py."""
from math import sin, cos, tau, copysign
from pathlib import Path
import bpy
import mathutils

ROOT = Path(__file__).resolve().parents[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
stone = bpy.data.materials.new("Calcarenite")
stone.diffuse_color = (.41,.35,.26,1.)
stone.roughness = .83

def signed_power(t,p=.67):
    return copysign(abs(t)**p,t)

def outcrop(variant,lod):
    # Three tilted beds with softened crowns, a fault and eroded seams.
    widths = [(.0,.83),(.25,1.),(.36,.93),(.385,.82),(.4,.96),(.57,.9),
              (.635,.79),(.65,.84),(.78,.83),(.94,.6),(.99,.52),(1.,.28)]
    if lod==1:
        widths = [widths[i] for i in (0,1,3,4,6,8,9,11)]
    if lod==2:
        widths = [widths[i] for i in (0,1,6,9)]
    n=(26,14,8)[lod]
    verts=[]
    faces=[]
    for j,(h,w) in enumerate(widths):
        for i in range(n):
            a=tau*i/n
            ridge = .092*sin(5*a+variant)+.067*cos(7*a+.4*variant-h)
            wind = .055*sin(3*a+h*7+variant)
            fault = .16*min(1.,max(0.,8*(sin(a+variant)-.35)))
            radius = w*(1.+ridge+wind-fault)
            x = radius*signed_power(cos(a))
            y = radius*signed_power(sin(a))
            z = h + (x*.06+y*.11)*(-1 if variant%2 else 1) + .034*sin(3*a+.8*variant)
            verts.append((x*.47+.09*h*cos(variant),y*.47,z))
            if j:
                v=(j-1)*n+i
                nxt=(j-1)*n+(i+1)%n
                faces.append((v,nxt,nxt+n,v+n))
    for ring,flip in [(0,True),(len(widths)-1,False)]:
        v=len(verts)
        verts.append((0,0,1.03 if ring else -.08))
        for i in range(n):
            f=[ring*n+i,ring*n+(i+1)%n,v]
            faces.append(f[::-1] if flip else f)
    name=f"Slab{variant}_{lod}"
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(verts,[],faces)
    mesh.materials.append(stone)
    mesh.validate()
    mesh.update()
    obj=bpy.data.objects.new(name,mesh)
    bpy.context.collection.objects.link(obj)
    obj.location=(variant*2,lod*2,0)
    bpy.context.view_layer.objects.active=obj
    obj.select_set(True)
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.mesh.normals_make_consistent(inside=False)
    bpy.ops.uv.smart_project(angle_limit=1.1,island_margin=.01)
    bpy.ops.mesh.quads_convert_to_tris(quad_method='BEAUTY')
    bpy.ops.object.mode_set(mode='OBJECT')
    bpy.ops.object.shade_smooth_by_angle(angle=1.03)
    obj.select_set(False)

for v in range(3):
    for lod in range(3):
        outcrop(v,lod)
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'art'/'Headlands.blend'),compress=True)
bpy.ops.export_scene.gltf(filepath=str(ROOT/'coast'/'headlands.glb'),export_tangents=True)
