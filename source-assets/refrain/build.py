"""Rebuild the editable folded swift, village instruments and costume meshes.
Run in zephyr with Blender 4.5 LTS. Both .blend and .glb are regenerated.
 /Applications/Blender.app/Contents/MacOS/Blender -b -t 2 --factory-startup --python-exit-code 1 -P source-assets/refrain/build.py
"""
from math import sin, cos, tau, pi
from pathlib import Path
from random import Random

import bpy
from mathutils import Vector

HERE = Path(__file__).resolve().parent
TARGET = HERE.parents[1] / 'game/prototypes/01_riverbank/integrated/refrain.glb'
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version = 0
up = Vector((0, 0, 1))
rng = Random(11981)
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
    for poly in mesh.polygons: poly.use_smooth = name != "Swift"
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


def ray(a):
    return Vector((cos(a),sin(a),0))


def stem(a,b,r,col,end=.65,n=5):
    w=(b-a).normalized()
    u=w.orthogonal().normalized()
    v=w.cross(u)
    rings=[]
    for pos,size in ((a,r),(b,r*end)):
        ring=[]
        for i in range(n):
            angle=i*tau/n
            ring.append(point(pos+size*(u*cos(angle)+v*sin(angle)),col))
        rings.append(ring)
    low,high=rings
    for i in range(n):
        faces.append((low[i-1],low[i],high[i],high[i-1]))
    faces.append(tuple(high))


# Fold along the rib. Each pair of margins twists independently of the spine.
def blade(base,axis,width,rise,drop,colour,tip,sections=5,roundness=.75):
    last=None
    across=up.cross(axis).normalized()
    for j in range(sections+1):
        t=j/sections
        rib=base+axis*t+up*(rise*t-drop*t*t)
        size=width*(.035+sin(pi*t**1.16)**roundness)
        rgb=Vector(colour).lerp(Vector(tip),t)
        row=[]
        for k in (-1,0,1):
            lip=up*(abs(k)*size*.29+k*size*.32*sin(4*t))
            row.append(point(rib+across*size*k+lip,rgb*(.89 if k else 1.08),k,t))
        if last:
            for k in range(2):
                faces.append((last[k],row[k],row[k+1],last[k+1]))
        last=row


oak=(.186,.081,.032)
brass=(.64,.29,.063)
edge=(.96,.64,.19)
bronze=(.054,.196,.159)
rope=(.57,.396,.215)
paper=(.96,.86,.66)


def lathe(center,profile,n=24):
    last=None
    for z,r,c in profile:
        row=[]
        for i in range(n):
            q=ray(i*tau/n)
            row.append(point(center+q*r+up*z,Vector(c)*(.94+.06*sin(i*3.88)),i/n,z))
        if last:
            for i in range(n):
                faces.append((last[i-1],last[i],row[i],row[i-1]))
        last=row


def hoop(c,r,t,col,n=32):
    for i in range(n):
        a=i*tau/n
        b=(i+1)*tau/n
        stem(c+Vector((cos(a),0,sin(a)))*r,c+Vector((cos(b),0,sin(b)))*r,t,col,1,6)


for side in (-1,1):
    base=Vector((1.51*side,0,0))
    lathe(base,[(-.16,.136,oak),(.09,.119,bronze),(.11,.095,brass),(.13,.079,oak),
                (1.55,.069,oak),(1.62,.076,bronze),(1.77,.084,brass),(1.81,.058,oak),
                (1.92,.062,brass),(1.94,.099,edge),(2.01,.063,bronze),(2.15,.004,edge)],12)
    for k in range(7):
        p=base+up*(1.71+k*.018)
        stem(p,p+up*.015,.087,rope,1,12)
    for k in range(5):
        a=side*(1.53-.067*k)
        stem(Vector((a,-.071,1.73)),Vector((a+.033*side,-.071,1.89)),.012,rope,1)
    for y in [-1,1]:
        stem(base+up*.43,base+Vector((0,y*.37,-.11)),.042,oak,1,7)
    for j in range(6):
        t=j/6
        u=(j+1)/6
        stem(Vector((side*t*1.77,0,1.84+.157*t**3)),Vector((side*u*1.77,0,1.84+.157*u**3)),.068,oak,1,10)
    for k in range(11):
        a=Vector((side*(.16+.137*k),0,1.84+.164*(k/11)**3))
        stem(a+up*.057,a+up*.084,.023,brass,.72,6)
        stem(a+up*.075,a+up*(.11+.085*cos(k*.8)),.01,edge,.21,5)
hoop(up*2.05,.201,.016,brass)
hoop(up*2.05,.156,.008,edge)
for j in range(12):
    stem(up*2.05,up*2.05+Vector((sin(tau*j/12),0,cos(tau*j/12)))*.153,.004,edge)
finish('Lintel')

for name,c,drop in [('Tide',bronze,1.41),('Reed',(.47,.118,.046),1.16),('Cloud',(.19,.236,.323),.91)]:
    center=up*(-drop*.51)
    stem(up*.06,center,.009,rope,1)
    lathe(center,[(0,.161,edge),(.019,.159,brass),(.048,.118,c),(.08,.097,c),
                  (.22,.082,c),(.223,.087,edge),(.237,.087,brass),(.249,.082,c),
                  (.33,.054,c),(.349,.02,edge),(.41,.013,brass)],32)
    for j in range(9):
        p=center+ray(tau*j/9)*.094+up*.10
        stem(p,p+up*.09,.009,brass,.18)
    stem(center,up*(-drop),.006,brass)
    hoop(center-up*.177,.111,.012,edge)
    lathe(center, [(-.211,.008,edge),(-.182,.046,brass),(-.143,.012,edge)],12)
    last=None
    for j in range(12):
        t=j/11
        w=.067+.012*sin(t*pi)
        row=[]
        for side in [-1,1]:
            p=center-up*(.28+drop*.27*t)+Vector((w*side,.03*sin(6*t+side*.6),.017*t*side))
            row.append(point(p,edge if j in (1,9) else c,side,t))
        if last: faces.append((*last,*row[::-1]))
        last=row
    finish(name)

# Each folded wing has a pleated leading edge, two swept primaries and a gold seam.
for side in [-1,1]:
    pts=[(0,.32,.035),(.073,.115,.061),(.55,.238,.135),(.441,.0,.014),(.19,-.136,.012),(.059,-.108,.043),(0,-.19,.022),(.18,-.434,-.03),(0,.056,-.079),(.118,.128,.008),(.475,.11,.113)]
    pts=[Vector((x*side,y,z)) for x,y,z in pts]
    for face,c in [((0,1,8),brass),((1,5,8),paper),((5,6,8),bronze),((1,2,10),paper),((10,3,9),edge),((1,10,9),brass),((9,3,4),paper),((1,9,5),paper),((5,9,4),bronze),((5,4,7),edge),((6,5,7),paper),((0,6,1),paper),((1,6,5),paper)]:
        faces.append(tuple(point(pts[i],c) for i in (face if side>0 else face[::-1])))
finish('Swift')

# Shaped shoulder mantles, a woven back panel, brass seam and individual tassels.
for name,c,fall in [('Madder',(.37,.046,.028),.41),('Oilskin',(.45,.248,.048),.58),('Indigo',(.038,.098,.177),.74)]:
    prev=None
    for j in range(19):
        v=j/18
        row=[]
        for i in range(35):
            a=-2.48+4.96*i/34
            r=sin(min(1,v*4)*pi*.5)
            folds=.017*cos(14*a+v)*v
            extent=(.53+.47*cos(a*.77))*fall
            q=Vector((sin(a)*(.104+.168*r+folds),-cos(a)*(.104+.108*r+folds)-.068*v,
                      .472-.112*r-v*extent+.027*sin(a*6)*v))
            shade=.75+.19*cos(14*a+v)+.07*sin(67*a)
            dye=Vector(edge if j in (2,16) or i in (1,33) else c)*shade
            row.append(point(q,dye,i/34,v))
            if j==18 and i%2==0: stem(q,q-up*.053,.007,rope,.61)
        if prev:
            for k in range(34):
                faces.append((prev[k],prev[k+1],row[k+1],row[k]))
        prev=row
    finish(name)

bpy.ops.wm.save_as_mainfile(filepath=str(HERE / 'refrain.blend'),compress=True)
bpy.ops.export_scene.gltf(filepath=str(TARGET),export_format='GLB',export_vertex_color='ACTIVE')
