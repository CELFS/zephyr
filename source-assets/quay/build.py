"""Rebuild the riverside station's editable roof and shutters and export the game GLB.
Run from zephyr with Blender 4.5 LTS. Regeneration replaces the model, GLB and packed material maps.
 /Applications/Blender.app/Contents/MacOS/Blender -b -t 2 --factory-startup --python-exit-code 1 -P source-assets/quay/build.py
"""
from math import cos, sin, pi
from pathlib import Path
from random import Random

import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree
import numpy as np

HERE = Path(__file__).resolve().parent
TARGET = HERE.parents[1] / "game/prototypes/01_riverbank/integrated/quay.glb"
rng = Random(72)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version = 0


def relief_maps():
    # Periodic fibres and mineral pores. RG store tangent slopes, B roughness, A reflectance.
    size = 512
    y, x = np.mgrid[:size,:size] / size
    noise = np.random.default_rng(72)
    def field(w, h):
        grid = noise.normal(size=(h,w))
        a, b = (x*w).astype(int), (y*h).astype(int)
        f, g = x*w-a, y*h-b
        f, g = f*f*(3-2*f), g*g*(3-2*g)
        lower = grid[b,a]*(1-f)+grid[b,(a+1)%w]*f
        upper = grid[(b+1)%h,a]*(1-f)+grid[(b+1)%h,(a+1)%w]*f
        return lower*(1-g)+upper*g
    grit = field(256,256)
    pores = field(40,40)*.5+field(96,96)*.35+grit*.26
    rings = y*27 + field(4,6)*.45 + field(7,20)*.12
    knots = np.zeros_like(x)
    for u,v in [(.28,.31),(.73,.79)]:
        r = np.hypot((x-u)*8,(y-v)*23)
        knots += np.exp(-r*r)*(.6+.4*np.cos(16*r))
        rings += (y-v)*51*np.exp(-r*r*.38)
    oak = .36*np.sin(2*pi*rings)+field(8,175)*.45+grit*.09-1.75*knots
    for name, height in [('oak',oak),('slate',pores)]:
        dx,dy = [np.roll(height,1,i)-np.roll(height,-1,i) for i in (1,0)]
        pixels = np.stack((.5+.19*dx,.5-.19*dy,.76+.12*height,.63+.22*height),axis=-1)
        image = bpy.data.images.new(name,size,size,alpha=True)
        image.colorspace_settings.name = 'Non-Color'
        image.alpha_mode = 'CHANNEL_PACKED'
        image.pixels.foreach_set(np.clip(pixels,.04,.96).astype('f').ravel())
        image.filepath_raw = str(TARGET.with_name(name+"_relief.png"))
        image.file_format = 'PNG'
        image.save()
        bpy.data.images.remove(image)


def bake(mesh, tree):
    # Project along the longest edge of each board. Bake short-range occlusion into the tint.
    uv = mesh.uv_layers.new(name='Grain')
    attr = mesh.color_attributes['Tint']
    points = mesh.vertices
    for face in mesh.polygons:
        n = face.normal
        edges = [points[i].co-points[j].co for i,j in face.edge_keys]
        along = max(edges,key=lambda e:e.length_squared).normalized()
        across = n.cross(along)
        rays = [(n*.65+along*cos(i*pi/4)+across*sin(i*pi/4)).normalized() for i in range(8)]
        for k in face.loop_indices:
            i = mesh.loops[k].vertex_index
            p = points[i].co
            uv.data[k].uv = (p.dot(along)*.58,p.dot(across)*1.23)
            source = p.lerp(face.center,.06)+n*.004
            shade = 0.
            for ray in rays:
                distance = tree.ray_cast(source,ray,.36)[3]
                if distance is not None:
                    shade += (1-distance/.36)*.061
            colour = attr.data[i].color
            attr.data[i].color = (*(c*(1-shade) for c in colour[:3]),1.)


class Finish:
    def __init__(self, name):
        self.name = name
        self.vertices, self.faces, self.colours = [], [], []

    def face(self, points, colour, light=1):
        start = len(self.vertices)
        # Author in station coordinates. Blender Z is up and Godot +Z faces the quay.
        self.vertices.extend((x, -z, y) for x, y, z in points)
        self.faces.append(tuple(range(start, len(self.vertices))))
        rgb = tuple(min(1, c * light / 255) for c in bytes.fromhex(colour))
        self.colours.extend([(*rgb, 1)] * len(points))

    def beam(self, a, b, width, depth, colour):
        a, b = Vector(a), Vector(b)
        axis = (b - a).normalized()
        u = axis.cross(Vector((1, 0, 0)) if abs(axis.x) < .9 else Vector((0, 1, 0))).normalized()
        v = axis.cross(u)
        ring = [u * (i * width / 2) + v * (j * depth / 2)
                for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        for j, r in enumerate(ring):
            q = ring[j - 1]
            self.face([a+q, a+r, b+r, b+q], colour)
        self.face([a+p for p in reversed(ring)], colour, .82)
        self.face([b+p for p in ring], colour, .92)

    def finish(self, tree):
        mesh = bpy.data.meshes.new(self.name)
        mesh.from_pydata(self.vertices, [], self.faces)
        assert not mesh.validate()
        attr = mesh.color_attributes.new(name="Tint", type="FLOAT_COLOR", domain="POINT")
        for dst, src in zip(attr.data, self.colours):
            dst.color = src
        mesh.color_attributes.active_color = attr
        bake(mesh, tree)
        mat = bpy.data.materials.new(self.name)
        mat.use_nodes = True
        nodes = mat.node_tree.nodes
        tint = nodes.new('ShaderNodeVertexColor')
        tint.layer_name = "Tint"
        shader = nodes.get('Principled BSDF')
        shader.inputs['Roughness'].default_value = .85
        mat.node_tree.links.new(tint.outputs['Color'], shader.inputs['Base Color'])
        mesh.materials.append(mat)
        bpy.context.collection.objects.link(bpy.data.objects.new(self.name, mesh))


slate, oak = Finish("Slate"), Finish("Oak")
peak, drop, run = 3.85, 1.19, 2.2
for side in (-1, 1):
    # Overlapping courses with a turned water channel and a dark exposed lip.
    for row in range(12):
        for col in range(15):
            x = (col - 7.5) * .4
            z = (row + 1) / 12 + rng.uniform(-.003, .003)
            colour = rng.choice(["4d6067", "475961", "536268", "48535a", "52656c"])
            last = None
            for offset, height in [(0,.064), (.055,.021), (.30,.016), (.36,.053), (.40,.064)]:
                a = (x+offset, peak-drop*row/12+height, side*run*row/12)
                b = (x+offset, peak-drop*z+height+.019, side*run*z)
                c = (b[0], b[1]-.04, b[2])
                if last:
                    l, m, n = last
                    top, edge = [l,m,b,a], [m,n,c,b]
                    slate.face(top[::side], colour)
                    slate.face(edge[::side], colour, .66)
                last = a,b,c
    # Close the gap above the old gable without moving the walkable roof.
    oak.face([(side*2.58,2.65,-1.8),(side*2.58,2.65,1.8),
              (side*2.58,3.81,0)][::-side], "654332")
    # Weatherboards, slatted shutters and triangular braces on both gables.
    x = side * 2.67
    oak.beam((x, .79, 0), (x, 2.21, 0), 1.59, .08, "392d27")
    for y in (.82, 2.2):
        oak.beam((x+side*.08,y,-.88),(x+side*.08,y,.88),.24,.094,"c29259")
    for half in (-1, 1):
        for j in range(10):
            y = .91 + .13*j
            oak.beam((x+side*.07, y, half*.07), (x+side*.07, y, half*.69),
                     .083, .116, rng.choice(["45645c","476b62","57756a"]))
        for z in (.045, .72):
            oak.beam((x+side*.102,.81,half*z),(x+side*.102,2.2,half*z),.082,.106,"774830")
        oak.beam((x,2.67,half*1.5),(x,3.51,0),.104,.106,"794832")
        for j in range(1,4):
            oak.beam((x,2.7,half*j*.35),(x,3.51-j*.196,half*j*.35),.062,.071,"905b37")
        for y in (1.03,1.99):
            oak.beam((x+side*.162,y,half*.39),(x+side*.162,y,half*.77),.026,.058,"364343")
            oak.beam((x+side*.162,y-.064,half*.74),(x+side*.162,y+.064,half*.74),.044,.038,"b5884c")
        oak.beam((side*2.95,2.595,half*2.23),(side*2.95,3.825,0),.14,.13,"70412a")
    oak.beam((x,2.63,0),(x,3.55,0),.12,.1,"603622")


for end in (-1, 1):
    oak.beam((-2.96,2.59,end*2.15),(2.96,2.59,end*2.15),.094,.135,"613b2a")
    for k in range(11):
        at = (k-5)*.53
        oak.beam((at,2.81,end*1.69),(at,2.575,end*2.19),.108,.12,"583726")


def arch(u, t, radius):
    return (u,peak+radius*sin(t),radius*cos(t))


for j in range(15):
    x = (j-7.5)*.4
    for k in range(8):
        a, b = k*pi/8, (k+1)*pi/8
        slate.face([arch(x,a,.145),arch(x+.41,a,.128),arch(x+.41,b,.128),arch(x,b,.145)],"395563")
    if j in (0,14):
        end = x if j==0 else x+.41
        slate.face([arch(end,k*pi/8,.145 if j==0 else .128) for k in range(9)][::1 if j==0 else -1],"354959")

relief_maps()
tree = BVHTree.FromPolygons(oak.vertices+slate.vertices, oak.faces+[
    tuple(i+len(oak.vertices) for i in face) for face in slate.faces])
for finish in (oak, slate):
    finish.finish(tree)
bpy.ops.wm.save_as_mainfile(filepath=str(HERE / "quay.blend"), compress=True)
bpy.ops.export_scene.gltf(filepath=str(TARGET), export_format='GLB', export_vertex_color='ACTIVE')
