"""Generate movable cable ends and sleeved runs. Units are mm relative to the socket."""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from geometry import *

jacket = material('Woven nylon', '333d48', .15, .68)
edge = material('Cable stripe', '597783', .14, .52)
clip = material('Latch', 'b4bec7', .38)
yellow = material('Sense pins', 'edb65d', .42)


def harness(name, columns, split, dx, dy, rise, vertical=False, sense=False):
    group(name)
    pitch = 3 if sense else 4.2
    length = pitch*columns
    # The local plug axis is +Z. Its mating face points down into the board.
    for start, end in ([(0,split),(split,columns)] if split else [(0,columns)]):
        x = (start+end-columns)*pitch/2
        box(x,0,0,(end-start)*pitch-.12,pitch*2+.3,12,ink,.32)
        box(x,0,10,(end-start)*pitch-.18,pitch*2+1,2,carbon,.22)
    box(0,-pitch-1,3,6,1.3,9,clip,.23)
    box(0,-pitch-1,3,6,2.8,1,black,.16)
    if sense:
        box(0,pitch+1,-2,10,2,7,black,.18)
        for k in range(4):
            box(k*2-3,pitch+1,-2.1,1,1,.22,yellow)
    for i in range(columns):
        for j in (-1,1):
            x,y = (i-(columns-1)/2)*pitch,j*pitch/2
            box(x,y,-5,pitch-.85,pitch-.85,5,carbon,.24)
            cyl(x,y,-5.1,.81,.18,brass,n=12)
            cyl(x,y,-5.15,.56,.17,black,n=12)
            cyl(x,y,11.6,1.36,1.4,rubber,.12,12)
    group(name+'Run')
    # Follow a continuous bend back through the case cutout.
    for i in range(columns):
        for j in (-1,1):
            x,y = (i-(columns-1)/2)*pitch,j*pitch/2
            extent = rise+y
            path = [(x,y,12),(x,y,extent*.48)]
            for k in range(21):
                t = k/20
                u = t*t*(3-2*t)
                path.append((x*(1-.33*u)+dx*u,y+dy*u,extent*(.5+.5*sin(pi*t))))
            path += [(x*.67+dx,y+dy,-21)]
            tube(path,1.12 if not sense else .92,edge if i%4==0 else jacket,8)
    if vertical:
        for key in [name,name+'Run']:
            for points, _, _ in parts[key][1].values():
                points[:] = [(-y,x,z) for x,y,z in points]


ink = material('Plug shell','272d34',.12)
harness('Main',12,0,-34,-39,52,True)
harness('EPS',4,2,-7,17,39)
harness('Aux',2,0,-6,17,35)
harness('PCI',4,3,160,-15,82)
harness('Gen5',6,0,93,-15,92,sense=True)
# JFP1 has no pin 10. The upper row carries the power LED and switch.
group('JFP')
box(0,0,0,12.7,5.08,2,black,.14)
for k in range(9):
    x = (k//2-2)*2.54
    y = -1.27 if k%2==0 else 1.27
    box(x,y,2,.59,.59,5,gold,.08)
    text(str(k+1),x,3.6 if k%2 else -3.6,.3,1.15,silk)
text('JFP1',0,6,.3,2.4,silk)
for index, name in enumerate(['Switch','Lamp','Reset','Disk']):
    group(name)
    box(0,0,0,4.98,2.42,7.4,black,.15)
    for s in (-1,1):
        box(s*1.27,0,7.4,1.25,1.22,.14,rubber)
        box(s*1.27,0,0,1.1,1.1,.1,brass)
        box(s*1.27,0,7.55,.66,.66,.2,clip)
    if index%2:
        text('+',-1.26,-.85,7.45,.96,yellow)
        text('-',1.26,-.85,7.45,.96,silk)
    group(name+'Run')
    sign = -1 if index>=2 else 1
    for s in (-1,1):
        x = s*1.27
        tube([(x,0,7.6),(x,0,10),(x,sign*2,13),(x,sign*6,15),
              (x+5,sign*10,15),(x+15,sign*11,12),(x+29,sign*12,7),
              (x+35,sign*12,-13)],.53,edge if s==1 else jacket,10)
export('power.glb')
