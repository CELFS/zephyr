"""Rebuild the editable bank understory and the two shared MultiMesh sources.
Run in zephyr with Blender 4.5 LTS. Both .blend and .glb are regenerated.
 /Applications/Blender.app/Contents/MacOS/Blender -b -t 2 --factory-startup --python-exit-code 1 -P source-assets/understory/build.py
"""
from math import sin, cos, tau
from pathlib import Path
from random import Random

import bpy
from mathutils import Vector

HERE = Path(__file__).resolve().parent
TARGET = HERE.parents[1] / 'game/prototypes/01_riverbank/integrated/understory.glb'
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version = 0
up = Vector((0, 0, 1))
rng = Random(794)
verts, faces, colors, coords = [], [], [], []


def point(pos, rgb, u=0, v=0):
    verts.append(pos)
    colors.append((*rgb, 1))
    # The foliage shader uses a signed distance to the rib and a base-to-tip weight.
    coords.append((u, 1-v))
    return len(verts)-1


def finish(name):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], faces)
    assert not mesh.validate()
    uv = mesh.uv_layers.new()
    for loop in mesh.loops:
        uv.data[loop.index].uv = coords[loop.vertex_index]
    color = mesh.color_attributes.new(name="Tint", type="FLOAT_COLOR", domain="POINT")
    for dst, src in zip(color.data, colors):
        dst.color = src
    mesh.color_attributes.active_color = color
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    tint = nodes.new('ShaderNodeVertexColor')
    tint.layer_name = "Tint"
    bsdf = nodes.get('Principled BSDF')
    bsdf.inputs['Roughness'].default_value = .87
    mat.node_tree.links.new(tint.outputs['Color'], bsdf.inputs['Base Color'])
    mesh.materials.append(mat)
    bpy.context.collection.objects.link(bpy.data.objects.new(name, mesh))
    verts.clear()
    faces.clear()
    colors.clear()
    coords.clear()


# The low outer fronds unfurl first. Shorter inner stems still point skywards.
for j in range(7):
    axis = Vector((cos(j*2.4), sin(j*2.4), 0))
    side = up.cross(axis)
    arch = rng.uniform(.49,.6)
    reach = .83-j*.065
    green = Vector((.16,.38,.21))
    gold = Vector((.57,.72,.22))
    for k in range(8):
        t = k/7
        pos = axis*(reach*t**1.55) + up*(arch*sin(t*(2.62-.18*j))-.036)
        pos += side*(sin(j+t*3.2)*t*.071)
        tint = green.lerp(gold,t*.81)
        a = point(pos-side*.008, tint, -.1, t)
        b = point(pos+side*.008, tint, .1, t)
        if k:
            faces.append((prev_a, a, b, prev_b))
        prev_a, prev_b = a, b
        if k in (0,7):
            continue
        for sign in (-1,1):
            origin = pos+side*.008*sign
            tip = origin+side*sign*(.165-.101*t)+axis*(.047+.13*t)
            tip += up*(.103-.16*t+.026*sin(j+k*1.4+sign))
            knee = origin.lerp(tip,.53)+up*.026
            near = point(knee-axis*.032, tint*.84, -1, .47)
            vein = point(knee, tint*1.07, 0, .51)
            far = point(knee+axis*.034, tint*.91, 1, .53)
            end = point(tip, tint*1.15, 0, 1)
            start = b if sign>0 else a
            faces.append((start,near,end,vein)[::sign])
            faces.append((start,vein,end,far)[::sign])
finish('Bracken')

# Broken granite benches follow a common bedding plane, with an undercut dark band.
for j in range(4):
    origin = Vector((cos(2.4*j),sin(2.4*j),0))*.48*j
    size = 1-.176*j
    rim = []
    for k in range(8):
        a = tau*k/8+j+rng.uniform(-.12,.12)
        r = size*rng.uniform(.86,1.06)
        rim.append(Vector((1.48*cos(a)*r,1.21*sin(a)*r,0)))
    for layer,(radius,h,tone) in enumerate([(1,-.66,.63),(.94,.66,.88),(.81,.78,.72),(.69,1.29,1)]):
        band=[]
        for k,ray in enumerate(rim):
            edge = ray*radius
            rise = h*size+.17*edge.x+.05*edge.y+.053*sin(2.4*k+j)
            pos = origin+edge+up*rise+Vector((.18,.23,0))*max(0,rise)
            color = Vector((.42,.433,.415))*tone*rng.uniform(.89,1.11)
            if layer==3:
                color = color.lerp(Vector((.39,.478,.21)),max(0,sin(k*.81+j)))
            band.append(point(pos,color,ray.x+rise*.27,ray.y+rise*.47))
        if layer:
            for k in range(8):
                faces.append((last[k-1],last[k],band[k],band[k-1]))
        last=band
    cap = point(origin+Vector((.18,.2,1.52))*size,(.51,.535,.36),.5,.5)
    for k in range(8):
        faces.append((band[k-1],band[k],cap))
finish('Granite')
bpy.ops.wm.save_as_mainfile(filepath=str(HERE / 'understory.blend'), compress=True)
bpy.ops.export_scene.gltf(filepath=str(TARGET), export_format='GLB', export_vertex_color='ACTIVE')
