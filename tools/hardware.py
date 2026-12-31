"""Open chassis and graphics cards. Coordinates in mm, board socket at origin."""
import json
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from geometry import *
import geometry

white = material('Frost enamel', 'c7cbd0', .16, .32)
gun = material('Grit blasted', '555f69', .48, .34)
ice = material('Light guide', '68e8ec', .2, .25)
violet = material('Diffuser', 'bba4ff', .13, .2)
ink = material('Chassis', '2d3239', .24, .4)


def impeller(x, y, z, r):
    cyl(x,y,z,r,1,rubber,n=72)
    for j in range(9):
        a = j*tau/9
        path = [(.25,-.16),(.54,-.17),(.82,-.07),(.96,.04),(.85,.44),(.63,.25),(.27,.16)]
        prism([(x+r*(u*cos(a)-v*sin(a)),y+r*(v*cos(a)+u*sin(a))) for u,v in path],
              z+1,z+4,carbon,.9)
    cyl(x,y,z+1,.32*r,4,black,.7)
    cyl(x,y,z+5,.26*r,.4,gun,.2)
    cyl(x,y,z+5.4,.22*r,.3,ink)


bronze = material('Brushed champagne', 'aa9371', .62, .33)


# Workshop custom finishes. Accent colours are cosmetic, not factory specifications.
def light(name, rgb):
    idx = material(name, rgb, .07, .29)
    inputs = materials[idx].node_tree.nodes.get('Principled BSDF').inputs
    inputs['Emission Color'].default_value = inputs['Base Color'].default_value
    inputs['Emission Strength'].default_value = 1.1
    return idx


cyan = light('Glacier','21e3e1')
berry = light('Orchid','ff58a8')
indigo = light('Ultraviolet','9255ff')
ember = light('Ember','ff952a')
ruby = light('Laser','fb293f')
marine = material('Deep ocean','234759',.36)
carbon_blue = material('Dark iris','2d2646',.34)
warm = material('Brushed gold','c59658',.58)
walnut = [material('Walnut '+str(j),c,0,.48) for j,c in enumerate(('9f5832','a86737','b37140','814425'))]


def ring(x,y,z,r,thickness,m,start=0,end=tau):
    tube([(x+r*cos(a),y+r*sin(a),z) for a in
          [start+(end-start)*k/56 for k in range(57)]],thickness,m,8)


def fascia(index,right,cy,depth,height,m,led):
    # The local face is drawn flat, then folded onto the intake side.
    group('Intake')
    b = height*.5
    box(0,0,0,depth-14,height-10,3,black,1)
    for s in (-1,1):
        box(s*(depth/2-13),0,2,12,height-16,9,m,2)
        box(s*(depth/2-14),0,11,2.4,height-37,1.1,led,.4)
    if index in (0,2):
        for j,y in enumerate(([-82,82] if index==0 else [-117,0,117])):
            r = 72 if index==0 else 52
            cyl(0,y,3,r+5,3,carbon,.6,64)
            group('IntakeRotor%d_%d'%(index,j),(right,cy+y,depth*.5-26))
            impeller(0,y,6,r)
            for pts,_,_ in parts[geometry.part][1].values():
                pts[:] = [(right+z,cy+v,depth*.5-26-u) for u,v,z in pts]
            geometry.part = 'Intake'
            ring(0,y,11,r-3,3.5,led)
            ring(0,y,12,r*.27,1.6,cyan if index==2 else tin)
            if index==2:
                ring(0,y,12,r-3,3.65,[cyan,berry,cyan][j],.5+j,3.28+j)
            else:
                for a in range(6):
                    ring(0,y,13,r+6,1.4,tin,a*tau/6+.07,(a+1)*tau/6-.07)
        if index==0:
            for j in range(-8,9):
                for k in range(-4,5):
                    x,y=k*19+(j%2)*9,19*j
                    if abs(x)<77:
                        box(x,y,14,2.8,2.8,1.3,gun,0,pi/4)
        else:
            for s in (-1,1):
                for j in range(12):
                    box(78*s,j*28-155,4,21,9,9,carbon_blue,1,.5*s)
    elif index==1:
        box(0,0,3,depth-47,height-20,8,white,2)
        for j in range(10):
            y = j*32-163
            for s in (-1,1):
                box(40*s,y+19,10,90,6,4,berry if j in (2,7) else tin,.9,s*.48)
                box(40*s,y+13,10,90,3,3,white,.6,s*.48)
        box(0,0,14,10,height-44,3,white,1)
        box(0,0,17,3,height-57,1,berry)
    else:
        for j in range(-7,8):
            box(j*11.6,0,2,8.2,height-28,14,walnut[(j*3)%4],2)
            if j in (-6,6):
                box(j*11.6,0,16,1.8,height-52,.8,ember)
        box(0,-b+50,16,54,19,2,warm,.8)
        text('110',0,-b+50,18.1,14,black)
    # Positive local Z is the outside. These panels do not occupy GPU space.
    for points, _, _ in parts['Intake'][1].values():
        points[:] = [(right+z,cy+y,depth*.5-26-x) for x,y,z in points]
    group('Chassis%d'%index)
    parts['Chassis%d'%index][1].update(parts.pop('Intake')[1])


def card(index, spec):
    length, height, thick, count = [spec[k] for k in ('length','height','thick','fans')]
    gaming = 'GAMING' in spec['name']
    inspire = 'INSPIRE' in spec['name']
    red = spec.get('radeon')
    finish = bronze if inspire else (gun if gaming or red else tin)
    trim = ruby if red else (indigo if gaming else bronze if inspire else gun)
    a, b = length/2, height/2
    group('Card%d' % index)
    # Edge contacts and rear bracket. Local -Y points down to the PCIe socket.
    box(0,4,0,length-6,height-10,3,carbon,1)
    box(-a+78,4,3,150,height-12,2,board)
    for j in range(81):
        if j not in (11,12):
            box(-a+42+j,-b+4,5,.74,8,.3,gold)
    box(-a+1,4,0,2,height-12,thick,steel,.6)
    for j in range(4):
        box(-a,-b+26+j*22,8,3,18,8,carbon,.5)
        box(-a-1,-b+26+j*22,10,2,14,4,rubber,.4)
    box(0,5,5,length-5,height-26,thick-16,rubber,1)
    for j in range(5,length-4,2):
        box(-a+j,5,6,.55,height-21,thick-16,tin)
    for j in range(3):
        tube([(-a+9,-b+14+j*5,10),(a-15,-b+14+j*5,10),(a-9,-b+20+j*5,12)],2,polish)
    box(0,4,thick-13,length-3,height-16,7,bronze if inspire else ink,3)
    step = min((length-7)/count, height-14)
    for j in range(count):
        x = (j+.5-count/2)*step
        cyl(x,4,thick-6,step*.50,1,gun,.4,64)
        group('GpuRotor%d_%d'%(index,j),(x,4,0))
        impeller(x,4,thick-5,step*.48)
        geometry.part = 'Card%d'%index
        ring(x,4,thick+.3,step*.455,1.25,trim)
        if red:
            ring(x,4,thick+1,step*.118,1,ruby)
            for s in (-1,1):
                box(x+s*step*.31,4+s*step*.405,thick,step*.21,3,1.2,ruby,.4,-.34)
        elif inspire:
            cyl(x,4,thick+1,step*.106,1,bronze,.25)
            ring(x,4,thick+.9,step*.487,.82,brass)
        elif gaming:
            for u in (-6,0,6):
                box(x+u,4,thick+1,3,14,1.25,cyan,.5,-.43)
            ring(x,4,thick+1,step*.455,1.5,cyan,j+1,j+3.5)
        else:
            text('X',x,4,thick+.8,10,silk)
    for side in (-1,1):
        y = 4+side*(b-14)
        for j in range(count+1):
            x = (j-count/2)*step
            screw(x,y,thick-5,2)
            for d in (-1,1):
                if 0 <= j+(d-1)/2 < count:
                    pts = [(x+d*u,y-side*v) for u,v in [(3,-4),(34,-4),(24,2),(13,11),(3,22)]]
                    prism(pts,thick-6,thick,finish,.7)
        box(0,y,thick-6,length-24,2,1,carbon)
    # Recessed vents and captive screws on the backplate.
    for x in (-a+15,a-15):
        for y in (-b+19,b-14):
            cyl(x,y,-.5,3,.6,black)
            box(x,y,-.65,3,.6,.2,tin)
    for j in range(8):
        box(a-47+j*4,0,-.3,2.6,height*.48,.45,rubber,0,-.21)
    if gaming:
        for j in range(3):
            box(-20+j*9,b-9,thick-4,3,10,2,[ice,silk,violet][j],.7,-.48)
    box(14,b-5,6,22,13,13,black,.7)
    pins = 6 if spec['plug']==16 else 4
    for j in range(pins):
        for z in (9,14):
            box(6+j*(3 if pins==6 else 5),b+1,z,2,2,3,tin)
    if pins==6:
        box(14,b,19,11,3,3,rubber)
        for j in range(4):
            box(11+j*2,b+1,20,1,1,1,tin)


def chassis(index, spec):
    light = spec['layout']==1
    m = [marine, white, carbon_blue, ink][index]
    led = [cyan, berry, indigo, ember][index]
    width, height, depth = (400,431,225) if light else (387,381,230)
    left, top = -130, 112
    right, low, cx, cy = left+width, top-height, left+width/2, top-height/2
    fascia(index,right,cy,depth,height,m,led)
    # Cable compartment, raised tray, motherboard standoffs and grommets
    box(cx,cy,-40,width,height,28,m,3)
    box(5,-33,-12,259,260,2,silk if index==1 else carbon,1)
    for x in [-117,37,111]:
        for y in [83,-65,-143]:
            cyl(x,y,-10,4.6,10,brass,.35,6)
            cyl(x,y,0,2,.3,rubber)
    for y in [56,-32,-120]:
        box(150,y,-12,35,68,3,gun,1.5)
        box(150,y,-9,28,60,2,rubber,1)
        for j in range(7):
            box(150,y-24+8*j,-7,25,1,1,carbon)
    for x in [-81,11,88]:
        box(x,99,-12,63,12,2,black,1)
    for j in range(2):
        y = -70+115*j
        box(right-56,y,-12,64,93,3,gun,1)
        box(right-56,y,-9,58,85,2,m,1)
        for dx in (-25,25):
            for dy in (-37,37):
                screw(right-56+dx,y+dy,-7,2)
    # Roof grille and front intake
    box(cx,top-3,-12,width,6,depth-28,m,1.4)
    box(right-11,cy,-12,22,height,depth-28,m,2)
    box(right-23,cy,-9,3,height-18,depth-44,black)
    for y in (low+106,top-100):
        box(right-26,y,-5,4,142,145,carbon,1)
        for j in range(27):
            box(right-29,y-65+j*5,0,2,2,135,gun)
    for x in range(left+36,right-35,7):
        box(x,top-6,-3,4,2,157,rubber)
        box(x,top-3,depth-40,4,4,1,black)
    for y in (low+25,low+98):
        box(cx,y,-11,width-45,6,4,m,1)
        box(cx,y,-7,width-56,1.6,.5,led)
    for j in range(9):
        box(119+j*12,low+60,-11,6,46,3,walnut[j%4] if index==3 else m,.7,-.24)
    # Stamped lid with a recessed dust screen and two rows of captive screws.
    box(cx,top+.4,12,width-64,1,depth-83,carbon if index==1 else ink)
    for j in range(48):
        x = cx-141+6*j
        for k in range(3):
            box(x,top+1.1,18+42*k,3.4,1,36,gun if index==1 else rubber,.28)
    for x in (left+22,right-22):
        for z in (18,depth-84):
            tube([(x,top,z),(x,top+2,z)],3,tin,16)
    # Rear fan made in the XY plane, then turned to face into the case.
    group('Exhaust'+str(index))
    box(0,0,0,118,118,19,ink,4)
    group('RearRotor%d'%index,(left+5,38,110))
    impeller(0,0,19,55)
    for pts,_,_ in parts[geometry.part][1].values():
        pts[:] = [(left+5+z,38+x,110+y) for x,y,z in pts]
    geometry.part = 'Exhaust'+str(index)
    ring(0,0,25,54,2.9,led)
    ring(0,0,25,14,1.6,led)
    for dx in (-52,52):
        for dy in (-52,52):
            screw(dx,dy,19,3)
    for points, _, _ in parts['Exhaust'+str(index)][1].values():
        points[:] = [(left+5+z,38+x,110+y) for x,y,z in points]
    group('Rails'+str(index))
    box(left+2,cy,-12,4,height,depth-28,m,1)
    for j in range(4):
        box(left+5,-77-j*21,1,3,17,119,carbon,1)
        for k in range(15):
            box(left+7,-77-j*21,5+k*7,1,11,3,black)
    for x in [left+7,right-8]:
        box(x,cy,depth-44,14,height,4,m,1)
        for y in [top-10,low+10]:
            screw(x,y,depth-40,3.4)
    box(cx,top-7,depth-44,width,14,4,m,1)
    box(cx,top-7,depth-40,width-32,2.7,1.4,led,.5)
    for s in (-1,1):
        x = left+7 if s<0 else right-8
        box(x,cy-22,depth-40,3,height-112,1,led,.4)
    for j in range(2):
        y = -70+115*j
        box(right-56,y,-7,43,62,1,carbon if index!=1 else silk,.35)
        for k in range(6):
            box(right-56,y-22+k*9,-6,35,4,1,walnut[k%4] if index==3 else m,.35,.18)
        box(right-56,y+31,-6,39,3,1,led,.35)
    box(cx,low+4,-12,width,8,21,m,1)
    box(cx,low+110,-12,width-12,4,16,m,1)
    for x in range(left+19,right-33,12):
        box(x,low+7,-1,7,3,2,carbon,.4)
    for j in range(3):
        x = right-121+j*37
        box(x,low+57,-12,30,75,4,gun,1)
        for k in range(8):
            box(x,low+28+k*8,-8,19,4,2,black,.7)
    for j in range(2):
        box(right-10,top-63-j*23,depth-40,8,16,1,black)
        box(right-10,top-63-j*23,depth-39,3,12,1,blue)
    cyl(right-10,top-33,depth-40,7,1,ice)
    cyl(right-10,top-33,depth-39,6,1,carbon)
    if index==2:
        # Front USB-C and perforations along the V2 filter frame.
        box(right-10,top-104,depth-40,6,12,1.2,rubber,.5)
        box(right-10,top-104,depth-38.8,2,8,.35,tin)
        for j in range(32):
            for k in (-1,1):
                box(right-10+k*3,top-126-j*7,depth-40,4,1.8,.5,gun,0,k*.66)
    # Remove near panel for the workbench cutaway.
    group('Base'+str(index))
    for x in [left+42,right-42]:
        for z in [-24,depth-78]:
            box(x,low-5,z,45,9,35,black,2)
    box(cx,low+3,-12,width,6,depth-28,m,1)
    box(cx,low+7,depth-44,width,14,4,m,1)
    box(cx,low+7,depth-40,width-32,3,1,led,.4)
    for j in range(27):
        box(left+25+j*5,low+6,12,2,1,105,rubber)


catalog = json.loads(Path(__file__).resolve().parents[1].joinpath('catalog.ru.json').read_text(encoding='utf8'))
for index, spec in enumerate(catalog[4]):
    chassis(index, spec)
for index, spec in enumerate(catalog[5]):
    card(index, spec)
export('hardware.glb')
