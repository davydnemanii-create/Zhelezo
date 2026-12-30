"""Moving DDR5 and M2_1 components in millimetres, one pivot per mesh."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from geometry import *

slate = material('Sandblasted aluminium','485056',.66,.28)
edge = material('Chamfer','a4afb3',.77,.22)
navy = material('NVMe solder mask','164972',.24)
teal = material('Pull tab','26cabb',.15)
paper = material('Drive label','e3ebed')
group('Stick')
prism([(-66.65,0),(3.7,0),(3.7,4),(6.3,4),(6.3,0),(66.65,0),
       (66.65,6),(65,6),(65,9),(66.65,9),(66.65,31),(-66.65,31),
       (-66.65,9),(-65,9),(-65,6),(-66.65,6)],-.65,.65,board,.1,True)
for s in (-1,1):
    for start,end,n in ((-65,3,76),(7,65,68)):
        for i in range(n):
            box(s*.66,start+(i+.5)*(end-start)/n,.2,.06,.61,3.7,gold)
    for i in range(8):
        box(s*1.2,-54+i*15.4,9,1.1,12,15,rubber,.15)
    def fin(points,a,b,m):
        prism(points,min(a*s,b*s),max(a*s,b*s),m,.18,True)
    fin([(-66,10),(-60,6),(60,6),(66,10),(66,32),(39,32),(34,29),
         (-34,29),(-39,32),(-66,32)],1.8,2.85,black)
    fin([(-61,10),(-36,10),(-31,13),(31,13),(36,10),(61,10),(61,27),
         (40,27),(34,24),(-34,24),(-40,27),(-61,27)],2.84,3.1,slate)
    for j in (-1,1):
        for i in range(5):
            y=(38+i*5)*j
            fin([(y,10),(y+2,10),(y+6,28),(y+4,28)],3.08,3.42,carbon)
    for i in range(9):
        box(s*3.14,-17+i*2,15,.12,1,6,edge)
    box(s*3.14,11,18,.14,20,1.4,edge)
    for i in range(4):
        box(s*3.14,-36+i*24,7.6,.2,20,.45,tin)
for i in range(17):
    box(0,8*i-64,29,6.5,5,5.9 if abs(i-8)>4 else 4,carbon,.4)
box(0,0,32,6.6,59,1.2,black,.32)
text('DDR5    /    16 GB',0,0,33.23,3.6,silk,pi/2)

group('Latch')
prism([(-3,-3),(3,-3),(4,4),(2,10),(-2,10),(-5,6),(-3,5)],-3.3,3.3,carbon,.45,True)
for y in [-1,0,1]:
    box(0,y,10,5.9,.5,.45,tin,.1)
group('Port')
box(0,0,0,7,23,4.45,black,.25)
box(-2,0,4.4,3.5,22.4,1.1,carbon,.14)
for i in range(37):
    box(3.9,-9+i*.5,.2,1.2,.25,.27,tin)
cyl(-78,0,0,2.3,3.5,brass,.2)
box(-41,0,0,8,8,3.5,black,.45)
group('Clip')
cyl(0,0,0,1.7,2.5,black,.15)
box(2.1,0,1.3,7,3.6,1.8,carbon,.42)
box(4.1,0,3,1.2,2.9,.4,silk,.12)

# The edge connector is the pivot for insertion at 30 degrees.
group('Drive')
prism([(-80,-11),(-4,-11),(-4,-10),(0,-10),(0,5),(-5,5),(-5,6.6),
       (0,6.6),(0,10),(-4,10),(-4,11),(-80,11),(-80,2),(-78,1.6),
       (-77.4,0),(-78,-1.6),(-80,-2)],0,.85,navy,.08)
for i in range(40):
    y=-9.75+i*.5
    if not 4.9<y<6.7:
        for z in (-.05,.85):
            box(-1.7,y,z,3.3,.31,.05,gold)
for i in range(3):
    box(-16-i*22,0,.85,16,14,1.35,black,.24)
for i in range(76):
    x,y=rng.uniform(-75,-6),rng.choice([-1,1])*rng.uniform(7.5,10.3)
    box(x,y,.86,1,.48,.27,tin)
    box(x,y,.86,.62,.49,.3,rng.choice([ceramic,rubber]))
box(-43,0,2.2,59,18,.1,paper,.04)
box(-63,0,2.3,18,17,.05,navy)
text('1 TB',-63,0,2.36,5,paper)
text('NV3',-26,2,2.36,8,navy)
text('PCIe 4.0  x4   /   NVMe',-30,-5,2.36,2.1,black)
for i in range(30):
    box(-52+i*.44,0,2.3,rng.uniform(.09,.38),14,.035,black)
group('Shield')
box(0,0,0,98,23,3.3,slate,.75)
for i in range(6):
    box(0,-9.5+i*3.8,3.2,84,2.95,1.5,carbon,.34)
box(0,0,4.62,48,13,.45,black,.16)
text('M.2   SHIELD',0,0,5.1,5.9)
box(0,0,-1.1,71,18,1.1,tin,.14)
group('Bolt')
screw(0,0,0,2.55)
group('Film')
box(-3,0,0,77,18,.22,teal,.1)
box(-42,0,0,11,11,.22,teal,.08)
text('REMOVE   BEFORE   USE',0,0,.25,4,black)
text('<<<',-42,0,.25,4,black)
export('memory.glb')
