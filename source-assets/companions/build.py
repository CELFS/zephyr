"""Build the courtyard animals and headwear in local rig coordinates.
From zephyr (Blender 4.5 LTS), regenerate companions.blend and companions.glb:
 /Applications/Blender.app/Contents/MacOS/Blender -b -t 2 --factory-startup --python-exit-code 1 -P source-assets/companions/build.py
"""
import bpy
from math import pi, sin, cos
from pathlib import Path

folder = Path(__file__).resolve().parent
target = folder.parents[1] / 'game/prototypes/01_riverbank/integrated/companions.glb'
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version = 0
points, faces, tints = [], [], []
cream, honey, espresso = "ffeac1", "c8793f", "422c26"


def rings(origin, rows, colour, count=16, pattern=None):
    x,y,z = origin
    for row,(h,w,d,shift) in enumerate(rows):
        start = len(points)
        for k in range(count):
            t = 2*pi*k/count
            points.append((x+w*sin(t),-z-shift-d*cos(t),y+h))
            tint = pattern(row,t) if pattern else colour
            tints.append(tuple(c*(.88+.12*row/(len(rows)-1))/255 for c in bytes.fromhex(tint))+(1.,))
            if row:
                a, b = start+k, start+(k+1)%count
                faces.append((a-count,b-count,b,a))
        if row in (0,len(rows)-1):
            order = tuple(range(start,start+count))
            faces.append(order if row else order[::-1])


def oval(origin, width, height, depth, colour, count=10, pattern=None):
    rows = [(height*sin(t),width*cos(t),depth*cos(t),0) for t in (-1.48,-.89,-.38,.14,.62,1.07,1.48)]
    rings(origin, rows, colour, count, pattern)


def finish(name):
    m = bpy.data.meshes.new(name)
    m.from_pydata(points,[],faces)
    assert not m.validate()
    for poly in m.polygons:
        poly.use_smooth = len(poly.vertices)==4
    attrs=m.color_attributes.new(name="Tint",type="FLOAT_COLOR",domain="POINT")
    for a,c in zip(attrs.data,tints):
        a.color=c
    m.color_attributes.active_color=attrs
    paint=bpy.data.materials.new(name)
    paint.use_nodes=True
    tree=paint.node_tree
    attr=tree.nodes.new('ShaderNodeVertexColor')
    attr.layer_name='Tint'
    bsdf=tree.nodes.get('Principled BSDF')
    tree.links.new(attr.outputs['Color'],bsdf.inputs['Base Color'])
    bsdf.inputs['Roughness'].default_value=.84
    m.materials.append(paint)
    bpy.context.collection.objects.link(bpy.data.objects.new(name,m))
    points.clear()
    faces.clear()
    tints.clear()


# Leave the eyelids, whiskers, ear roots and paws free to move.
oval((.04,.143,-.006),.308,.164,.196,honey,28,
     lambda j,t: cream if j<2 else "995030" if j>2 and cos(17*t+j*.5)>.46 else honey)
oval((.19,.12,.073),.142,.122,.118,honey,12)
rings((-.21,.21,.095),[(-.125,.048,.045,.021),(-.093,.123,.112,.011),(-.04,.166,.147,0),
    (.0,.159,.145,0),(.051,.147,.142,0),(.107,.136,.116,-.004),(.147,.067,.061,-.012)],
    cream,24,lambda j,t: cream if j<4 or cos(t)>.8+.055*(j-4) else "a55832" if cos(t*14)>.2 else honey)
for side in (-1,1):
    oval((-.21+side*.046,.17,.227),.057,.033,.04,cream)
    oval((-.21+side*.074,.214,.225),.032,.005,.007,espresso,8)
oval((-.21,.185,.269),.021,.012,.012,"bb7266",8)
finish('Tabby')

# A curled tail rotates about the existing hip joint. Keep the tip clear of the floor.
for i in range(23):
    t = i/22
    angle = -.57+2.94*t
    x = .189*(cos(angle)-cos(-.57))
    z = .189*(sin(angle)-sin(-.57))
    r = (.055-.021*t)*min(1,(1.02-t)*10)
    colour = cream if i>=18 else 'a44d25' if i%5<2 else honey
    for j in range(12):
        a = j*pi/6
        points.append((x+r*cos(angle)*cos(a),-z-r*sin(angle)*cos(a),.02*t+r*sin(a)))
        tints.append(tuple(v/255 for v in bytes.fromhex(colour))+(1.,))
        if i:
            u,v = 12*i+j,12*i+(j+1)%12
            faces.append((u-12,v-12,v,u))
faces.append(tuple(range(len(points)-12,len(points))))
finish('Curl')

rings((0,0,0),[(-.14,.035,.036,.003),(-.11,.048,.055,.007),(-.054,.058,.062,.014),
    (.018,.071,.079,.009),(.092,.062,.073,0),(.126,.022,.034,0)],honey,12)
finish('Haunch')
rings((0,0,0),[(-.098,.043,.048,-.012),(-.058,.036,.036,-.005),
    (-.011,.043,.045,0),(.018,.035,.036,0)],cream,12)
oval((0,-.094,-.022),.056,.041,.068,cream,14)
for j in (-1,0,1):
    oval((.031*j,-.106,-.07+.008*abs(j)),.022,.026,.034,'ffedc1',8)
finish('Sock')


rings((0,0,0),[(-.161,.065,.074,-.022),(-.115,.132,.124,-.013),(-.066,.168,.155,0),
    (-.012,.192,.176,0),(.055,.18,.166,0),(.113,.148,.129,.012),(.158,.099,.091,.01),(.177,.026,.025,0)],
    honey,24,lambda j,t: cream if j<2 or cos(t)<-.964 else 'b16a37' if cos(t)<-.64 and j<6 else honey)
for sign in (-1,1):
    oval((sign*.086,.024,-.156),.025,.029,.022,espresso)
    oval((sign*.086,.022,-.174),.016,.02,.009,'231e23',8)
    oval((sign*.086+.006,.031,-.181),.006,.006,.005,cream,6)
    oval((sign*.089,.069,-.136),.03,.012,.014,cream,8)
    oval((sign*.043,-.055,-.156),.076,.067,.093,cream,12)
    for j in range(3):
        oval((sign*(.043+.014*j),-.05-.012*(j%2),-.247+.003*j),.004,.004,.004,espresso,5)
oval((0,-.105,-.15),.069,.042,.062,espresso)
oval((0,-.134,-.192),.032,.039,.017,'e88272')
oval((0,-.012,-.23),.047,.032,.026,'352a2b')
oval((-.012,.003,-.251),.011,.005,.004,'987d72',6)
finish('Puppy')

# Concentric straw courses, an indigo hatband and a rolled brim.
rings((0,.686,0),[(0,.179,.184,0),(-.011,.245,.246,-.021),(-.004,.248,.248,-.021),
     (.007,.236,.236,-.018),(.024,.191,.191,0),(.029,.193,.193,0),(.054,.185,.187,0),
     (.061,.183,.182,0),(.097,.156,.158,0),(.115,.132,.134,0),(.128,.092,.094,0),(.13,.038,.036,0)],
     honey,24,lambda j,t:'344d5d' if j in (5,6) else 'edba6b' if j in (2,4,7,9) or cos(12*t)>.5 else 'cd904b')
finish('Straw')

# Neutral cloth is dyed on assembly to match the villager's coat.
rings((0,.784,0),[(0,.152,.15,0),(.013,.171,.171,0),(.022,.179,.179,0),(.036,.176,.174,0),
     (.043,.181,.183,0),(.084,.173,.171,-.004),(.112,.136,.133,0),(.126,.078,.08,0),(.129,.012,.012,0)],
     'ffffff',24,lambda j,t:'888888' if j<2 else 'c1c1c1' if cos(t*6)>.96 else 'ffffff')
oval((0,.79,-.146),.142,.017,.119,'d1d1d1',14)
finish('Cap')
bpy.ops.wm.save_as_mainfile(filepath=str(folder/'companions.blend'),compress=True)
bpy.ops.export_scene.gltf(filepath=str(target),export_format='GLB',export_vertex_color='ACTIVE')
