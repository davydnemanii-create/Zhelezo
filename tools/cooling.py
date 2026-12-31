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
# 240L Core workshop finish: lower dual-chamber housing, offset elbows,
# broad translucent vanes and a rolled aluminium radiator surround.
alloy = material('Bead blasted aluminium','89949c',.75,.34)
ice = material('Frosted rotor','becadb',.14,.38)
glass = material('Smoked cap','171529',.43,.18)
group('CorePump')
box(0,0,7.55,52,52,5,copper,2.3)
box(0,0,12,78,71,4,alloy,1.9)
for x in (-31,31):
    for y in (-29,29):
        cyl(x,y,16,5,7,black,.8)
        screw(x,y,23,3.8)
for z,r,h,m in [(16,35,9,black),(25,34,3,alloy),(28,35,14,carbon),
                (42,34,7,black),(49,33,4,alloy),(53,31,1.5,glass)]:
    cyl(0,0,z,r,h,m,.65,72)
for j in range(48):
    a = j*tau/48
    box(35*cos(a),35*sin(a),29,1.5,2,11,black,.5,a)
for s in (-1,1):
    y = s*11
    tube([(26,y,32),(40,y,32),(45,y,37),(45,y,43)],7,black,24)
    cyl(45,y,42,7.5,6,alloy,.6)
    for z in (42.5,45.5):
        ring(45,y,z,7.6,black,.42)
ring(0,0,54,30,glow,.72)
hexagon = [(19*cos(j*tau/6),19*sin(j*tau/6),54.65) for j in range(7)]
tube(hexagon,1.15,glow)
text('CORE',0,0,54.8,7.6,silk)

group('CoreRadiator')
box(0,0,0,277,119.6,27.2,carbon,3.2)
for x in range(-118,120,2):
    box(x,0,27.2,.6,113,1.2,tin)
for s in (-1,1):
    box(0,58*s,1,268,3,26,alloy,1)
    box(s*129,0,24,17,115,5,black,2)
    for j in range(-8,9):
        box(s*131,5*j,29,7,1,1,alloy,.28)
    for j in range(-9,10):
        box(13*j,s*59.8,8,8,1,11,black,.45)
for x in (-60,60):
    cyl(x,0,28,57,1,rubber)
    for s in (-1,1):
        box(x,s*59,28,119,2,24,carbon,.6)
        box(x+59*s,0,28,2,119,24,carbon,.6)
        for t in (-1,1):
            box(x+s*50,t*50,28,19,19,24,black,3)
            screw(x+s*52,t*52,52,3.5)
            tube([(x+s*52,t*41,51),(x+s*40,t*53,51)],2,alloy)
    ring(x,0,49,57,alloy,1.7)
    ring(x,0,31,57,black,2)
for y in (-11,11):
    cyl(-129,y,28,7.5,12,black,.7)
    cyl(-129,y,37,8,4,alloy,.34)

group('CoreRotor')
for k in range(7):
    a = k*tau/7
    profile = [(15,-.26),(31,-.36),(46,-.29),(55,-.1),(55,.32),(48,.4),
               (37,.26),(27,.28),(15,.49)]
    n = len(profile)
    mesh([(r*cos(a+b),r*sin(a+b),b*16+h) for h in (0,1.8) for r,b in profile],
         [tuple(reversed(range(n))),tuple(range(n,2*n))]+
         [(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)],ice,.45)
    tube([(r*cos(a+b),r*sin(a+b),b*16+2) for r,b in profile[1:5]],.9,glow)
cyl(0,0,-8,19,18,glow,.8)
cyl(0,0,10,16,1.5,glass,.5)
ring(0,0,11.5,13,alloy,.6)
text('240L',0,0,11.65,7,silk)
export('cooling.glb')
