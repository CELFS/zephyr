"""Build the valley's timber roof trim and louvred gable vents.
Run from zephyr with Blender 4.5 LTS. Replaces roof.blend and roof.glb.
 /Applications/Blender.app/Contents/MacOS/Blender -b -t 2 --factory-startup --python-exit-code 1 -P source-assets/roofs/build.py
"""
from math import cos, sin, tau
from pathlib import Path

import bpy
from mathutils import Vector

here = Path(__file__).resolve().parent
target = here.parents[1] / 'game/prototypes/01_riverbank/integrated/roof.glb'
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version = 0
vertices, faces, colours, coords = [], [], [], []
oak, honey, dark, iron = '74412d', 'c08549', '513326', '2f4145'


def face(points, tint, tone=1):
    i = len(vertices)
    faces.append(tuple(range(i, i+len(points))))
    u = (points[1]-points[0]).normalized()
    v = (points[-1]-points[0]).normalized()
    for p in points:
        vertices.append((p.x/2.4, -p.z, p.y))
        coords.append((p.dot(u), p.dot(v)))
        colours.append((*[c*tone/255 for c in bytes.fromhex(tint)], 1))


def beam(start, end, width, depth, tint):
    a, b = Vector(start), Vector(end)
    axis = (b-a).normalized()
    u = axis.cross(Vector((0, 1, 0)) if abs(axis.x) > .9 else Vector((1, 0, 0))).normalized()
    v = axis.cross(u)
    ring = [u*(x*width*.5)+v*(y*depth*.5) for x,y in [(-1,-1),(1,-1),(1,1),(-1,1)]]
    for j, tip in enumerate(ring):
        prev = ring[j-1]
        face([a+prev, a+tip, b+tip, b+prev], tint, [.85,.95,1,.91][j])
    face([a+r for r in reversed(ring)], tint, .76)
    face([b+r for r in ring], tint, .81)


for side in (-1,1):
    # A shallow framed vent on the plaster gable, inside the roof overhang.
    x = 2.41*side
    def vent(r,j,d):
        return Vector((x+side*d, .68+r*cos(j*tau/16), r*sin(j*tau/16)))

    for j in range(16):
        face([vent(.37,j,-.01),vent(.37,j+1,-.01),vent(.37,j+1,.032),vent(.37,j,.032)][::side], oak)
        face([vent(.37,j,.032),vent(.37,j+1,.032),vent(.297,j+1,.032),vent(.297,j,.032)][::side], honey, .87+.1*(j%2))
        face([vent(.297,j,.032),vent(.297,j+1,.032),vent(.297,j+1,.005),vent(.297,j,.005)][::side], dark)
    face([vent(.3,j,.005) for j in range(16)][::side], iron)
    for k in range(-2,3):
        length = (.29**2-(k*.105)**2)**.5
        beam((x+side*.024,.68+k*.105,-length),(x+side*.024,.68+k*.105,length),.032,.048,oak)
    for end in (-1,1):
        beam((x+side*.30,1.8,0),(x+side*.30,-.17,end*2.51),.154,.1,dark)
        beam((x+side*.35,1.83,0),(x+side*.35,-.14,end*2.51),.046,.028,honey)
        beam((x,.04,end*1.64),(x,.89,end*.46),.097,.09,oak)
        beam((x,.91,end*.46),(x,.045,end*.46),.072,.088,oak)
    beam((x,.04,-2.14),(x,.04,2.14),.138,.116,oak)
    beam((-2.71,1.86,side*.07),(2.71,1.86,side*.07),.18,.069,honey)
    beam((-2.69,-.195,side*2.43),(2.69,-.195,side*2.43),.084,.107,dark)
    for j in range(-3,4):
        a=j*.69
        beam((a,-.48,2.12*side),(a,-.19,2.427*side),.077,.095,oak)

mesh = bpy.data.meshes.new('Carpentry')
mesh.from_pydata(vertices, [], faces)
assert not mesh.validate()
uv = mesh.uv_layers.new()
for item, loop in zip(uv.data, mesh.loops):
    item.uv = coords[loop.vertex_index]
attr = mesh.color_attributes.new(name='Colour', type='FLOAT_COLOR', domain='POINT')
for item, colour in zip(attr.data, colours):
    item.color = colour
mesh.color_attributes.active_color = attr
mat = bpy.data.materials.new('Oak')
mat.use_nodes = True
nodes = mat.node_tree.nodes
tint = nodes.new('ShaderNodeVertexColor')
tint.layer_name = 'Colour'
shader = nodes.get('Principled BSDF')
mat.node_tree.links.new(tint.outputs['Color'], shader.inputs['Base Color'])
shader.inputs['Roughness'].default_value = .79
mesh.materials.append(mat)
bpy.context.collection.objects.link(bpy.data.objects.new('Carpentry', mesh))
bpy.ops.wm.save_as_mainfile(filepath=str(here/'roof.blend'), compress=True)
bpy.ops.export_scene.gltf(filepath=str(target), export_format='GLB', export_vertex_color='ACTIVE')
