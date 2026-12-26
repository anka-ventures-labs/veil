"""Draws what bones.gd wrote: each motion from the side and from the front, ten moments of it."""
import json,sys
from PIL import Image,ImageDraw
d=json.load(open(sys.argv[1])); W=140;H=205;sc=96
L=[("Pelvis","Spine2",'k'),("Spine2","Neck",'k'),("Neck","Head",'k')]
for s,c in(("L",(200,60,40)),("R",(30,90,200))): L+=[("Neck",s+" UpperArm",c),(s+" UpperArm",s+" Forearm",c),(s+" Forearm",s+" Hand",c),("Pelvis",s+" Thigh",c),(s+" Thigh",s+" Calf",c),(s+" Calf",s+" Foot",c),(s+" Foot",s+" Toe0",c)]
im=Image.new('RGB',(W*20,H*len(d)),'white'); g=ImageDraw.Draw(im)
for r,(n,fr) in enumerate(d.items()):
    for v in (0,1):
        y0=r*H+H-14
        for k,f in enumerate(fr):
            x0=(k+10*v)*W+W//2
            P=lambda b:(x0+(-f[b][2] if v==0 else f[b][0])*sc,y0-f[b][1]*sc)
            g.line([(k+10*v)*W,y0,(k+10*v)*W+W,y0],fill=(200,200,200))
            for a,b,c in L:
                if a in f and b in f: g.line([P(a),P(b)],fill=(0,0,0) if c=='k' else c,width=4)
            x,y=P("Head"); g.ellipse([x-9,y-20,x+9,y+2],outline=(0,0,0),width=2)
        g.text((4+v*W*10,r*H+4),n+(" side (faces right)" if v==0 else " front"),fill=(0,0,0))
im.save(sys.argv[2])
