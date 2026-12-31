"""Rear service view. Millimetres, ports face +Z. Gameplay positions in rear.gd."""
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from geometry import *

slate = material('Steel powder coat','3b444c',.38)
frost = material('White enamel','dadfe3',.21)
teal = material('Mint','57ecd2')
amber = material('Amber','ff9e40')
red = material('USB 10','cc4940')
cord = material('Soft cable','24282d',0,.68)
blue2 = material('Ethernet','417bd2')
felt = material('Workbench','214443',0,.78)
grid = material('Mat grid','2b5150',0,.84)
rule = material('Mat print','689088')
group('Mat')
box(0,0,-54,1150,810,5,felt,2)
for i in range(-25,26):
    box(i*20,0,-49,.4,810,.12,grid)
    box(0,i*20,-49,1150,.4,.16,grid)
for side in (-1,1):
    box(0,side*211,-48.7,720,1,.12,rule)
for i in range(-60,61):
    box(i*5,205,-48.7,.5,8 if i%10==0 else 3,.12,rule)

def vent(x,y,w,h):
    box(x,y,1,w,h,1,rubber,2)
    for i in range(int(h/5)):
        for j in range(int(w/5)-1):
            cyl(x-w/2+4+j*5+i%2*2.3,y-h/2+2+i*5,2,1.95,.4,slate,0,6)

for n,m in enumerate([slate,frost]):
    group('Shell'+str(n))
    box(-90,4,-47,226,386,48,m,6)
    for x in [-197,17]:
        box(x,4,1,10,374,2,m,1)
        for y in [-173,-39,177]:
            screw(x,y,3,3)
    for y in [189,-182]:
        box(-90,y,1,202,5,2,m,1)
    vent(-58,109,125,128)
    cyl(-58,109,3,53,1,rubber,n=64)
    for j in range(9):
        a=j*tau/9
        box(-58+30*cos(a),109+30*sin(a),4,41,15,1,carbon,.4,a+.5)
    cyl(-58,109,5,17,2,black,.8)
    for r in range(14,56,6):
        tube([(-58+r*cos(a*tau/64),109+r*sin(a*tau/64),7) for a in range(65)],1.1,m)
    for s in [-1,1]:
        tube([(-111,109+s*53,8),(-5,109-s*53,8)],1.35,m)
        for t in [-1,1]:
            screw(-58+t*53,109+s*53,8,2.7)
    for i in range(4):
        y = -14-21*i
        box(-108,y,1,151,18,2,black,1)
        for j in range(16):
            box(-170+j*8,y,3,5,12,.8,slate,.5)
        screw(-178,y,3,2.1)
    vent(-9,-44,33,84)
    box(-98,-138,1,163,93,2,rubber,2)
    box(-161,95,1,56,176,2,rubber,2)

def hdmi(x,y,z):
    for d,m in [(0,steel),(1.3,rubber)]:
        prism([(x-9+d,y+4-d),(x-9+d,y-1),(x-6+d,y-5+d),
               (x+6-d,y-5+d),(x+9-d,y-1),(x+9-d,y+4-d)],z+d,z+1.5+d,m,.3)
    box(x,y,z+2.8,13,1,.55,carbon)
    for j in range(15):
        box(x-5.6+j*.8,y,z+3.4,.35,.8,.2,gold)

group('Board')
box(-161,95,3,53,172,2,carbon,1.3)
box(-161,95,5,50,169,.6,black,.3)
text('I / O',-161,175,6,5)
box(-163,164,6,17,7,1,steel,.55)
box(-163,164,7,15,5,1,rubber)
text('DP',-145,164,6,3.4)
hdmi(-161,147,6)
text('HDMI',-161,136,6,4.3)
for k in range(3):
    for x in (-174,-149):
        y=115-k*24
        box(x,y,6,17,10,2,steel,.7)
        box(x,y,8,15,8,1,rubber,.45)
        box(x,y+1,9,13.6,2.5,.6,red if k==0 else blue,.15)
        for j in range(4):
            box(x+j*3-4.5,y+1,9.6,1,1,.1,gold)
    text('USB   '+('10' if k==0 else '5'),-161,y-10,6,3.7)
box(-161,41,6,19,16,2,tin,.65)
box(-161,41,8,16,13,1,rubber,.6)
for j in range(8):
    box(-166.6+j*1.6,38,9,.7,4,1,gold)
for s in [-1,1]:
    cyl(-161+s*19,41,6,3.8,4,brass,.3,8)
    cyl(-161+s*19,41,10,2,2,black)
    box(-161+s*6,47,9,3,2,1,amber if s==1 else teal)
text('LAN',-161,29,6,4.2)
for j,m in enumerate([red,teal,blue]):
    cyl(-176+j*15,18,6,5,2,m,.25)
    cyl(-176+j*15,18,8,3.6,1,rubber)

group('Graphics')
box(-108,-24,4,150,39,2,tin,2)
box(-108,-24,6,144,35,1,carbon,1)
hdmi(-143,-14,7)
text('HDMI',-143,-25,7.1,4.3)
for i in range(3):
    x=-113+i*27
    box(x,-14,7,20,9,1,tin,.7)
    box(x,-14,8,17,6,1,rubber)
    text('DP',x,-25,7.2,4)
for j in range(23):
    box(-174+j*6,-35,7,3,8,1,rubber,.5,.36)
text('GPU',-170,-16,7.1,6,teal)

group('Supply')
box(-98,-138,3,157,89,1.8,black,2)
for x in [-171,-25]:
    for y in [-177,-99]:
        screw(x,y,5,2.7)
for j in range(13):
    for i in range(12):
        cyl(-164+i*5+j%2*2.4,-167+5.1*j,5,2.5,1,carbon,0,6)
        cyl(-164+i*5+j%2*2.4,-167+5.1*j,6,1.9,.1,rubber,0,6)
box(-69,-143,5,36,28,2,slate,2)
prism([(-84,-154),(-54,-154),(-54,-137),(-60,-132),(-78,-132),(-84,-137)],7,8,rubber,.7)
for x,y in [(-78,-147),(-60,-147),(-69,-138)]:
    box(x,y,8,2,6,4,steel,.3)
text('AC IN',-69,-165,5.1,5)
text('POWER',-41,-114,5.1,4.4)
text('100 - 240 V',-73,-115,5.1,4.7)
box(-36,-143,5,21,32,3,carbon,1.5)

group('Monitor')
box(148,105,-40,212,149,30,black,6)
box(148,102,-10,188,118,10,carbon,5)
box(148,104,0,178,106,3,black,3)
for j in range(30):
    box(65+j*5.7,145,3,3,11,1,trace,.4)
text('DISPLAY',148,129,3.1,8,tin)
box(148,80,3,46,65,7,carbon,4)
box(148,36,3,28,90,10,slate,3)
box(148,-10,0,144,18,15,black,5)
for x in [132,164]:
    for y in [66,102]:
        screw(x,y,10,2.6)
hdmi(90,92,4)
text('HDMI IN',90,78,4,5)
box(207,92,4,24,31,2,carbon,2)
text('POWER',207,117,4,5)
cyl(207,64,3,6,5,rubber)
text('AC',222,64,4,5)
group('Strip')
box(146,-134,-42,219,72,45,silk,9)
box(146,-134,3,209,62,3,tin,6)
for x in [76,126,176]:
    for r,z,m in [(23,6,black),(21,7,carbon),(18,8,black)]:
        cyl(x,-134,z,r,1,m,.3,48)
    for s in [-1,1]:
        cyl(x+9.5*s,-134,9,3,1,rubber)
        box(x,-134+16*s,9,5,4,1,brass,.4)
box(225,-134,6,28,38,3,rubber,3)
tube([(255,-134,-20),(281,-134,-21),(331,-151,-22),(410,-154,-25)],4,cord)
for key,m in [('Switch',black),('Filter',red),('Screen',black)]:
    group(key)
    box(0,0,-4,17,26,9,m,2)
    text('I',0,6,5.1,7)
    text('O',0,-6,5.1,6)
    box(0,10,5,10,1,.3,teal)
for key,w,d,m in [('HDMI',19,11,carbon),('USB',15,9,black),('Stick',16,9,amber),
                  ('LAN',14,13,blue2),('IEC',31,22,black),('Plug',29,29,cord)]:
    group(key)
    if key=='Plug':
        for x in [-9.5,9.5]:
            cyl(x,0,-17,2.4,18,steel,.25)
        cyl(0,0,0,17,19,cord,2)
    else:
        box(0,0,-10,w-3,d-2,11,steel,.7)
        box(0,0,-10.2,w-5,d-4,.3,rubber)
    box(0,0,0,w,d,24,m,2)
    for j in range(4):
        box(0,0,5+j*3,w+1,d+1,1.4,m,.45)
    box(0,0,24,w-4,d-3,1,slate if key!='Stick' else black,.5)
    if key!='Stick':
        box(0,d*.5-1.2,24,w*.45,1.15,.8,teal,.16)
    if key!='Stick':
        cyl(0,0,24,3.4,9,cord,.35)
    else:
        text('OS',0,0,25.1,4,silk)
export('rear.glb')
