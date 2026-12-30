"""Blender --background --factory-startup --python tools/room.py"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from geometry import *

oak = material('Oiled oak','975836')
felt = material('Workbench','214443',0,.78)
rule = material('Mat print','689088')
orange = material('Enamel','e88b35',.16)
boxboard = material('Kraft','b48050')
paper = material('Label','f4e9cb')
tape = material('Packing tape','d2a365',0,.26)
white = material('Shell','ecede2',.12,.26)
aqua = material('LED','5bffdb')
screen = material('LCD','14252c',.09,.3)
group('Desk')
box(0,0,-45,1820,1340,45,oak,9)
for y in range(-615,633,164):
    box(0,y,.04,1800,.75,.1,cocoa)
# ESD mat, edge stitching and printed ruler.
box(0,-151,.1,1136,564,5,black,2)
box(0,-151,5,1133,561,1,felt,.42)
grid = material('Mat grid','2b5150',0,.84)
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
# Rear work surface with a monitor, keyboard and mouse.
box(-440,285,1,228,111,9,carbon,4)
box(-440,290,8,37,34,123,black,3)
group('Monitor',(-440,245,120))
box(-440,245,15,382,21,210,black,6)
box(-440,234,23,370,3,196,screen,1)
box(-286,233,18,8,2,2,aqua)
group('Tools')
box(-379,131,0,298,91,10,black,4)
for j in range(5):
    for i in range(16):
        if j==0 and 4<i<11:
            continue
        width = 125 if i==4 and j==0 else 16
        x=-514+i*18+(54 if width>20 else 0)
        box(x,97+j*17,10,width,15,7,orange if i==0 and j==4 else carbon,2)
        if width<20:
            box(x-2,98+j*17,17,4,1,.25,tin)
for r,h,m in [(24,10,black),(22,15,carbon),(18,19,carbon)]:
    box(-175,134,0,2*r,32+2*r,h,m,h*.45)
box(-175,155,18,6,15,4,black,2)
tube([(-175,172,4),(-172,191,6),(-161,203,6),(-144,221,5),(-149,246,6),(-230,312,4),(-376,308,4)],1.7,black)
# Offset keyboard clear of the mat.
for vertices, _, _ in parts['Tools'][1].values():
    vertices[:] = [(x-65,y*.84+88,z) for x,y,z in vertices]
# Tools, screw dish, precision driver, pliers and loose fasteners.
for x in (-658,-616):
    tube([(x,-170,10),(x,21,10)],4,steel)
    tube([(x,-54,10),(x,38,10)],12,black)
    for j in range(8):
        tube([(x,-49+j*10,10),(x,-43+j*10,10)],12.5,carbon)
    tube([(x,28,10),(x,40,10)],13,orange)
    tube([(x,-175,10),(x,-161,10)],3,rubber,6)
cyl(-637,-292,1,59,8,carbon,3,64)
cyl(-637,-292,9,54,1,black,0,64)
for i in range(14):
    a=i*2.4
    d=10+2.8*i
    screw(-637+cos(a)*d,-292+sin(a)*d,10,5)
for i in range(5):
    tube([(600+i*8,-341,6),(600+i*8,-215,6),(612+i*8,-201,6),(643+i*8,-201,6)],3.3,tin)
box(616,-276,0,54,39,13,orange,4)
group('Pliers')
for s in (-1,1):
    tube([(639+s*14,-65,8),(639+s*5,-117,10),(639-s*22,-164,12)],6,tin)
    tube([(639+s*22,-158,12),(639+s*31,-186,12),(639+s*29,-221,12),(639+s*25,-243,12)],11,black)
    tube([(639+s*22,-154,12),(639+s*27,-169,12)],12,orange)
screw(639,-128,14,9)
for vertices, _, _ in parts['Pliers'][1].values():
    vertices[:] = [(x,y+130,z) for x,y,z in vertices]
# Parcel tray and storage drawers.
group('Dispatch')
box(287,268,0,752,258,11,carbon,5)
box(287,268,10,740,246,4,black,1)
for x in (-84,658):
    box(x,268,10,7,254,28,carbon,2)
for i in range(6):
    box(23+i*105.6,268,14,2,240,1,carbon)
for i, name in enumerate(['PSU','MB','CPU','FAN','GPU','RAM','SSD']):
    text(name,-30+i*105.6,161,14.2,15,tin)
for i in range(9):
    x = -118+i*97
    box(x,472,0,96,118,86,carbon,3)
    box(x,410,6,89,9,74,black,2)
    box(x,395,41,65,25,7,tin,2)
    box(x,403,16,46,2,14,cream)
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
group('Vintik')
box(0,0,29,97,66,65,white,22)
box(0,-25,37,85,24,49,rubber,11)
box(0,-2,3,62,47,30,orange,12)
cyl(0,0,0,19,6,carbon,2)
for s in (-1,1):
    box(s*47,0,44,13,35,33,orange,6)
    box(s*38,-3,8,13,26,23,white,6)
    cyl(12*s,4,93,3,2,tin)
tube([(27,6,88),(34,6,112)],1.7,carbon)
cyl(34,6,110,5,8,orange,3)
group('Eyes',(0,-38,62))
for s in (-1,1):
    box(s*17,-38,53,10,4,18,aqua,2)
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
for x in range(-68,5,6):
    for z in range(9,80,6):
        box(x,-70,z,4,1,4,carbon)
box(41,-71,22,43,3,30,rubber,1)
for x in (31,41,51):
    box(x,-73,31,2,3,10,tin)
box(42,-71,60,28,4,15,orange,1)
export('room.glb')
