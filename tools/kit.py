"""Build the training kit with Blender -b --factory-startup --python tools/kit.py.
Dimensions are mm, socket centre is the origin, +Y points to the board's upper edge.
"""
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


group('PCB')
box(-3,-31,-1.6,243,243,1.6,board,.24)
# Fine bundles of routed traces, vias, pads and solder joints.
for face in (.025,-1.627):
    for k in range(65):
        x,y = rng.uniform(-113,76),rng.uniform(-108,77)
        sign = rng.choice((-1,1))
        length = rng.uniform(6,27)
        for i in range(rng.randint(4,13)):
            v = y-i*.42
            tube([(x,v,face),(x+7,v,face),(x+17,v+sign*10,face),
                  (x+17+length,v+sign*10,face)],.078,trace,4)
            cyl(x,v,face-.05,.14,.1,tin,0,6)
for x in (-118,8,112):
    for y in (84,-69,-143):
        if y < -130 and x != -118:
            continue
        for z in (.02,-1.72):
            cyl(x,y,z,4,.1,tin)
            cyl(x,y,z-.02,2,.15,rubber)
            for i in range(8):
                cyl(x+3*cos(i*pi/4),y+3*sin(i*pi/4),z-.04,.34,.2,board,0,8)
for i in range(470):
    x,y = rng.randint(-112,103),rng.randint(-142,83)
    if -51<x<51 and -53<y<51:
        continue
    for j in range(rng.randint(1,5)):
        box(x,y,.07,1.65,.65,.42,tin)
        box(x,y,.07,1.04,.68,.48,rng.choice([ceramic,black]))
        cyl(x,y,-1.9,.33,.33,tin,0,8)
        y+=1.1
for x,y in [(-90,-65),(-92,-89),(-60,-134),(29,-113),(62,-127),(-87,62)]:
    box(x,y,0,11,11,1.4,black,.22)
    cyl(x-4,y+4,1.4,.5,.03,trace)
    for i in range(-7,8):
        for s in (-1,1):
            box(x+i*.62,y+6*s,.14,.31,1.32,.26,tin)
            box(x+6*s,y+i*.62,.14,1.32,.31,.26,tin)
for i in range(8):
    y = -37+10.6*i
    box(-61,y,0,10,9.5,7,carbon,.45)
    text('R22',-61,y,7.02,3,tin)
    cap(-51,y)
for i in range(5):
    x = -26+11*i
    box(x,57,0,10,9.6,7,carbon,.38)
    text('R22',x,57,7.02,3,tin)
    cap(x,47)
for x,y,w,d,h in [(-82,18,28,108,23),(-17,70,82,13,15),(65,-108,43,40,9),(-16,-70,94,20,6)]:
    box(x,y,0,w,d,h-3,carbon,.7)
    for i in range(int(d/3)):
        box(x,y-d/2+1.6+3*i,h-3,w,2.3,3,carbon,.27)
    box(x,y,h,w*.84,d*.68,.65,black,.2)
text('PRO SERIES',-82,18,23.7,7,silk,pi/2)
text('M.2   SHIELD',-16,-70,6.72,4)
text('B650',65,-108,9.72,6)
text('PRO B650M-A WIFI',-26,-54,.15,5)
text('DDR5   BOOST',95,8,.16,3.6,silk,pi/2)
for i,y in enumerate([68,47,23,-3,-22,-41]):
    h = [15,28,16,30,13,22][i]
    box(-112,y,0,24,16,h,tin,.48)
    for z in range(3,h-2,7):
        box(-124.3,y,z,1,13,5,rubber)
        box(-124.6,y,z+1,1,11,1.3,blue if i==3 else black)
for i in range(4):
    x = 57.1+i*8.65
    box(x,-4,.1,7.1,137,10,black,.28)
    box(x,-4,10.1,2.3,134,.12,rubber)
    for j in range(144):
        y = -69+j*.91
        for s in (-1,1):
            box(x+s*1.15,y,10.21,.44,.39,.16,brass)
            cyl(x+s*1.65,y,-2,.32,.42,tin,0,8)
    box(x,1,10.22,3,2,1.1,black)
    for s in (-1,1):
        box(x,-4+s*69,7,6.7,6,7,carbon,.6)
    text('DIMM_'+['A1','A2','B1','B2'][i],x,74,.14,1.95)
for y,w in [(-91,89),(-111,25),(-130,89)]:
    box(-82+w/2,y,0,w,8,10,tin if y==-91 else black,.4)
    box(-82+w/2,y,10,w-1.5,4,.25,black)
    for i in range(w-3):
        box(-80+i,y,10.26,.47,2.1,.08,brass)
    box(-68,y,10.25,2,4,.65,black)
    if w>30:
        box(14,y,6,12,10,6,carbon,.6)
    text('PCI_E',-89,y,.16,2.5)
cyl(-95,-91,0,11.7,4,black,.3)
cyl(-95,-91,4,10,1.3,steel,.25,64)
text('+   CR2032',-95,-91,5.36,3,carbon)
for x,y,cols,rows in [(-74,82,4,2),(-57,82,2,2),(111,2,2,12)]:
    box(x,y,0,cols*4.2+2,rows*4.2+2,13,black,.55)
    for i in range(cols):
        for j in range(rows):
            px,py=x+4.2*(i-(cols-1)/2),y+4.2*(j-(rows-1)/2)
            box(px,py,13,3.6,3.6,.15,rubber)
            cyl(px,py,13.15,.79,.1,tin,0,8)
for x in range(-95,73,24):
    header(x,-146,5,2)
for x,y,name in [(45,68,'CPU_FAN1'),(53,84,'PUMP_FAN1'),(67,84,'SYS_FAN1')]:
    header(x,y,4)
    box(x,y+1.5,1,7,1,6,black,.11)
    text(name,x,y-4,.12,2.25)

# Socket, hinged load plate, protective cap and lever.
group('Socket')
box(0,0,-4,54,74,2.4,carbon,1)
box(0,0,0,53,59,1.7,tin,.65)
box(0,0,1.7,43,43,1.6,black,.4)
for s in (-1,1):
    box(20.9*s,0,3,1.6,40,1.65,black,.14)
    box(0,20.9*s,3,41,1.6,1.65,black,.14)
    for k in (-1,1):
        screw(s*22,k*26,1.72,2.8)
        tube([(s*9+k*3,28,2),(s*9+k*3,28,5)],1.4,steel)
tube([(-14,28,5),(14,28,5)],1.2,polish)
for i in range(44):
    for j in range(44):
        if 15<=i<=28 and 15<=j<=28:
            continue
        x,y = (i-21.5)*.86,(j-21.5)*.86
        tube([(x-.21,y,3.27),(x+.1,y,3.82),(x+.3,y,3.82)],.128,gold,5)
for i in range(-3,4):
    for j in range(-4,5):
        box(i*1.5,j*1.2,3.31,1,.6,.32,tin)
        box(i*1.5,j*1.2,3.32,.57,.63,.35,ceramic)
prism([(-26,18),(-21,23),(-26,23)],3.3,3.55,gold)
text('AM5',0,-25,1.76,3,black)
group('Frame',(0,28,5))
for s in (-1,1):
    box(s*21,0,5,5,45,1.3,steel,.38)
    box(s*23,0,3,1,39,2.9,polish,.23)
    box(0,s*21.3,5,43,5,1.3,steel,.34)
    box(s*10,25,4.9,5.5,6,1.35,steel,.28)
    tube([(s*10-2.8,28,5),(s*10+2.8,28,5)],1.72,tin,20)
    box(s*19,0,5,3.5,12,1.4,polish,.3)
    box(s*21,0,6.32,1.3,27,.22,tin,.08)
box(0,-25,5,12,4.6,1.28,tin,.25)
prism([(-22,17),(-18,21),(-22,21)],6.32,6.43,black)
group('Cover',(0,28,5))
box(0,0,6.52,40,41,1.18,black,.42)
box(0,0,7.7,36,36,.46,carbon,.19)
box(0,-21,6.52,10,3,1.4,black,.38)
text('AM5',0,3,8.2,8,silk)
text('LGA 1718',0,-3,8.2,3.5,tin)
text('KEEP THIS COVER',0,-12,8.2,2.5,tin)
for s in (-1,1):
    for i in range(3):
        box(0,s*(15.5+i),8.2,31,.36,.28,black)
group('Lever',(0,-28,5))
tube([(-17,-28,5),(-8,-28,5),(-5,-26,7),(5,-26,7),(8,-28,5),(26,-28,5),
      (28,-27,5),(29,-25,5),(29,15,5),(30,17,5),(36,23,5),(36,25,5),(32,30,5)],1.17,polish,24)
group('CPU')
box(0,0,3.87,40,40,1.25,die,.26)
for i in range(44):
    for j in range(44):
        if not (15<=i<=28 and 15<=j<=28):
            cyl((i-21.5)*.86,(j-21.5)*.86,3.81,.285,.07,gold,0,8)
box(0,0,5.1,27.4,27.4,2.42,ihs,.53)
for side in range(4):
    a = pi/2*side
    for i in (-11,0,11):
        x,y = 15.8*cos(a)-i*sin(a),15.8*sin(a)+i*cos(a)
        box(x,y,5.11,5.6,5.1 if i else 7,2.4,ihs,.45,a)
    for i in (-7,-5,5,7):
        for d in (15,17):
            x,y = d*cos(a)-i*sin(a),d*sin(a)+i*cos(a)
            box(x,y,5.14,1.35,1.08,.51,tin,0,a)
            box(x,y,5.16,.82,1.1,.55,ceramic,0,a)
prism([(-19.7,15.9),(-15.9,19.7),(-19.7,19.7)],5.15,5.21,gold)
text('AMD Ryzen 5 7600X',0,9,7.54,2.34,carbon)
text('RYZEN',0,1,7.54,6.5,carbon)
text('100-000000593',1,-7,7.54,1.63,carbon)
text('DIFFUSED IN TAIWAN',1,-9,7.54,1.11,carbon)
for i in range(12):
    for j in range(12):
        if rng.random()>.5:
            box(-12+i*.32,-11+j*.32,7.54,.32,.32,.02,carbon)
# SecuFirm2 NM-AMB7 kit fitted before the exercise.
group('Bars')
for s in (-1,1):
    for j in (-1,1):
        cyl(s*27,j*45,0,4.5,7.5,carbon,.35)
        screw(s*27,j*45,9.5,3.4)
    outline=[(22,45),(22,41),(34,29),(37,24),(37,-24),(34,-29),(22,-41),(22,-45),
             (24,-49),(30,-49),(43,-34),(46,-25),(46,25),(43,34),(30,49),(24,49)]
    prism([(s*x,y*s) for x,y in outline],7.5,9.5,steel,.48)
    cyl(41.5*s,0,9.5,3.5,1,tin,.14)
    cyl(41.5*s,0,10.5,1.86,7,polish,.12)
    for j in range(8):
        cyl(41.5*s,0,11+j*.75,2,.28,tin,0,16)
    text('NM-AMB7',s*41,16,9.56,2.6,carbon,pi/2)

group('Tower')
box(0,0,7.56,38,40,6,polish,.72)
box(0,0,13.56,38,40,6,tin,.65)
box(0,0,17.8,88,13,2.7,steel,.65)
for i in range(5):
    x = (i-2)*6.7
    for s in (-1,1):
        y = 28+(i%2)*17+(i-2)*2
        tube([(x,0,13),(x,18*s,13),(x,(y-8)*s,14),
              (x,(y-3)*s,17),(x,(y-1)*s,21),(x,y*s,27),(x,y*s,161)],3,polish,24)
        cyl(x,s*y,160,3,4.1,steel,.82)
        cyl(x,s*y,164,1.7,1.56,tin,.53)
edge = [(21,-62.5),(22.5,-60),(22.5,-55),(19,-54),(19,-51),(22.5,-50),
        (22.5,-21),(20,-17),(20,17),(22.5,21),(22.5,50),(19,51),(19,54),(22.5,55),(22.5,60),(21,62.5)]
for i in range(50):
    prism(edge+[(-x,-y) for x,y in edge],43+i*2.37,43.46+i*2.37,steel,.11)
for s in (-1,1):
    for i in range(6):
        box(s*14, -8+i*3.25,159.64,6,.77,.15,tin)
    group('West' if s<0 else 'East',(s*41.5,0,20))
    cyl(s*41.5,0,17,2.5,11,tin)
    tube([(s*41.5+3.6*cos(i*pi/7),3.6*sin(i*pi/7),20+i*.094) for i in range(81)],.58,polish)
    screw(s*41.5,0,27.6,4.45)

group('Shield')
box(0,0,5.4,40.5,42,2.1,blue,.6)
box(0,-25,5.4,14,10,2.1,blue,.45)
group('Fan')
# The fan lies in the YZ plane. Shape the blade tips along the shroud.
def circle(r,n=96):
    return [(r*cos(i*tau/n),100+r*sin(i*tau/n)) for i in range(n)]


def annulus(inner,outer):
    for i in range(96):
        j=(i+1)%96
        prism([inner[i],outer[i],outer[j],inner[j]],22.6,47.6,cream,0,True)


annulus(circle(56.5),circle(60))
for z in (40,157):
    box(35,0,z,25,109,3,cream,.6)
for s in (-1,1):
    box(35,58.5*s,100-55,25,3,110,cream,.6)
for radius in (56.65,57.6,58.6):
    tube([(47.6,y,z) for y,z in circle(radius)+[circle(radius)[0]]],.36,cream,8)
for s in (-1,1):
    for t in (-1,1):
        y,z=s*52.5,100+t*52.5
        for x in (22.6,43.5):
            prism([(s*u,100+t*v) for u,v in [(26,54),(49,34),(60,27),(60,56),(56,60),(26,60)]][::s*t],
                  x,x+4.1,cream,.7,True)
            box(x+2,y,z-5,5,11,10,copper,1)
        tube([(21.9,y,z),(48.3,y,z)],3.8,cream,24)
        tube([(21.6,y,z),(48.6,y,z)],2.45,rubber,24)
        tube([(24,y*.72,100+(z-100)*.82),(24,11*s,100+13*t)],2.3,cream)
for i in range(7):
    a = i*tau/7
    blade = [(17,-.24),(27,-.28),(40,-.21),(49,-.12),(55,.07),(55,.39),
             (54,.49),(48,.47),(39,.36),(31,.36),(17,.53)]
    p = [(r*cos(a+b),100+r*sin(a+b)) for r,b in blade]
    vs = [(34+b*16+h,y,z) for h in (0,1.7) for (y,z),(_,b) in zip(p,blade)]
    n=len(p)
    mesh(vs,[tuple(reversed(range(n))),tuple(range(n,2*n))]+
         [(j,(j+1)%n,(j+1)%n+n,j+n) for j in range(n)],cocoa,.48)
prism(circle(20),24,46,cocoa,1,True)
prism(circle(17),46,46.4,cocoa,.18,True)
for radius in (16,17.5,19.2):
    tube([(46.4,y,z) for y,z in circle(radius)+[circle(radius)[0]]],.18,copper,6)
for s in (-1,1):
    tube([(47,s*52.5,47.5),(33,s*62,47.5),(16,s*64,57),(14,s*64,80),
          (10,s*66,86),(10,s*66,114),(14,s*64,120),(16,s*64,143),(33,s*62,152.5),
          (47,s*52.5,152.5)],.83,polish)
group('Cable')
tube([(28,55,46),(29,64,37),(37,79,29),(44,79,22),(45,68,17),(45,68,10)],1.82,black)
box(45,68,2,10.6,4,10,black,.45)
for i in range(4):
    box(41.2+i*2.54,66,5,1,1,3,tin)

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
target = Path(__file__).resolve().parents[1] / 'kit.glb'
bpy.ops.export_scene.gltf(filepath=str(target),export_format='GLB',export_animations=False)
