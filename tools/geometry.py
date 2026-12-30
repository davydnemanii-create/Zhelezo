import bpy
from math import cos, sin, pi, tau
from mathutils import Vector, Matrix
from pathlib import Path
from random import Random

bpy.ops.wm.read_factory_settings(use_empty=True)
rng = Random(7600)
scene = bpy.context.scene
materials = []


def material(name, rgb, metal=0, rough=.43):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    shader = m.node_tree.nodes.get('Principled BSDF')
    color = [((c/255 + .055)/1.055)**2.4 for c in bytes.fromhex(rgb)] + [1]
    shader.inputs['Base Color'].default_value = color
    shader.inputs['Metallic'].default_value = metal
    shader.inputs['Roughness'].default_value = rough
    materials.append(m)
    return len(materials)-1


board = material('Graphite solder mask', '21252a', .2)
trace = material('Signal lines', '3c4145', .38)
black = material('Nylon', '191b20')
rubber = material('Inset', '08090c', 0, .63)
carbon = material('Anodised', '363b42', .58, .32)
tin = material('Tin', '9199a1', .72, .32)
steel = material('Stamped steel', 'c2c6c8', .8, .26)
polish = material('Nickel', 'eef0ed', .94, .19)
gold = material('Contacts', 'f5be5e', .74, .25)
brass = material('Brass', 'be833d', .65)
silk = material('Silkscreen', 'd8dcd8')
die = material('Substrate', '125247', .18)
ceramic = material('MLCC', 'ac805a')
cream = material('Fan housing', 'ddc4aa')
cocoa = material('Fan impeller', '784439')
copper = material('Gasket', 'a35e45')
blue = material('USB', '2776ac')
ihs = material('Heat spreader', 'b3b7ba', .64, .37)
parts = {}
part = 'PCB'


def group(name, origin=(0,0,0)):
    global part
    part = name
    parts[name] = Vector(origin), {}


def mesh(points, faces, m, bevel=0):
    vs, fs, ms = parts[part][1].setdefault(bevel, ([], [], []))
    base = len(vs)
    vs.extend(points)
    fs.extend(tuple(i+base for i in f) for f in faces)
    ms.extend([m]*len(faces))


def prism(contour, bottom, top, m, bevel=0, axis=False):
    n = len(contour)
    vs = [(x,y,z) if not axis else (z,x,y) for z in (bottom,top) for x,y in contour]
    fs = [tuple(reversed(range(n))), tuple(range(n,2*n))]
    fs.extend((i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n))
    mesh(vs,fs,m,bevel)


def box(x,y,z,w,d,h,m,b=0,a=0):
    prism([(x+u*cos(a)-v*sin(a),y+v*cos(a)+u*sin(a))
           for u,v in ((-w/2,-d/2),(w/2,-d/2),(w/2,d/2),(-w/2,d/2))],z,z+h,m,b)


def cyl(x,y,z,r,h,m,b=0,n=32):
    prism([(x+r*cos(i*tau/n),y+r*sin(i*tau/n)) for i in range(n)],z,z+h,m,b)


def tube(path,r,m,n=12):
    path = list(map(Vector,path))
    vs,fs = [],[]
    side = path[1]-path[0]
    side = side.orthogonal().normalized()
    for i,p in enumerate(path):
        tangent = (path[min(i+1,len(path)-1)]-path[max(i-1,0)]).normalized()
        cross = tangent.cross(side).normalized()
        side = cross.cross(tangent)
        for j in range(n):
            vs.append(p+r*(cos(tau*j/n)*side+sin(tau*j/n)*cross))
            a,b = i*n+j,i*n+(j+1)%n
            if i:
                fs.append((a-n,b-n,b,a))
    fs.extend([tuple(reversed(range(n))),tuple(range(len(vs)-n,len(vs)))])
    mesh(vs,fs,m)


def text(s,x,y,z,size,m=silk,angle=0):
    font = bpy.data.curves.new('Mark','FONT')
    font.body, font.size, font.align_x, font.align_y = s,size,'CENTER','CENTER'
    font.resolution_u = 3
    obj = bpy.data.objects.new('Print',font)
    scene.collection.objects.link(obj)
    dep = bpy.context.evaluated_depsgraph_get()
    geo = obj.evaluated_get(dep).to_mesh()
    rot = Matrix.Rotation(angle,3,'Z')
    mesh([rot@v.co+Vector((x,y,z)) for v in geo.vertices],[p.vertices[:] for p in geo.polygons],m)
    bpy.data.objects.remove(obj,do_unlink=True)


def screw(x,y,z,r):
    cyl(x,y,z,r,.72*r,steel,.16)
    cyl(x,y,z+.72*r,.87*r,.12,tin,.04)
    for a in (0,pi/2):
        box(x,y,z+.72*r+.12,1.4*r,.32*r,.035,rubber,0,a+.31)


def header(x,y,count,rows=1):
    box(x,y,0,count*2.54,rows*2.54,2,black,.15)
    for i in range(count):
        for j in range(rows):
            box(x+(i-(count-1)/2)*2.54,y+(j-(rows-1)/2)*2.54,2,.6,.6,5,gold,.09)


def cap(x,y):
    cyl(x,y,0,3.15,6,carbon,.23)
    cyl(x,y,5.92,2.95,.32,tin,.12)
    box(x-1.87,y,6.25,.75,3.6,.04,black)
    text('560',x+.55,y,6.27,1.65,black)


def export(filename):
    # Bake bevels and markings into one mesh per moving part, preserving pivots.
    for name,(pivot,batches) in parts.items():
        objects=[]
        for radius,(verts,faces,ids) in batches.items():
            data=bpy.data.meshes.new(name)
            data.from_pydata([Vector(v)-pivot for v in verts],[],faces)
            for m in materials:
                data.materials.append(m)
            data.polygons.foreach_set('material_index',ids)
            data.update()
            obj=bpy.data.objects.new(name,data)
            scene.collection.objects.link(obj)
            obj.location=pivot*.001
            obj.scale=(.001,)*3
            bpy.context.view_layer.objects.active=obj
            obj.select_set(True)
            objects.append(obj)
            if radius:
                mod=obj.modifiers.new('Machined edge','BEVEL')
                mod.width=radius
                mod.segments=3
                mod.harden_normals=True
                bpy.ops.object.modifier_apply(modifier=mod.name)
        if len(objects)>1:
            bpy.ops.object.join()
        bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
        bpy.context.object.name=name
        bpy.ops.object.select_all(action='DESELECT')
    target = Path(__file__).resolve().parents[1] / filename
    bpy.ops.export_scene.gltf(filepath=str(target),export_format='GLB',export_animations=False)
