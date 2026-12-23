# Cuts the music symbols the coach needs out of Bravura (SIL Open Font License).
import os,sys
from PIL import Image,ImageDraw,ImageFont
SP=16
G=dict(clef=0xE052,tabclef=0xE06D,flat=0xE260,natural=0xE261,sharp=0xE262,whole=0xE0A2,half=0xE0A3,black=0xE0A4,
 slash=0xE101,slashwhole=0xE102,slashhalf=0xE103,rest1=0xE4E3,rest2=0xE4E4,rest4=0xE4E5,rest8=0xE4E6,rest16=0xE4E7,
 flag8up=0xE240,flag8down=0xE241,flag16up=0xE242,flag16down=0xE243,down=0xE610,up=0xE612,dot=0xE1E7,met=0xECA5,
 **{f"time{n}":0xE080+n for n in range(10)})
f=ImageFont.truetype(sys.argv[1],SP*4)
cells=[];x=2;H=0
for n,c in G.items():
    b=f.getbbox(chr(c),anchor="ls"); b=(b[0]-1,b[1]-1,b[2]+1,b[3]+1); w,h=b[2]-b[0],b[3]-b[1]
    cells.append((n,c,b,x,w,h)); x+=w+3; H=max(H,h)
colors=[(20,20,22),(214,84,0),(140,140,144),(236,236,232)]
im=Image.new("RGBA",(x,(H+3)*4),(0,0,0,0))
out=["-- Where each music symbol sits in glyphs.png. Sizes are in pixels, 16 to one staff space.","return {space=16, row=%d, glyphs={"%(H+3)]
for r,col in enumerate(colors):
    mask=Image.new("L",(x,H+3),0);d=ImageDraw.Draw(mask)
    for n,c,b,cx,w,h in cells: d.text((cx-b[0],-b[1]),chr(c),fill=255,font=f,anchor="ls")
    row=Image.new("RGBA",(x,H+3),col+(0,)); row.putalpha(mask); im.paste(row,(0,r*(H+3)))
for n,c,b,cx,w,h in cells: out.append(f"  {n}={{x={cx}, w={w}, h={h}, ox={b[0]}, oy={b[1]}}},")
out.append("}}")
D=os.environ["PC_SRC"]+"/coach/"
im.save(D+"glyphs.png"); open(D+"glyphs.lua","w").write("\n".join(out)+"\n"); print(im.size)
