from lib import *
import sys
def stars(img,n,seed,maxy,cols):
    r=np.random.RandomState(seed)
    for _ in range(n):
        x,y=r.randint(0,W),int(maxy*r.rand()**1.4);c=cols[r.randint(len(cols))]
        img[y,x]=(*c,255)
        if r.rand()<.06:
            for dx,dy in((1,0),(-1,0),(0,1),(0,-1)):
                if 0<=x+dx<W and 0<=y+dy<H: img[y+dy,x+dx]=(*(np.array(c)*.55),255)
def cabinet(img,x,y,w,h,seed,lit=(255,170,80),body='0b0d14 141824 1f2636 2c3850 46587a',rim=(255,178,96)):
    """an amplifier stack standing like a stone"""
    r=np.random.RandomState(seed);cols=hexc(body)
    n=noise(h,w,h/5,w/5,seed)
    v=.35+n*.25-np.linspace(0,.25,h)[:,None]+np.linspace(.2,-.2,w)[None]
    blk=ramp(v.clip(0,1),body)
    img[y:y+h,x:x+w,:3]=blk;img[y:y+h,x:x+w,3]=255
    img[y:y+h,x+w-2:x+w,:3]=rim;img[y:y+1,x:x+w,:3]=rim;img[y+1:y+h,x:x+1,:3]=cols[0]
    head=max(8,h//6);
    img[y+2:y+head-1,x+3:x+w-4,:3]=cols[1]
    for k in range(4):
        px=x+5+k*4
        if px<x+w-6: img[y+head//2,px:px+2,:3]=lit
    img[y+head:y+head+1,x:x+w-2,:3]=cols[0]
    # speaker cones
    top=y+head+2;rows=max(1,round((h-head)/(w*.5)));cw=(w-6)/2;ch=(h-head-4)/rows
    for i in range(rows):
        for j in range(2):
            cx=x+3+cw*(j+.5);cy=top+ch*(i+.5);R=min(cw,ch)/2-1
            if R<2: continue
            Y,X=np.mgrid[int(cy-R-1):int(cy+R+2),int(cx-R-1):int(cx+R+2)]
            d=np.hypot(X-cx,Y-cy)/R
            vv=np.where(d>.82,.75-((X-cx)+(cy-Y)*-1)/R*-.12,np.where(d<.3,.55,.1+d*.35+(X-cx)/R*.2))
            c=ramp(vv.clip(0,1),body,.6);m=(d<=1)
            for a in range(Y.shape[0]):
                for b in range(Y.shape[1]):
                    yy0,xx0=Y[a,b],X[a,b]
                    if m[a,b] and 0<=yy0<y+h and x<=xx0<x+w-2: img[yy0,xx0,:3]=c[a,b]
def title():
    sky=opaque(ramp(((yy/250)**1.25+(fbm(H,W,3,5,4)-.5)*.16).clip(0,1),'05070f 080c1a 0c1428 12203a 1a3150 27496a 3d6680 648a92 9aaa95 d3bb86 f0c574',1.1))
    stars(sky,420,3,190,[(200,215,235),(130,160,200),(255,226,180)])
    # an eclipse with a ring of plates, off centre
    cx,cy,R=462,118,62
    d=np.hypot(xx-cx,yy-cy)
    glow=np.clip(1-(d-R)/95,0,1)**2.4
    g=ramp((glow+0).clip(0,1),'000000 3a4c5a 6f7a70 b99b62 f0c574 ffe9b0',1.);m=(d>R)&(np.tile(B,(H//8+1,W//8+1))[:H,:W]+.5<glow*1.15)
    sky[m,:3]=np.maximum(sky[m,:3],g[m])
    ang=np.arctan2(yy-cy,xx-cx);cor=noise(H,W,1,1,1)*0
    ray=(np.sin(ang*13+np.sin(ang*5)*2)+np.sin(ang*31))*2.2
    ringm=(d>R-1)&(d<R+3+ray*.7);sky[ringm]=(255,240,200,255)
    disk=d<=R;tex=ramp((.15+fbm(H,W,10,20,8)*.4-((xx-cx)*.4+(yy-cy)*.4)/R*.25).clip(0,1),'05060b 0a0d17 111728 1a2438 26344c')
    sky[disk,:3]=tex[disk]
    far,_=mountains(238,26,5,21,'1b3049 26425a 37596c 547a80 86998a c9b182 f0cd8a',light=(1,-.5),fade=250)
    mid,_=mountains(268,20,6,44,'0f1b2e 16273f 21384f 355261 5a6f6d 9a8f6d dcb377',light=(1,-.6),fade=270)
    # desert floor with dunes
    near=np.zeros((H,W,4),np.uint8).astype(float)
    top=ridge(W,304,7,3,71,4);fl=yy>=top
    dn=fbm(H,W,16,5,90,4)+np.sin((yy*1.9+18*np.sin(xx/60)+fbm(H,W,4,5,12)*60)*.45)*.09
    v=.62+(dn-.5)*.9-(yy-300)/75.
    near[...]=rgba(ramp(v.clip(0,1),'06080f 0b101b 141d2b 22303d 3d4a4b 6b685a a78c61 dcae6b'),fl)
    r=np.random.RandomState(9)
    for (x,w,h,b) in ((26,44,118,312),(76,34,84,316),(116,26,56,312),(586,50,132,316),(545,32,78,313),(644,38,96,318),(500,22,46,309),(160,20,36,309)):
        cabinet(near,x,b-h,w,h,x)
        # shadow toward the viewer
        for k in range(26):
            yk=b+k
            if yk<H: near[yk,max(0,x-k):x+w-k//2,:3]*=.45+.02*k
    save([sky,far,mid,near],'bg0.png')
def foundry():
    sky=opaque(ramp(((yy/265)**1.5+(fbm(H,W,5,7,14)-.5)*.5).clip(0,1),'0a0a12 120f1b 1f1522 331b26 55232a 87302b bd4a2b e87a35 ffb55a',1.1))
    # smoke lit from below
    sm=fbm(H,W,6,8,61,6);sky[...,:3]=np.where((sm>.56)[...,None]&(yy<210)[...,None],ramp(((sm-.5)*3+yy/420).clip(0,1),'0c0b13 17131d 2a1a24 48232a 78332f a8512f'),sky[...,:3])
    def city(base,seed,cols,win,dens,hmax,wr):
        im=np.zeros((H,W,4));r=np.random.RandomState(seed);x=-10
        pal=hexc(cols)
        while x<W:
            w=r.randint(*wr);h=int(hmax*(.35+.65*r.rand()));y=base-h
            t=r.rand()
            def block(bx,by,bw,bh):
                bx0,bx1=max(0,bx),min(W,bx+bw)
                if bx1<=bx0: return
                X=(np.arange(bx0,bx1)-bx)/max(1,bw);Y=np.arange(by,H)
                v=.30+.35*np.sin(X*np.pi)[None]*np.ones((len(Y),1))+((Y-by)[:,None]/170.)*.55+(noise(len(Y),bx1-bx0,len(Y)/3,(bx1-bx0)/3,seed+bx+50)-.5)*.3
                im[by:H,bx0:bx1,:3]=ramp(v.clip(0,1),cols,.8);im[by:H,bx0:bx1,3]=255
                im[by:by+1,bx0:bx1,:3]=pal[-1];im[by:H,bx0:bx0+1,:3]=pal[0]
            if t<.42: # chimney with a flared lip and bands
                cw=max(7,w//3);block(x,y,cw,h);block(x-2,y,cw+4,4)
                im[y+4:H,max(0,x-2):max(0,x)]=0;im[y+4:H,x+cw:x+cw+2]=0
                for b in range(y+14,base,18): rects(im,x,b,cw,2,pal[1])
                x+=cw+r.randint(3,12)
            else:
                block(x,y,w,h)
                if t>.72: # sawtooth roof
                    for q in range(0,w,12):
                        for k in range(8):
                            if 0<=x+q+k<W and x+q+k<x+w: im[y-k:y,x+q+k,:3]=pal[2];im[y-k:y,x+q+k,3]=255;im[y-k-1:y-k,x+q+k]=(*pal[-1],255)
                for wy in range(y+7,base-6,9):
                    for wx in range(x+4,x+w-4,7):
                        if r.rand()<dens and 0<=wx<W-3: rects(im,wx,wy,3,4,win[r.randint(len(win))])
                x+=w+r.randint(-4,10)
        return im
    far=city(262,5,'1c1220 2b1826 45202a 6b2c2c 9c4430 d06a38',[(255,190,90),(232,120,50)],.35,120,(22,54))
    mid=city(290,12,'09080e 110d16 1c121d 301a24 552a2c 96492f',[(255,214,120),(255,160,70),(255,120,50)],.34,132,(38,90))
    # great furnace mouth in the middle distance
    cx,cy=360,262
    d=np.hypot((xx-cx)/1.0,(yy-cy)*1.05);shell=(d<74)&(yy<330)
    v=.45-((xx-cx)*.0+(yy-cy))/190+(fbm(H,W,30,50,3)-.5)*.5+np.where(d>68,.35,0)
    mid[shell]=rgba(ramp(v.clip(0,1),'0d0a12 1a111b 2c1a24 45262b 6b3730 9a4f38'),shell)[shell]
    for a in np.linspace(np.pi,2*np.pi,15):
        bx,by=int(cx+68*np.cos(a)),int(cy+65*np.sin(a));rects(mid,bx-1,by-1,3,3,(190,100,60));rects(mid,bx,by+1,2,1,(40,20,26))
    mouth=(d<50);hv=1.15-d/62+(fbm(H,W,16,22,33)-.5)*.6
    mid[mouth]=rgba(ramp(hv.clip(0,1),'5a1a1c 9c2a1e d84a20 ff7a28 ffb040 ffe07a fff6cc'),mouth)[mouth]
    for k in range(-40,41,16): 
        c=(xx.astype(int)-cx>=k)&(xx.astype(int)-cx<k+4)&mouth;mid[c]=(26,14,20,255)
    # molten river through the slag
    near=np.zeros((H,W,4));top=ridge(W,300,8,7,31,6);fl=yy>=top
    n=fbm(H,W,14,20,55,6,.6);g=np.gradient(n);v=.42+(g[0]*-1+g[1]*-.5)*14-(yy-300)/140
    near[...]=rgba(ramp(v.clip(0,1),'08070c 100c13 1c131b 2e1a22 47252a 6e3830'),fl)
    c=cx+np.sin((yy-290)/17)*(yy-285)*.75-(yy-300)*.4;wd=7+(yy-296).clip(0)*.62;q=np.abs(xx-c)/wd
    rv=(q<1)&(yy>297);h=1.1-q*.8+(fbm(H,W,26,14,77)-.5)*.9
    near[rv]=rgba(ramp(h.clip(0,1),'7a1f1b b8331c ec5a20 ff8f2e ffc450 fff0a0'),rv)[rv]
    ed=(q>=1)&(q<1.12)&(yy>297);near[ed]=(190,72,40,255)
    save([sky,far,mid,near],'bg1.png')
def hall():
    pal='030a10 06141b 0a2128 103338 18494a 246463 378580 5bab9b 97d0b4 dbf0cf'
    # back wall: a long nave in fog with light from the far window
    cx,cy=350,132
    d=np.hypot((xx-cx)*.8,(yy-cy))
    sky=opaque(ramp((.86-d/330+(fbm(H,W,4,6,2)-.5)*.25).clip(0,1),pal,1.1))
    # rose window
    r=np.hypot(xx-cx,yy-cy);a=np.arctan2(yy-cy,xx-cx)
    win=r<46;petal=(np.abs(((a/np.pi*6)%1)-.5)<.43)&(r>12)&(r<30)|(np.abs(((a/np.pi*12)%1)-.5)<.40)&(r>33)&(r<43)|(r<9)
    base=ramp((1-r/60+(fbm(H,W,30,50,9)-.5)*.3).clip(0,1),'378580 5bab9b 97d0b4 dbf0cf fffbe0')
    sky[win,:3]=np.array([8,26,32]);k=win&petal;sky[k,:3]=base[k]
    warm=k&(((a/np.pi*6).astype(int)%2)==0)&(r>12)&(r<30);sky[warm,:3]=ramp((1.1-r/50).clip(0,1),'8a4a34 c97a45 efb765 ffe6a8')[warm]
    rim=(r>=46)&(r<50);sky[rim,:3]=np.array([16,51,56])
    def arches(xs,wd,topy,colw,cols,seed,rim):
        im=np.zeros((H,W,4));n=fbm(H,W,40,70,seed,4,.6);p=hexc(cols)
        solid=np.zeros((H,W),bool);v=np.zeros((H,W))
        for i,x in enumerate(xs):
            c=(np.abs(xx-x)<colw/2);solid|=c;v=np.where(c,.5-(xx-x)/colw*.55*np.sign(x-cx+.01),v)
            cap=(np.abs(xx-x)<colw/2+5)&(np.abs(yy-(topy+wd*.55))<5);solid|=cap;v=np.where(cap,.8,v)
            flute=c&((np.abs(xx-x).astype(int)%6)==0);v=np.where(flute,v-.22,v)
        for a0,b0 in zip(xs[:-1],xs[1:]):
            m=(a0+b0)/2;hw=(b0-a0)/2-colw/2;sy=topy+wd*.55
            R=hw*1.55;inside=(np.hypot(xx-(m-hw+R),yy-sy)<R)&(np.hypot(xx-(m+hw-R),yy-sy)<R)
            band=(xx>=a0)&(xx<=b0)&(yy<sy)&~inside;solid|=band
            e=np.minimum(R-np.hypot(xx-(m-hw+R),yy-sy),R-np.hypot(xx-(m+hw-R),yy-sy))
            v=np.where(band,.38+np.where(e>-4,.42,0)+np.where((e<-9)&(e>-11),.25,0),v)
        course=((yy.astype(int)%14)==0)|(((xx.astype(int)+(yy.astype(int)//14%2)*13)%26)==0)
        v=v+(n-.5)*.55-course*.12-(yy-120)/900
        moss=(fbm(H,W,14,30,seed+5)+(yy-150)/500>.62)&solid
        im[...]=rgba(ramp(v.clip(0,1),cols,.8),solid)
        mc=ramp((n+.1).clip(0,1),'0d2a1f 1b4a2d 33703a 62994a 9cc25e' if rim else '0a2a28 164440 2a6654');im[moss,:3]=mc[moss]
        return im
    far=arches([130,216,290,410,484,570],86,92,20,'0d2c32 133d42 1c5254 2a6d6b 418a84 6fb5a2',20,False)
    mid=arches([20,170,530,684],150,18,44,'040d13 081a21 0e2a31 164045 235a5b 3b7f79',40,True)
    # water with reflections of the window
    near=np.zeros((H,W,4));wl=286;f=yy>=wl
    ref=np.exp(-((xx-cx-np.sin(yy*1.3)*5)/ (28+(yy-wl)*.8))**2);rip=np.sin(yy*2.1+np.sin(xx/19+yy*.13)*2.4)*.5+.5
    v=.16+ref*.75*(rip>.35)+(fbm(H,W,60,16,8)-.5)*.35-(yy-wl)/300
    near[...]=rgba(ramp(v.clip(0,1),'030b11 06161d 0a232a 103539 1b5150 32807a 67b7a2 c6ead0'),f);near[wl:wl+1,:,:3]=(91,171,155)
    # fallen stones and hanging vines
    rr=np.random.RandomState(6)
    for _ in range(16):
        x,y,s=rr.randint(0,W),rr.randint(296,352),rr.randint(9,30)
        if abs(x-cx)<70: continue
        e=((xx-x)/s)**2+((yy-y)/(s*.55))**2<1;e&=yy<y+3
        t=ramp((.55-(yy-y)/s*.8+(fbm(H,W,60,100,x)-.5)*.8).clip(0,1),'040c11 0a1c22 14343a 27524c 4d7f58 8fb565');near[e]=rgba(t,e)[e]
    for x in list(range(4,150,9))+list(range(560,704,8)):
        L=rr.randint(20,115)
        for y in range(0,L):
            sx=int(x+np.sin(y/9+x)*2.2)
            if 0<=sx<W-2:
                c=(27,74,45) if (y//3)%2 else (51,112,58);near[y,sx]=(*c,255)
                if y%5==0: near[y,sx+1:sx+3]=(98,153,74,255)
                if y%7==2 and sx>1: near[y,sx-2:sx]=(27,74,45,255)
    save([sky,far,mid,near],'bg2.png')
def spire():
    c1=fbm(H,W,7,6,5,6,.55);c2=fbm(H,W,14,9,25,6,.55)
    v=.18+yy/430+(c1-.5)*1.1+(c2-.5)*.4
    sky=opaque(ramp(v.clip(0,1),'080914 0e1122 161b34 212a4b 323f66 4a5d86 6d85a8 9bb3c8 cfdfe4',1.))
    # moonlight behind thin cloud
    cx,cy=470,92;d=np.hypot((xx-cx)*.62,(yy-cy)*1.25);h=np.clip(1-d/125,0,1)**1.3*(1.75-c1*1.5)
    sky=opaque(ramp((v*.72+h*.62).clip(0,1),'080914 0e1122 161b34 212a4b 323f66 4a5d86 6d85a8 9bb3c8 cfdfe4 f3e6bd fff8dc',1.))
    far,_=mountains(228,46,6,33,'1a2240 27325a 3a4a78 56699a 8299bd bccfdd f2f7f5',light=(-1,-.5),fade=230,sharp=True)
    mid,_=mountains(288,34,5,57,'0b0e1d 131830 1e2747 30406a 50648f 8aa2bd dbe7ea',light=(-1,-.5),fade=270,sharp=True)
    # the spire: a broken tower of stone
    n=fbm(H,W,40,60,91,5,.6);tw=11+(yy-60).clip(0)*.14+((yy.astype(int)//22)%2)*1.5;tx=246+np.sin(yy/40)*2
    q=(xx-tx)/tw;t=(np.abs(q)<1)&(yy>58)&(yy<330)&~((yy<74)&(np.abs((xx-tx)/6-np.round((xx-tx)/6))<.28))
    course=((yy.astype(int)%11)==0)
    mid[t]=rgba(ramp((.42-q*.38+(n-.5)*.6-course*.15).clip(0,1),'0b0e1d 141a33 222c50 384872 5a7099 93abc4 e3edf0'),t)[t]
    for y in range(92,280,31):
        w=(np.abs(xx-tx)<2.6)&(yy>y)&(yy<y+12);mid[w]=(255,210,120,255)
    for s in (-1,1):
        for k in range(3):
            y0=100+k*62;b=(np.abs(yy-(y0+np.abs(xx-tx)*.9))<3.5)&((xx-tx)*s>8)&((xx-tx)*s<26+k*7);mid[b]=rgba(ramp((.4+(n-.5)*.7-.2*s).clip(0,1),'0b0e1d 141a33 222c50 384872 5a7099'),b)[b]
    near=np.zeros((H,W,4));top=ridge(W,318,16,9,12,7,.6);top=np.where(np.abs(np.arange(W)-352)<130,np.minimum(top,316),top)
    f=yy>=top;g=np.gradient(fbm(H,W,16,30,70,6,.6));v=.4+(g[1]*-1-g[0]*.9)*13-(yy-310)/110+np.exp(-(yy-top)/2)*.6
    near[...]=rgba(ramp(v.clip(0,1),'05070f 0a0e1b 131a2e 222d49 3c4d70 7288a4 d4e2e8'),f)
    save([sky,far,mid,near],'bg3.png')
def observatory():
    pal='07050f 0e0a1e 181233 261b4c 392969 543b8a 7955a8 a47cc4 d0abd8 f1d8e6'
    # night sky with the milky way running across it
    band=np.exp(-(((yy-150)+(xx-352)*.32)/(34+fbm(H,W,3,5,12)*46))**2);cl=fbm(H,W,9,13,31,6,.58)
    sky=opaque(ramp((.10+yy/620+band*(cl*1.05-.18)+(fbm(H,W,4,7,3)-.5)*.16).clip(0,1),pal,1.))
    stars(sky,520,8,270,[(226,206,255),(166,136,214),(255,232,196)])
    # constellations: a line of stars for each string of a chord
    r=np.random.RandomState(4)
    for pts in ([(392,64),(430,42),(470,70),(520,52),(548,92)],[(600,60),(630,104),(676,92),(660,140),(630,104)],[(60,44),(98,74),(140,58),(166,98)]):
        for (x0,y0),(x1,y1) in zip(pts[:-1],pts[1:]):
            n=int(np.hypot(x1-x0,y1-y0)/4)
            for k in range(1,n): sky[int(y0+(y1-y0)*k/n),int(x0+(x1-x0)*k/n)]=(121,85,168,255)
        for x,y in pts:
            sky[y-1:y+2,x-1:x+2]=(208,171,216,255);sky[y,x-2:x+3]=(241,216,230,255);sky[y-2:y+3,x]=(241,216,230,255);sky[y,x]=(255,250,235,255)
    far,_=mountains(262,40,5,71,'120d26 1d1539 2d2154 443276 62499a 8b6cba bb9ad6',light=(-1,-.5),fade=250,sharp=True)
    mid=np.zeros((H,W,4));n=fbm(H,W,40,60,55,5,.6)
    # the observatory: a drum of stone under a copper dome, with a telescope looking out
    cx,base=236,300;cy,R=196,64
    drum=(np.abs(xx-cx)<R-4)&(yy>=cy)&(yy<base+20);q=(xx-cx)/R;course=(yy.astype(int)%12==0)|(((xx.astype(int)+(yy.astype(int)//12%2)*11)%22)==0)
    mid[drum]=rgba(ramp((.46-q*.36+(n-.5)*.5-course*.13).clip(0,1),'0b0818 17102c 271d47 3d2e68 5b488c 8570b2'),drum)[drum]
    dome=(np.hypot(xx-cx,yy-cy)<R)&(yy<cy);nx=(xx-cx)/R;ny=(yy-cy)/R;nz=np.sqrt((1-nx**2-ny**2).clip(0,1))
    rib=np.abs(((np.arctan2(nx,nz.clip(.02))/np.pi*9)%1)-.5)>.44
    mid[dome]=rgba(ramp((.16+(-nx*.5-ny*.6+nz*.45)*.62-rib*.18+(n-.5)*.22).clip(0,1),'120c22 2a1a3c 4d2d55 7c4a63 b17a6e e0b98c fff0c8'),dome)[dome]
    slit=dome&(np.abs(xx-(cx+16-(yy-cy)*.12))<9)&(yy>cy-60);mid[slit]=rgba(ramp((.95-(cy-yy)/90+(n-.5)*.2).clip(0,1),'6b3a3a b8683a f0ac50 ffdc92 fff6d8'),slit)[slit]
    ax,ay=cx+16,cy-30;dx,dy=.62,-.785;t=(xx-ax)*dx+(yy-ay)*dy;u=-(xx-ax)*dy+(yy-ay)*dx
    for a0,a1,wd in((-14,34,6),(34,62,8),(62,66,10)):
        k=(t>=a0)&(t<a1)&(np.abs(u)<wd);mid[k]=rgba(ramp((.55-u/wd*.42).clip(0,1),'0e0a1c 2b2044 5a4778 9a83ad e2cfe0'),k)[k]
    ring=(np.abs(xx-cx)<R+3)&(np.abs(yy-cy)<4);mid[ring]=rgba(ramp((.62-q*.4-(yy-cy)*.08).clip(0,1),'1c1230 4d2d55 8a5668 d29a7c ffe2b0'),ring)[ring]
    for x in(-38,-14,34):
        k=(np.abs(xx-cx-x)<4)&(yy>232)&(yy<254)|(np.hypot(xx-cx-x,yy-232)<4);mid[k]=(255,214,132,255)
    k=(np.abs(xx-cx-10)<9)&(yy>272)&(yy<base+20)|(np.hypot(xx-cx-10,yy-272)<9);mid[k]=(240,172,80,255)
    near=np.zeros((H,W,4));top=ridge(W,316,14,8,23,7,.6);top=np.where(np.abs(np.arange(W)-cx)<96,np.minimum(top,304),top)
    f=yy>=top;g=np.gradient(fbm(H,W,16,30,90,6,.6));v=.36+(g[1]*-1-g[0]*.9)*12-(yy-306)/110+np.exp(-(yy-top)/2)*.5
    near[...]=rgba(ramp(v.clip(0,1),'06040d 0d0919 181130 291e4a 443469 75609a c3a6d2'),f)
    save([sky,far,mid,near],'bg4.png')
for f in (title,foundry,hall,spire,observatory):
    if len(sys.argv)<2 or f.__name__ in sys.argv[1:]: f()
