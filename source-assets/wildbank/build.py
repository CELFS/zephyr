"""Rebuild the editable river meadow, insect and willow meshes.
Run in zephyr with Blender 4.5 LTS. Both .blend and .glb are regenerated.
 /Applications/Blender.app/Contents/MacOS/Blender -b -t 2 --factory-startup --python-exit-code 1 -P source-assets/wildbank/build.py
"""
from math import sin, cos, tau, pi
from pathlib import Path
from random import Random

import bpy
from mathutils import Vector

HERE = Path(__file__).resolve().parent
TARGET = HERE.parents[1] / 'game/prototypes/01_riverbank/integrated/wildbank.glb'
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
    for poly in mesh.polygons: poly.use_smooth = name != "Casement"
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


leaf=(.046,.136,.018)
lime=(.287,.389,.052)
for name,colour,number in [('Oxeye',(.98,.927,.768),17),('Cornflower',(.165,.263,.81),13),('Poppy',(.88,.049,.016),6)]:
    for j in range(3):
        a=ray(j*2.4+.6)
        base=a*.097-up*.04
        top=base+a*.123+up*(.63-.077*j)
        elbow=base.lerp(top,.57)-a*.052
        stem(base,elbow,.006,leaf)
        stem(elbow,top,.0046,lime)
        for k in range(6):
            q=ray(k*2.39+j)
            blade(base.lerp(elbow,k*.132+.14),q*(.19-.014*k),.024,.18,.14,leaf,lime,4)
        for k in range(number):
            q=ray(tau*k/number+j*.72)
            wide=name=='Poppy'
            blade(top+q*.006,q*(.076 if wide else .066)*rng.uniform(.8,1.15),
                  .046 if wide else .013,.031+.052*wide+.022*sin(k*3.7),.034,
                  Vector(colour)*.54,colour,6,.39 if wide else .64)
        for k in range(16):
            q=ray(k*2.4)*(.004*k**.5)
            stem(top+q,top+q+up*(.017-.00054*k),.0046,(.061,.018,.011) if wide else (.92,.41,.025),.82,4)
    finish(name)

for j in range(11):
    a=ray(j*2.4)
    root=a*rng.uniform(.03,.23)-up*.039
    blade(root,a*rng.uniform(.19,.49),rng.uniform(.006,.014),rng.uniform(.66,1.1),rng.uniform(.31,.59),leaf,lime,7)
    if j>3: continue
    head=root+a*.124+up*rng.uniform(.52,.78)
    stem(root,head,.004,(.34,.326,.067))
    prev=head
    for k in range(14):
        u=(k+1)/14
        p=head+a*(.205*u**1.52)+up*(.262*u-.134*u*u)
        stem(prev,p,.0028,(.65,.46,.158),.84,3)
        for sign in (-1,1):
            q=up.cross(a)*sign
            grain=p+q*.013+a*.022+up*.024
            stem(p,grain,.0057,(.81,.568,.21),.37,4)
            stem(grain,grain+a*.036+up*.016,.0015,(.97,.82,.46),.13,3)
        prev=p
finish('Foxtail')

# Swallowtail wing fans, scalloped hind lobes, dark veins and marginal lunules.
black=(.021,.015,.011)
for sign in (-1,1):
    for fore in (True,False):
        last=None
        for j in range(29):
            t=j/28
            angle=(-.28+1.32*t) if fore else (-1.21+1.04*t)
            r=(.079+.026*sin(t*pi)+.029*t) if fore else .073+.008*sin(t*pi)+.004*cos(38*t)
            if not fore and j in (7,8): r+=.037
            axis=Vector((sign*cos(angle),sin(angle),.1+.081*sin(4*t)))
            row=[]
            for k,u in enumerate((.035,.25,.43,.64,.74,.83,.93,1.)):
                rgb=(.96,.648,.129)
                if j%4==0 or k in (0,4,7) or j==28: rgb=black
                elif k==5: rgb=(.053,.26,.42) if not fore else black
                elif k==6: rgb=(1.,.83,.37)
                if not fore and 4<j<9 and k==5: rgb=(.91,.133,.046)
                row.append(point(axis*r*u+up*(.009*sin(pi*u)),rgb,sign*u,t))
            if last:
                for k in range(7):
                    face=(last[k],last[k+1],row[k+1],row[k])
                    faces.append(face if sign==1 else face[::-1])
            last=row
    stem(Vector((0,.023,0)),Vector((sign*.021,.061,.009)),.0014,black)
stem(Vector((0,.036,0)),Vector((0,-.047,0)),.007,black,.34,9)
finish('Swallowtail')

# A hanging spray with a wood spine and alternating lanceolate leaves.
for j in range(5):
    base=Vector((0,0,0))
    drape=ray(2.4*j)*rng.uniform(.39,.86)
    prev=base
    for k in range(1,15):
        t=k/14
        pos=base+drape*(1-(1-t)**3)-up*(1.47*t*t-.065*sin(4*t))
        stem(prev,pos,.014*(1-.89*t),(.117,.072,.027),.83,4)
        for side in (-1,1):
            a=ray(2.4*j+side*1.17+sin(8*k)*.41)
            blade(pos,a*.13,.021,-.03,-.12 if k<4 else .164,leaf,Vector(lime)*rng.uniform(.67,1.43),4)
        prev=pos
finish('Willow')

bpy.ops.wm.save_as_mainfile(filepath=str(HERE / 'wildbank.blend'),compress=True)
bpy.ops.export_scene.gltf(filepath=str(TARGET),export_format='GLB',export_vertex_color='ACTIVE')
