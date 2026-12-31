"""Blender --background --factory-startup --python tools/room.py"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from geometry import *

oak = material('Oiled oak','804d34')
felt = material('Workbench','202c29',0,.78)
rule = material('Mat print','689088')
orange = material('Enamel','e88b35',.16)
boxboard = material('Kraft','b48050')
paper = material('Label','f4e9cb')
tape = material('Packing tape','d2a365',0,.26)
white = material('Shell','ecede2',.12,.26)
aqua = material('LED','23e9a3')
screen = material('LCD','14252c',.09,.3)
group('Desk')
box(0,0,-45,1820,1340,45,oak,9)
for y in range(-615,633,164):
    box(0,y,.04,1800,.75,.1,cocoa)
# ESD mat, edge stitching and printed ruler.
box(0,-151,.1,1136,564,5,black,2)
box(0,-151,5,1133,561,1,felt,.42)
grid = material('Mat grid','31423c',0,.84)
for x in range(-525,550,25):
    box(x,-146,6, .42,516,.05,grid)
for y in range(-400,113,25):
    box(0,y,6,1104,.42,.05,grid)
for s in (-1,1):
    box(0,-151+s*267,6,1104,1,.12,rule)
    box(552*s,-151,6,1,535,.12,rule)
for i in range(217):
    box(-540+i*5,-410,6,.6,10 if i%10==0 else (6 if i%2==0 else 3),.13,rule)
    if i%10==0:
        text(str(i*5),-540+i*5,-398,6.2,7,rule)
text('ESD   /   1100',463,93,6.2,16,rule)
for x in [-535,535]:
    cyl(x,94,6,8,2,tin,.5)
    cyl(x,94,8,4,2,carbon,.5)
for y in (-427,125):
    for x in range(-553,554,8):
        box(x,y,6,5,1,.2,rule)
for x in (-561,561):
    for y in range(-425,124,8):
        box(x,y,6,1,5,.2,rule)
# Rounded injection mouldings, with a varying cross-section along Z.
def shell(x,y,slices,m,power=1,n=48):
    points,faces = [],[]
    def curve(t):
        return (-1 if t<0 else 1)*abs(t)**power
    for j,(z,w,d,dy) in enumerate(slices):
        for k in range(n):
            a = k*tau/n
            points.append((x+w*curve(cos(a)),y+dy+d*curve(sin(a)),z))
            if j:
                p,q = j*n+k,j*n+(k+1)%n
                faces.append((p-n,q-n,q,p))
    faces.extend([tuple(reversed(range(n))),tuple(range(len(points)-n,len(points)))])
    mesh(points,faces,m)


def egg(x,y,z,w,d,h,m,power=1):
    sections = []
    for i in range(23):
        a=(i-11)*pi/22.1
        sections.append((z+h*sin(a),w*cos(a)**power,d*cos(a)**power,0))
    shell(x,y,sections,m,power)


graphite = material('Graphite ABS','2b323b',.14,.48)
keycap = material('PBT','58606b',.08,.48)
trim = material('Aluminium trim','aab7c2',.78,.26)
accent = material('Emerald rubber','12ac77',.02,.58)
glass = material('Smoked glass','0a1a23',.35,.16)
pad = material('EVA foam','17222a',0,.83)
mint = material('Mint polymer','10cf89',.1)
group('Tools')
# 65% keyboard. Sculpted keycap tops and staggered rows in key units.
shell(-440,178,[(0,143,45,0),(6,151,49,0),(11,150,49,0)],carbon,.14)
box(-440,178,11,296,94,2,rubber,1)
rows = [
    [('Ctrl',1.3),('Fn',1),('Alt',1.2),('',6.25),('Alt',1.25),('Fn',1),('Ctrl',1),('<',1),('v',1),('>',1)],
    [('Shift',2.1)]+[(c,1) for c in 'ZXCVBNM,./']+[('Shift',1.9),('^',1),('End',1)],
    [('Caps',1.85)]+[(c,1) for c in "ASDFGHJKL;'"]+[('Enter',2.15),('Pg',1)],
    [('Tab',1.5)]+[(c,1) for c in 'QWERTYUIOP[]']+[('/',1.5),('Pg',1)],
    [('Esc',1)]+[(c,1) for c in '1234567890-=']+[('Back',2),('Del',1)]
]
for j,row in enumerate(rows):
    x,y = -584,142+j*18
    for label,units in row:
        span = units*18
        u,h = x+span/2,19+.72*j
        m = accent if label in ('Esc','Enter') else (graphite if len(label)==1 else keycap)
        shell(u,y,[(12,span/2-.5,8.4,0),(h-1,span/2-1.7,7.1,.8),(h,span/2-2.5,6.4,1)],m,.29,16)
        if label:
            text(label,u,y+1,h+.12,5.4 if len(label)>1 else 6.4,silk)
        x += span
for i in range(3):
    cyl(-328+i*8,223,12,.95,1.6,mint if not i else tin)
# Leave room for the independent monitor stand.
for vertices, _, _ in parts['Tools'][1].values():
    vertices[:] = [(x-10,131+(y-130)*.75,z) for x,y,z in vertices]
# Split-top mouse with an arched palm rest, rubber grip, roller and thumb keys.
mx,my = -235,183
shell(mx,my,[(1,24,41,0),(4,31,51,0),(10,31,52,0),(14,30,51,0)],rubber,.86)
shell(mx,my,[(13,30,51,0),(16,30.7,51,0),(22,30,49,-1),(27,28,43,-4),
             (31,25,37,-8),(35,21,29,-11),(38,14,19,-14),(39,7,9,-15),(39.3,2,2,-15)],graphite,.88)
tube([(mx,my+y,z) for y,z in [(50,16),(47,22),(38,27),(29,31),(18,35),(6,37)]],.85,rubber)
tube([(mx+x,my+8,37.1-.019*x*x) for x in range(-27,28)],.75,rubber)
tube([(mx-3,my+23,33),(mx+3,my+23,33)],8,black,32)
for i in range(18):
    a=tau*i/18
    tube([(mx-3,my+23+8*cos(a),33+8*sin(a)),(mx+3,my+23+8*cos(a),33+8*sin(a))],.54,keycap)
for y in (-4,12):
    box(mx-30,my+y,13,3,13,5,tin,1)
box(mx,my,37,5,9,2,black,.9)
box(mx,my-2,39,2,3,.4,aqua)
tube([(mx,234,9),(-234,249,5),(-231,269,3),(-237,287,3),(-254,302,3),(-278,308,3),(-376,308,4)],1.65,black)
# Two turned precision drivers with hex bits, knurled collets and rotating caps.
for j,x in enumerate((-661,-613)):
    y = -172+j*17
    def shaft(start,end,r,m,n=24):
        tube([(x,y+start,14),(x,y+end,14)],r,m,n)
    shaft(0,9,1.65,rubber,6)
    shaft(7,24,3.7,carbon,6)
    shaft(22,93,4,steel)
    shaft(23,27,4.4,black)
    shaft(87,102,7.3,tin)
    shaft(89,91,7.6,black)
    for k in range(24):
        a=k*tau/24
        tube([(x+7*cos(a),y+93,14+7*sin(a)),(x+7*cos(a),y+101,14+7*sin(a))],.6,carbon,6)
    shaft(102,198,11,graphite)
    for a,b,r,m in [(102,105,10,tin),(105,112,13,accent),(112,145,12.4,rubber),
                    (145,148,12.4,trim),(148,188,12,carbon),(188,194,11,black),
                    (194,201,13,accent),(201,205,11,carbon)]:
        shaft(a,b,r,m,40)
    for k in range(8):
        shaft(114+4*k,115+4*k,13,keycap)
    for k in range(10):
        a=k*tau/10
        tube([(x+12*cos(a),y+151,14+12*sin(a)),(x+12*cos(a),y+184,14+12*sin(a))],1.3,graphite,8)
    text(['PH2','PH1'][j],x,y+169,27.45,7,paper,pi/2)
# Magnetic parts dish with brushed lip and countersunk fasteners.
shell(-637,-292,[(1,47,47,0),(4,53,53,0),(12,57,57,0),(17,57.5,57.5,0),
                (19,56,56,0),(19,54,54,0),(12,51,51,0),(7,45,45,0)],trim)
cyl(-637,-292,7,45.5,1.8,graphite,.6,64)
for r in (16,42,56):
    tube([(-637+r*cos(a*tau/72),-292+r*sin(a*tau/72),19 if r>50 else 9) for a in range(73)],.68,steel if r>50 else carbon)
for i in range(14):
    a=i*2.4
    d=7+2.4*i
    screw(-637+cos(a)*d,-292+sin(a)*d,9,5 if i%3 else 4)
# Graduated Allen keys with a rubber carrier.
for i in range(6):
    x = 593+i*10
    y = -241+i*10
    tube([(x,-336-i*6,7),(x,y-8,7),(x+1,y-4,7),(x+4,y-1,7),(x+8,y,7),(x+36+i*3,y,7)],2.1+i*.45,steel,6)
    box(x,-279,9,9,47,6,graphite,2)
    box(x,-268,15,8,19,.6,accent,.28)
    text(str(i+2),x,-294,15.1,7,silk)
group('Pliers')
# Forged needle-nose halves, overlapping pivot, serrated jaws, dipped grips.
for s in (-1,1):
    outline = [(2,73),(6,73),(12,30),(15,18),(12,6),(25,-25),(16,-30),
               (4,-12),(-11,-5),(-11,11),(-5,27)]
    prism([(640+s*x,y) for x,y in outline][::-s],5,16+(s+1),tin,1)
    for k in range(9):
        box(640+s*(3+k*.32),66-k*4,18.1,4,1,.6,carbon)
    grip = [(640+s*x,y,13) for x,y in [(20,-25),(26,-39),(31,-57),(34,-77),(33,-99),(29,-116)]]
    tube(grip,11.5,graphite,24)
    tube(grip[:2],13.5,accent,24)
    tube([(x+s*5,y,z+9) for x,y,z in grip[1:]],3.7,accent,16)
    for x,y,z in grip[-1:]:
        egg(x,y,z,11.5,10,11.5,graphite)
cyl(640,4,18,12,2,carbon,.8)
cyl(640,4,20,9,2,polish,.8)
screw(640,4,22,6)
group('Dispatch')
# A moulded picking tray. Shallow pockets, laminated part labels and metal grips.
shell(287,268,[(0,368,121,0),(7,376,129,0),(15,375,128,0),(17,372,125,0),
               (17,369,122,0),(10,365,118,0)],graphite,.12,96)
for i, name in enumerate(['PSU','MB','CPU','FAN','GPU','RAM','SSD']):
    x = -30+i*105.6
    shell(x,268,[(10,51,117,0),(13,51,117,0),(14,48,114,0)],pad,.19)
    for y in range(191,369,9):
        box(x,y,14,86,1,.35,graphite)
    for s in [-1,1]:
        box(x+s*46,269,14,1,177,1,carbon)
    box(x,166,14,71,18,1.8,carbon,.8)
    text(name,x,166,16,12,silk)
    box(x,374,14,26,2,.8,mint)
    text('0'+str(i+1),x,350,14.6,20,keycap)
for i in range(9):
    x = -118+i*97
    box(x,472,0,96,118,86,graphite,3)
    box(x,410,6,89,9,74,carbon,2)
    tube([(x-27,408,44),(x-27,392,44),(x-22,388,44),(x+22,388,44),(x+27,392,44),(x+27,408,44)],3,trim)
    box(x,404,16,46,2,14,cream)
# Folded corrugated carton with split lid, tape and label.
group('Parcel')
box(0,0,0,132,148,4,boxboard,1)
for i in (-1,1):
    box(i*64,0,3,4,148,72,boxboard,1)
    box(0,i*72,3,124,4,72,boxboard,1)
box(0,0,4,124,140,57,black,2)
box(0,-74,1,24,1.2,74,tape)
group('LeftLid',(-66,0,75))
box(-33,0,75,66,148,2,boxboard,.5)
group('RightLid',(66,0,75))
box(33,0,75,66,148,2,boxboard,.5)
group('Seal')
box(0,0,77,24,149,.65,tape)
box(0,0,77.7,.9,149,.2,cocoa)
box(-23,-12,78,70,65,.64,paper,.2)
for i in range(26):
    box(-53+i*1.85,-31,78.65,rng.choice([.6,1,1.4]),12,.1,black)
for i,w in enumerate([37,28,19,33]):
    box(-53+w/2,11-i*6,78.7,w,2,.1,carbon)
text('UP',43,44,77.2,12,cocoa)
for x in (36,49):
    box(x,57,77.2,2,10,.1,cocoa)
    prism([(x-4,62),(x+4,62),(x,68)],77.2,77.4,cocoa)
# Vintik: a floating inspection loupe with a ratchet crown and a folding driver.
petrol = material('Marine lacquer','145364',.38,.26)
honey = material('Ceramic enamel','edf4f0',.28,.26)
lens = material('Optical coating','104154',.38,.16)
group('Vintik')
egg(0,1,59,48,39,49,petrol)
egg(0,4,64,49,38,46,honey)
egg(0,1,48,45,37,37,graphite)


def bezel(x,y,z,r,gauge,m):
    tube([(x+r*cos(tau*j/64),y,z+r*sin(tau*j/64)) for j in range(65)],gauge,m)


# Stepped brass lens, serrated knurling, counter-sunk face screws.
for y,r,m in [(-17,45,carbon),(-23,43,trim),(-27,41,black),(-32,36,petrol),(-36,31,glass)]:
    tube([(0,y+8,61),(0,y,61)],r,m,64)
for r,y,m,th in [(42,-26,honey,3.2),(35,-32,trim,1.4),(30,-36,mint,1.8),(26,-39,black,3)]:
    bezel(0,y,61,r,th,m)
for j in range(28):
    a=tau*j/28
    tube([(r*cos(a),-28,61+r*sin(a)) for r in (37,42)],1.45,brass if j%7 else silk)
egg(0,-35,61,26,9,26,lens)
for j in range(8):
    a = j*tau/8
    tube([(22*cos(a),-41,61+22*sin(a)),(18*cos(a+.5),-43,61+18*sin(a+.5))],1.35,mint)
# Pivoted radio aerial, cooling fins and a small drive motor.
tube([(-20,0,95),(-34,0,123)],2.7,graphite)
egg(-35,0,124,6,6,6,mint)
for j in range(3):
    box(11+j*6,1,106-j,3,18,4,graphite,1)
for s in (-1,1):
    tube([(s*39,0,61),(s*52,0,61)],15,carbon,32)
    tube([(s*50,0,61),(s*54,0,61)],12,trim,32)
    tube([(s*52,0,61),(s*61,3,87)],5,petrol,24)
    tube([(s*60,3,85),(s*62,4,93)],5.2,honey,24)
    tube([(s*24,0,27),(s*45,-4,13),(s*58,-16,29)],5,trim,20)
    egg(s*45,-4,13,8,8,8,graphite)
    egg(s*58,-16,29,9,9,11,honey)
for s in (-1,1):
    tube([(-58+s*5,-16,33),(-58+s*10,-21,43),(-58+s*6,-25,49)],3,graphite)
tube([(58,-17,29),(68,-21,55)],5,graphite,16)
tube([(68,-21,55),(76,-24,77)],2.4,steel)
tube([(76,-24,77),(78,-25,82)],1.7,black,6)
for z,r,m in [(0,12,graphite),(3,16,mint),(6,20,carbon),(11,23,honey)]:
    cyl(0,0,z,r,6,m,1.6)
group('Eyes',(0,-46,61))
egg(0,-44,61,16,4,16,black)
bezel(0,-48,61,12,2.25,aqua)
egg(-4,-49,66,4.5,1.5,4.5,white)
egg(4,-49,58,1.8,1,1.8,aqua)
group('PSU')
box(0,0,0,150,140,86,black,3)
cyl(0,0,86,62,1,carbon)
cyl(0,0,87,59,1,rubber)
for i in range(9):
    a = i*tau/9
    box(cos(a)*32,sin(a)*32,88,46,19,1.2,carbon,.4,a+.46)
cyl(0,0,89,17,2,black)
for i in range(9):
    r = 14+5.4*i
    tube([(cos(a*tau/72)*r,sin(a*tau/72)*r,91) for a in range(73)],.82,tin)
for s in (-1,1):
    tube([(-59,59*s,91),(59,-59*s,91)],1.1,tin)
    for k in (-1,1):
        screw(s*62,k*61,86,3)
# Centre badge above the cross-brace carries the actual wattage.
cyl(0,0,92.1,18,1.2,tin,.4,48)
cyl(0,0,93.3,16.5,.5,graphite,.2,48)
for x in range(-68,5,6):
    for z in range(9,80,6):
        box(x,-70,z,4,1,4,carbon)
box(41,-71,22,43,3,30,rubber,1)
for x in (31,41,51):
    box(x,-73,31,2,3,10,tin)
box(42,-71,60,28,4,15,orange,1)
# Workroom, rear wall at y=1450. Open front for the pull-back camera.
group('Studio')
wall = material('Plaster','434b49',0,.85)
concrete = material('Concrete','424948',0,.82)
moss = material('Moss','186147',.15)
box(0,0,-812,5400,4550,46,rubber)
for i in range(-4,5):
    for j in range(-3,3):
        box(i*600,300+j*600,-770,597,597,10,concrete,2)
box(0,1480,-760,5400,60,2850,wall)
box(0,1435,-760,5400,31,100,carbon)
for s in (-1,1):
    box(s*2660,0,-760,80,3000,2850,wall)
    for y in (-545,545):
        box(s*774,y,-760,86,86,720,carbon,8)
        box(s*774,y,-760,95,95,32,black,5)
    box(s*774,0,-115,84,1230,70,carbon,5)
    for i in range(4):
        box(s*731,-511,-710+i*148,311,334,142,board,6)
        box(s*731,-685,-615+i*148,126,18,14,tin,3)
box(0,508,-591,1520,56,79,carbon,5)
box(0,0,-64,1800,1310,12,moss,4)

# Slatted acoustic wall, backlit nameplate and overhead task lighting.
for i in range(-19,20):
    box(i*60,1418,-660,37,60,2600,oak,4)
box(0,1365,650,1630,80,520,black,34)
box(0,1321,650,1530,14,9,aqua,3)
for z in (550,1480):
    box(0,1223,z,2070,345,44,carbon,9)
    box(0,1050,z+6,1970,8,12,aqua,2)
    for s in (-1,1):
        box(910*s,1346,z-196,32,44,200,black,4)
for i in range(8):
    x = -814+i*225
    box(x,1240,1524,204,228,231,board if i%3 else moss,6)
    box(x,1124,1554,204,5,9,aqua)
    box(x,1124,1680,97,5,39,tin)

# A pegboard with hand tools under the backlit shelf.
box(0,1338,-120,1870,86,624,board,18)
for ix in range(-19,20):
    for iz in range(12):
        box(ix*46,1294,-70+iz*46,10,5,10,rubber,2)
for j in range(6):
    x = -750+j*86
    tube([(x,1248,128),(x,1248,402)],9,tin)
    tube([(x,1248,127),(x,1248,260)],28,moss if j%2 else black)
    tube([(x,1248,180),(x,1248,193)],29,trim)
for j in range(4):
    x = 116+194*j
    box(x,1225,111,174,141,136,carbon,12)
    box(x,1152,165,97,5,41,silk,1)
    for k in range(3):
        tube([(x-47+42*k,1225,237),(x-57+53*k,1225,327+26*k)],13,black)
box(0,1170,58,1850,284,30,carbon,4)
box(0,1024,68,1820,8,6,aqua,2)
# Parts racks. Parcels and a small tower with illuminated fan rings.
for s in (-1,1):
    for x in (1370,2450):
        for y in (675,1340):
            box(x*s,y,-760,38,38,2440,carbon,5)
    for j in range(5):
        z = -635+j*563
        box(1910*s,1000,z,1150,740,45,board,6)
        box(1910*s,628,z+22,1128,9,7,aqua,2)
        if j==4:
            continue
        for k in range(3):
            x = (1570+k*342)*s
            h = rng.randint(173,440)
            if s==1 and j<3:
                # Leave the near half open for actual player orders.
                box(x,1192,z+45,297,225,h,boxboard,7)
                box(x,1076,z+45,43,7,h,tape)
                box(x+63,1071,z+h-72,102,5,78,paper)
                continue
            if j==2 and s==-1:
                box(x,994,z+45,260,531,472,black,12)
                for f in range(3):
                    tube([(x+63*cos(t*tau/48),726,z+132+144*f+63*sin(t*tau/48))
                          for t in range(49)],5,[aqua,tin,moss][k])
                continue
            m = boxboard if s==1 else (moss if k==0 else carbon)
            box(x,986,z+45,306,505,h,m,7)
            box(x,730,z+45,47,8,h,tape if s==1 else black)
            box(x,729,z+25+h,305,9,9,cocoa if s==1 else moss)
            box(x,986,z+45+h,47,505,2,tape if s==1 else black)
            box(x+68,724,z+h-66,110,5,77,paper)
            for u in range(9):
                box(x+28+u*9,720,z+h-58,2+u%4,4,39,black)

# Swivel stool beside the bench.
for i in range(5):
    a = i*tau/5
    x,y = 1240+253*cos(a),-690+253*sin(a)
    tube([(1240,-690,-612),(x,y,-683)],22,carbon)
    cyl(x,y,-759,36,76,black,10)
cyl(1240,-690,-661,43,421,steel,6)
cyl(1240,-690,-279,243,83,black,21,64)
cyl(1240,-690,-223,244,10,moss,4,64)
cyl(1240,-690,-215,241,52,board,22,64)
# Close the cutaway only in first person. Godot forward is -Z, Blender +Y.
group('WalkShell')
for s in (-1,1):
    box(s*1910,605,927,765,24,154,board,9)
    box(s*1910,592,929,725,3,5,aqua,1)
box(0,-2250,-760,5400,60,2850,wall)
box(0,-2208,-758,5400,30,110,black)
box(0,-405,2080,5400,3710,35,carbon)
for s in (-1,1):
    box(s*2660,-1880,-760,80,760,2850,wall)
    box(s*2608,-370,-755,25,3690,110,carbon)
    for z in (1620,1650):
        box(s*2600,-370,z,36,3560,12,aqua)
    for y in range(-2100,1420,430):
        box(s*2607,y,-620,22,26,2100,carbon,4)
    for y in (-1490,-320,870):
        box(s*1090,y,2015,1560,147,64,black,14)
        box(s*1090,y,2008,1490,109,9,silk,4)
# Entry, fluted panel, louvres and intake controller.
box(-1320,-2172,-760,1150,82,2260,black,12)
box(-1320,-2119,-750,1050,37,2170,carbon,7)
box(-1320,-2097,553,648,15,518,rubber,6)
for j in range(10):
    box(-1320,-2080,583+49*j,612,33,13,tin,4)
tube([(-905,-2090,265),(-905,-2010,265),(-905,-2010,552),(-905,-2090,552)],19,steel,20)
for x in range(-445,2400,77):
    box(x,-2200,-640,44,53,2680,oak,4)
box(925,-2140,176,1640,100,1090,graphite,22)
box(925,-2079,793,1470,28,365,black,12)
for i in range(9):
    box(925,-2056,805+39*i,1440,53,13,tin,4)
box(920,-2074,268,1444,43,423,black,14)
for x in (-1,1):
    box(920+x*727,-2048,272,14,12,407,aqua,3)
# Wall-mounted service cabinets and cut aluminium pulls.
for s in (-1,1):
    for j in range(4):
        y = -1515+j*410
        box(s*2530,y,265,180,400,885,board,9)
        box(s*2431,y,280,22,370,858,moss if j==1 else carbon,7)
        box(s*2400,y-132,380,47,18,226,tin,6)
        for i in range(5):
            box(s*2414,y,940+24*i,9,285,9,black,3)
export('room.glb')
