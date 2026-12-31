"""240 mm closed loop, socket at origin. Dimensions in mm."""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from geometry import *

glow = material('AIO ring','19e6a1',.15,.21)
fin = material('Vanes','596573',.29,.28)
def ring(x,y,z,r,m,d=1.5):
    tube([(x+r*cos(i*tau/72),y+r*sin(i*tau/72),z) for i in range(73)],d,m)

group('Pump')
cyl(0,0,7.55,26,5,copper,1)
box(0,0,12.5,72,69,3,carbon,1.4)
for x in (-31,31):
    for y in (-29,29):
        cyl(x,y,15.5,4.3,9,tin,.7)
        screw(x,y,24.5,3.5)
for z,r,h,m in [(15,33,9,black),(24,32,33,carbon),(57,33,6,black),(63,31,3,tin),(66,30,2,black)]:
    cyl(0,0,z,r,h,m,.8,72)
for z in (25,29,33,37,41,45,49,53):
    ring(0,0,z,32,black,.65)
ring(0,0,68,27,glow)
ring(0,0,68,24,glow,.38)
text('BIOSed',0,0,68.2,9,silk)
for y in (-10,10):
    tube([(27,y,39),(39,y,39),(43,y,44),(43,y,55)],7.8,black,24)
    cyl(43,y,54,8,7,tin,.9)
    cyl(43,y,57,8.2,2,black,.3)

group('Radiator')
box(0,0,0,277,120,27,board,3)
for x in range(-119,120,2):
    box(x,0,27,.7,113,1,fin)
for y in (-58,58):
    box(0,y,26,271,4,2,carbon,.5)
for x in (-129,129):
    box(x,0,27,16,113,2,black,.8)
for x in (-60,60):
    cyl(x,0,28,56,1,rubber)
    ring(x,0,40,57,carbon,2.4)
    ring(x,0,50,57,glow,1.6)
    for s in (-1,1):
        for t in (-1,1):
            box(x+s*51,t*51,28,17,17,24,black,3)
            screw(x+s*52,t*52,52,3.7)
        box(x,s*59,28,116,2,24,black,.7)
        box(x+s*59,0,28,2,116,24,black,.7)
for y in (-11,11):
    cyl(-129,y,28,7.5,14,black,.7)
    cyl(-129,y,37,8,4,tin,.34)

group('Rotor')
for k in range(9):
    a = k*tau/9
    blade = [(14,-.16),(28,-.21),(45,-.13),(55,.02),(54,.36),(45,.31),(28,.24),(14,.38)]
    vs = [(r*cos(a+b),r*sin(a+b),b*17+h) for h in (0,2) for r,b in blade]
    mesh(vs,[tuple(reversed(range(8))),tuple(range(8,16))]+
         [(i,(i+1)%8,(i+1)%8+8,i+8) for i in range(8)],fin,.52)
cyl(0,0,-8,17,17,black,.75)
ring(0,0,9,14,glow,.8)
text('B',0,0,9.2,13,silk)
export('cooling.glb')
