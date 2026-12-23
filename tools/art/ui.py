from lib import *
from sprites import *
from PIL import ImageFont,ImageDraw,ImageFilter
import json
FD='fonts/'                                          # see README.md: the three OFL fonts go here
COL=dict(bone=(246,238,216),quiet=(176,178,190),dim=(104,106,124),dark=(14,13,24),ember=(255,150,64),gold=(255,212,98),teal=(118,226,192),ice=(156,208,255),red=(246,88,70),violet=(206,164,255))
order=['bone','quiet','dim','dark','ember','gold','teal','ice','red','violet']
def bake(path,size,k,h,asc,name):
    f=ImageFont.truetype(FD+path,size*k) if isinstance(size,int) else ImageFont.truetype(FD+path,round(size*k))
    g={};x=0;cells=[]
    for c in range(32,127):
        im=Image.new('L',(40*k,h*k),0);ImageDraw.Draw(im).text((4*k,asc*k),chr(c),fill=255,font=f,anchor='ls')
        a=np.array(im)[k//2::k,k//2::k]>127;adv=round(f.getlength(chr(c))/k);xs=np.where(a.any(0))[0]
        x0=min(4,xs[0]) if len(xs) else 4;w=max(adv+(4-x0),(xs[-1]+1-x0) if len(xs) else 1)
        cells.append(a[:,x0:x0+w]);g[c]=(x,w,x0-4,adv);x+=w+1
    M=np.zeros((h,x),bool)
    for c,a in zip(range(32,127),cells): M[:,g[c][0]:g[c][0]+a.shape[1]]=a
    A=np.zeros((h*len(order),x,4),np.uint8)
    for i,o in enumerate(order): A[h*i:h*i+h][M]=(*COL[o],255)
    Image.fromarray(A,'RGBA').save(name+'.png');return dict(h=h,asc=asc,g=g)
F={'big':bake('pressstart2p/PressStart2P-Regular.ttf',8,4,10,9,'font_big'),'body':bake('jersey10/Jersey10-Regular.ttf',1400/75,3,15,11,'font_body')}
def logo(text,font,size,name):
    f=ImageFont.truetype(FD+font,size);b=f.getbbox(text);w,h=b[2]-b[0]+16,b[3]-b[1]+20
    im=Image.new('L',(w,h),0);ImageDraw.Draw(im).text((8-b[0],6-b[1]),text,fill=255,font=f);m=np.array(im)>120
    Y=np.mgrid[0:h,0:w][0]/h
    face=np.where((Y<.5)[...,None],ramp((Y*2).clip(0,1),'fffbe2 ffe9a6 ffc95a f59a35',1),ramp(((Y-.5)*2).clip(0,1),'6b1a1c a82a22 e0562a ffa347',1))
    out=np.zeros((h,w,4),np.uint8);sh=lambda a,dy,dx:np.roll(np.roll(a,dy,0),dx,1)
    ex=np.zeros_like(m)
    for k in range(1,6): ex|=sh(m,k,0)
    o=ex|m
    for dy in(-1,0,1,2):
        for dx in(-2,-1,0,1,2): 
            q=sh(ex|m,dy,dx);o=o|q
    out[o]=(10,8,18,255);out[ex]=(72,18,34,255);e2=sh(m,1,0)|sh(m,2,0);out[e2]=(120,32,38,255);out[m,:3]=face[m];out[m,3]=255
    top=m&~sh(m,1,0);out[top]=(255,255,246,255);bot=m&~sh(m,-1,0);out[bot]=(92,22,30,255)
    left=m&~sh(m,0,1)&~top;out[left,:3]=(out[left,:3]*.5+127).astype(np.uint8)
    return out
# icons rendered as small solids, 16 or 24 pixels
def star(p,c,R,z):
    q=p-V(*c);a=np.arctan2(q[...,0],q[...,1]);r=np.hypot(q[...,0],q[...,1]);k=2*np.pi/5;a=np.abs((a+k/2)%k-k/2)
    x,y=r*np.sin(a),r*np.cos(a);return np.maximum((y*.35+x*.94-R*.42)*.9,np.abs(q[...,2])-z*(1.2-r/R))
PAL=dict(gold='6b3a10 a8661c e0a030 ffd45c fff2ae ffffff',off='15151f 23232f 33333f 454552 5a5a68',steel='262a36 4a5162 7f8a99 b9c4cb f2f6f6',bronze='3a1a10 6e3520 a85a34 dd9058 ffc894',ember='7a1f1b c83c1c f77a26 ffc04a fff2b0',teal='0b3a36 1b6b5e 38a88b 84e0bf e4fff2',ice='16305e 2f62a4 5ba2e0 a9dcff f4fdff',red='4a0c14 8c1a1e cf3a2c ff8060 ffd8b8',violet='2a1650 57349a 9562dc cfa4ff f6e8ff',bone=BONE)
def ic(sc,pal,w=16,s=7.4,cy=0,glow=None): return render(lambda p:[(sc(p),'m')],w,w,s,cy,{'m':(PAL[pal],.55,12)},glow=glow or {},turn=-.1)
pick=lambda p:np.maximum(smin(ell(p,(0,.42,0),(.92,.42,.5)),smin(cap(p,(0,.3,0),(0,-.78,0),.66,.10),cap(p,(-.5,.42,0),(.5,.42,0),.3),.2),.2),np.abs(p[...,2])-.16)
flame=lambda p:smin(ell(p,(0,-.35,0),(.55,.5,.4)),smin(cap(p,(-.12,0,0),(.10,.85,0),.34,.05),cap(p,(.28,-.2,0),(.46,.32,0),.2,.04),.1),.12)
skull=lambda p:np.maximum(np.maximum(smin(ell(p,(0,.22,0),(.72,.62,.6)),box(p,(0,-.45,.08),(.40,.32,.4),.12),.15),-np.minimum(ball(p,(-.3,.12,.55),.24),ball(p,(.3,.12,.55),.24))),-np.minimum(box(p,(-.14,-.62,.5),(.05,.2,.3)),box(p,(.14,-.62,.5),(.05,.2,.3))))
icons={}
def add(n,a): icons[n]=a
add('star',ic(lambda p:star(p,(0,0,0),1.0,.32),'gold'));add('staroff',ic(lambda p:star(p,(0,0,0),1.0,.32),'off'))
for n in('gold','ember','teal','ice','violet'): add('pick_'+n,ic(pick,n))
add('flame',ic(flame,'ember'));add('flameoff',ic(flame,'off'));add('skull',ic(skull,'bone'))
add('cursor',ic(lambda p:np.maximum(np.maximum(np.abs(p[...,1])*.8+p[...,0]*.6-.42,-.75-p[...,0]),np.abs(p[...,2])-.2),'gold'))
orb=lambda R:(lambda p:np.maximum(ball(p,(0,0,0),R),-9))
def node(pal,ring): return render(lambda p:[(ell(p,(0,0,0),(.78,.78,.4)),'m'),(tor(p,(0,0,0),.86,.20),'r')],24,24,10,0,{'m':(PAL[pal],.6,14),'r':(PAL[ring],.6,12)})
for n in('ember','teal','ice','violet'): add('node_'+n,node(n,'steel'))
add('node_off',node('off','off'));add('node_done',node('gold','gold'))
def bnode(pal,ring): return render(lambda p:[(tor(p,(0,0,0),.98,.16),'r'),(skull(p*1.0-V(0,.02,.0)),'m')],32,32,12.5,0,{'m':(PAL[pal],.5,12),'r':(PAL[ring],.6,12)})
add('boss_on',bnode('bone','red'));add('boss_done',bnode('gold','gold'));add('boss_off',bnode('off','off'))
# badges: a medal with a pixel glyph pressed into it
G=dict(note='..##.... ..####.. ..#..##. ..#...#. ..#..... .##..... ###..... ##......',hand='.#.#.#.. .#.#.#.# .#.#.#.# .#####.# #######. .######. ..####.. ..####..',seven='.######. .######. .....##. ....##.. ...##... ..##.... ..##.... ..##....',
 bolt='....##.. ...##... ..##.... .######. ...##... ..##.... .##..... .#......',tri='...##... ...##... ..#..#.. ..#..#.. .#....#. .#....#. #......# ########',crown='........ #..##..# #..##..# ##.##.## ######## ######## ........ ########',
 cal='.#....#. ######## #......# #.##.#.# #......# #.#.##.# #......# ########',clock='..####.. .#....#. #...#..# #...#..# #...##.# #......# .#....#. ..####..',eye='........ ..####.. .#....#. #..##..# #..##..# .#....#. ..####.. ........',
 anvil='........ ######## .####### ..#####. ...###.. ...###.. ..#####. .#######',bell='...##... ..####.. .######. .######. .######. ######## ........ ...##...',crow='........ #......# ##....## ###..### .######. ..####.. ...##... ...##...')
def medal(g,pal):
    a=render(lambda p:[(np.maximum(cyl(np.stack([p[...,0],p[...,2],p[...,1]],-1),(0,0,0),.98,.12,.05),-ell(p,(0,0,.5),(.80,.80,.46))),'m')],24,24,11.2,0,{'m':(PAL[pal],.5,12)})
    rows=G[g].split();hi=hexc(PAL[pal])[-1] if pal!='off' else V(96,96,110);lo=hexc(PAL[pal])[0]
    for y,r in enumerate(rows):
        for x,c in enumerate(r):
            if c=='#': a[9+y,9+x]=(*lo.astype(int),255)
    for y,r in enumerate(rows):
        for x,c in enumerate(r):
            if c=='#': a[8+y,8+x]=(*hi.astype(int),255)
    return a
for g in G: add('b_'+g,medal(g,'gold'));add('b_'+g+'_off',medal(g,'off'))
for i,t in enumerate(('Reaper','Guitar','Practice')): add(f'logo{i+1}',logo(t,'metalmania/MetalMania-Regular.ttf',64,''))
# hero face for the talk box, cropped from the idle frame, larger
# pack
Wd=512;x=y=rowh=0;pos={};items=sorted(icons.items(),key=lambda k:-k[1].shape[0]);cv=np.zeros((1024,Wd,4),np.uint8)
for n,a in items:
    h,w=a.shape[:2]
    if x+w>Wd: x=0;y+=rowh+1;rowh=0
    cv[y:y+h,x:x+w]=a;pos[n]=(x,y,w,h);x+=w+1;rowh=max(rowh,h)
cv=cv[:y+rowh];Image.fromarray(cv,'RGBA').save('icons.png')
with open('art.lua','w') as o:
    o.write('-- Where each picture sits. Made together with the PNG files in this folder.\nreturn {\nicons={\n')
    for n,(a,b,c,d) in sorted(pos.items()): o.write(f'  {n}={{{a},{b},{c},{d}}},\n')
    o.write('},\nactors={hero={0,0,84,88}, rhythm={0,88,104,104}, dyads={0,192,104,104}, lead={0,296,132,104}, theory={0,400,104,104}},\nrows={'+', '.join(f'{n}={i}' for i,n in enumerate(order))+'},\nrgb={'+', '.join(f'{n}={{{",".join(map(str,COL[n]))}}}' for n in order)+'},\nfonts={\n')
    for n,f in F.items():
        o.write(f'  {n}={{h={f["h"]}, asc={f["asc"]}, g={{\n')
        for c,(a,b,cc,d) in f['g'].items(): o.write(f'    [{c}]={{{a},{b},{cc},{d}}},'+('\n' if c%6==0 else ''))
        o.write('}},\n')
    o.write('}}\n')
print(cv.shape,{n:f['h'] for n,f in F.items()})
