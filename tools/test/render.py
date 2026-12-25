# Turns recorded drawing calls into PNGs: render.py WIDTH HEIGHT file.txt ...
import sys,glob
from PIL import Image,ImageDraw,ImageFont
import os
R=os.environ['PC_SRC']+'/coach/'
I={20:R+'symbols.png',11:R+'glyphs.png',12:R+'art/bg0.png',13:R+'art/bg1.png',14:R+'art/bg2.png',15:R+'art/bg3.png',21:R+'art/bg4.png',16:R+'art/actors.png',17:R+'art/icons.png',18:R+'art/font_big.png',19:R+'art/font_body.png'}
I={k:Image.open(v).convert('RGBA') for k,v in I.items()}
F=(glob.glob("/usr/share/fonts/truetype/liberation*/LiberationSans-Regular.ttf")+glob.glob("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"))[0]
W,H=int(sys.argv[1]),int(sys.argv[2])
for n in sys.argv[3:]:
    W,H=int(sys.argv[1]),int(sys.argv[2])
    window=im=Image.new("RGBA",(W,H));d=ImageDraw.Draw(im,"RGBA")
    def box(x,y,w,h,c):
        x,y,w,h=map(round,(x,y,w,h))
        if w<1 or h<1 or x>=W or y>=H or x+w<=0 or y+h<=0: return
        if c[3]==255: d.rectangle([x,y,x+w-1,y+h-1],fill=c)
        else:
            t=Image.new('RGBA',(w,h),c);im.alpha_composite(t.crop((max(0,-x),max(0,-y),w,h)),(max(0,x),max(0,y)))
    for l in open(n):
        p=l.rstrip("\n").split("\t")
        if p[0]=="D":                                     # drawing goes to a picture, or back to the window
            if int(p[1])>=0: im=I[int(p[1])]=Image.new("RGBA",(int(p[2]),int(p[3])))
            else: im=window
            (W,H),d=im.size,ImageDraw.Draw(im,"RGBA");continue
        if p[0]=="B":
            i,mode=int(p[1]),int(p[2]);a=float(p[3].split()[3]);sx,sy,sw,sh,dx,dy,dw,dh=map(float,p[4:12])
            gl=I[i].resize((max(1,round(dw)),max(1,round(dh))),Image.NEAREST if mode&4 else Image.BILINEAR,box=(sx,sy,sx+sw,sy+sh))
            if a<1: gl.putalpha(gl.getchannel('A').point(lambda v:int(v*a)))
            x,y=round(dx),round(dy)
            if x<0 or y<0: gl=gl.crop((max(0,-x),max(0,-y),gl.width,gl.height));x,y=max(0,x),max(0,y)
            if x<W and y<H and gl.width>0 and gl.height>0: im.alpha_composite(gl,(x,y))
            continue
        c=p[1].split();c=tuple(map(int,c[:3]))+(int(float(c[3])*255),)
        if p[0]=="R":
            x,y,w,h=map(float,p[2:6]);box(x,y,w,h,c)
        elif p[0]=="L": d.line(list(map(float,p[2:6])),fill=c)
        elif p[0]=="T": d.polygon(list(map(float,p[2:])),fill=c)
        elif p[0]=="S": d.text((float(p[2]),float(p[3])),p[6],fill=c,font=ImageFont.truetype(F,int(float(p[4])*0.88)))
    im.convert("RGB").save(n[:-4]+".png")
