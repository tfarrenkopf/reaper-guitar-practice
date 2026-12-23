import numpy as np
from PIL import Image
from lib import B,hexc
V=lambda *a:np.array(a,float)
def L(p): return np.sqrt((p*p).sum(-1))
def ball(p,c,r): return L(p-V(*c))-r
def ell(p,c,r):
    r=V(*r);q=(p-V(*c));k0=L(q/r);k1=L(q/(r*r));return k0*(k0-1)/np.maximum(k1,1e-6)
def cap(p,a,b,r,r2=None):
    a,b=V(*a),V(*b);pa=p-a;ba=b-a;h=np.clip((pa*ba).sum(-1)/(ba@ba),0,1);return L(pa-h[...,None]*ba)-(r+(0 if r2 is None else (r2-r)*h))
def box(p,c,h,rd=0.,rot=0.,rx=0.):
    q=p-V(*c)
    if rot: q=rz(q,rot)
    if rx: q=ry(q,rx)
    d=np.abs(q)-V(*h)+rd;return L(np.maximum(d,0))+np.minimum(d.max(-1),0)-rd
def rz(q,a): c,s=np.cos(a),np.sin(a);return np.stack([c*q[...,0]+s*q[...,1],-s*q[...,0]+c*q[...,1],q[...,2]],-1)
def ry(q,a): c,s=np.cos(a),np.sin(a);return np.stack([c*q[...,0]+s*q[...,2],q[...,1],-s*q[...,0]+c*q[...,2]],-1)
def cyl(p,c,r,h,rd=0):   # axis y
    q=p-V(*c);d=np.stack([np.hypot(q[...,0],q[...,2])-r+rd,np.abs(q[...,1])-h+rd],-1);return L(np.maximum(d,0))+np.minimum(d.max(-1),0)-rd
def tor(p,c,R,r):        # ring facing the viewer
    q=p-V(*c);return np.hypot(np.hypot(q[...,0],q[...,1])-R,q[...,2])-r
def smin(a,b,k): h=np.clip(.5+.5*(b-a)/k,0,1);return b*(1-h)+a*h-k*h*(1-h)
def render(scene,w,h,scale,cy,mats,rim=(1,.5,-.2),rimc=None,glow={},turn=0.,tilt=0.):
    """scene(p)->list of (dist,material). x right, y up, z toward the viewer."""
    X=(np.arange(w)+.5-w/2)/scale;Y=(h/2-np.arange(h)-.5)/scale+cy
    p=np.stack([np.tile(X,(h,1)),np.tile(Y[:,None],(1,w)),np.full((h,w),4.)],-1);dr=V(0,0,-1.)
    def tr(q):
        if tilt: c,s=np.cos(tilt),np.sin(tilt);q=np.stack([q[...,0],c*q[...,1]+s*q[...,2],-s*q[...,1]+c*q[...,2]],-1)
        return ry(q,turn) if turn else q
    def f(q):
        ds=scene(tr(q));D=np.stack([np.broadcast_to(d,q.shape[:-1]) for d,_ in ds]);i=D.argmin(0);return D.min(0),i,[m for _,m in ds]
    alive=np.ones((h,w),bool);hit=np.zeros((h,w),bool)
    for _ in range(70):
        d,i,ms=f(p);hit|=d<.006;mv=np.where(hit|(p[...,2]<-4),0,d*.8);p=p+mv[...,None]*dr
    d,i,ms=f(p);hit=(d<.03)&(p[...,2]>-4);e=.012
    n=np.stack([f(p+e*V(*a))[0]-f(p-e*V(*a))[0] for a in((1,0,0),(0,1,0),(0,0,1))],-1);n/=np.maximum(L(n),1e-6)[...,None]
    k=V(-.55,.7,.6);k/=L(k);dif=np.clip((n*k).sum(-1),0,1);amb=.5+.5*n[...,1]
    hv=k+V(0,0,1);hv/=L(hv);spec=np.clip((n*hv).sum(-1),0,1)
    ao=np.clip(f(p+n*.12)[0]/.12,0,1)
    rv=V(*rim);rv/=L(rv);rm=np.clip((n*rv).sum(-1),0,1)**2*(1-np.clip(n[...,2],0,1))
    b=np.tile(B,(h//8+1,w//8+1))[:h,:w]
    out=np.zeros((h,w,4))
    for j in set(i[hit].tolist()):
        name=ms[j];pal,sh,gl=mats[name];pc=np.array(hexc(pal));m=hit&(i==j)
        v=(.08+dif*.62+amb*.2)*(.55+.45*ao)+spec**gl*sh
        if name in glow: v=glow[name](p,n)
        q=np.clip(np.round(v*(len(pc)-1)+b*.55),0,len(pc)-1).astype(int);out[m,:3]=pc[q][m];out[m,3]=255
        if rimc is not None and name not in glow:
            r=m&(rm+b*.2>.42);out[r,:3]=rimc
    # inner lines where depth jumps, outer outline
    z=np.where(hit,p[...,2],-9);
    for ax,s in((0,1),(1,1),(0,-1),(1,-1)):
        zz=np.roll(z,s,ax);e1=hit&(zz-z>.16)&(zz>-8);out[e1,:3]=out[e1,:3]*.42+V(3,3,8)
        o=~hit&np.roll(hit,s,ax)&(out[...,3]==0);out[o]=(8,8,16,255)
    return out.clip(0,255).astype(np.uint8)
BONE='1a1418 3a2c2c 6b5546 a3896a d6c199 f4ead0 ffffff'
def hero(fr,rimc):
    nod=[0,.30,.62,.30][fr];st=[.16,0,-.18,0][fr];dip=[0,-.03,-.07,-.03][fr]
    def sc(p):
        out=[]
        q=p-V(0,dip,0)
        for s in(-1,1):   # legs, wide stance; knees give with the beat
            out.append((cap(p,(s*.16,-.05+dip,0),(s*.36,-.55,.06),.15,.12),'jean'));out.append((cap(p,(s*.36,-.55,.06),(s*.44,-1.05,-.02),.12,.10),'jean'))
            out.append((np.minimum(box(p,(s*.46,-1.2,.05),(.12,.12,.2),.06),box(p,(s*.46,-1.3,.07),(.14,.04,.23),.02)),'boot'))
        out.append((smin(ell(q,(0,.48,0),(.34,.36,.2)),ell(q,(0,.08,0),(.25,.25,.17)),.12),'shirt'))
        vest=np.minimum(ell(q,(-.24,.42,.03),(.17,.44,.22)),ell(q,(.24,.42,.03),(.17,.44,.22)));out.append((vest,'vest'))
        out.append((np.minimum(ball(q,(-.36,.72,0),.15),ball(q,(.36,.72,0),.15)),'vest'))
        for a in range(5): out.append((ball(q,(.31+.03*np.cos(a*1.3),.84-.02*a,.10-.05*a),.026),'metal'));out.append((ball(q,(-.31-.03*np.cos(a*1.3),.84-.02*a,.10-.05*a),.026),'metal'))
        out.append((cyl(q,(0,-.03,0),.26,.05,.02),'belt'));out.append((box(q,(0,-.03,.25),(.06,.045,.03),.01),'metal'))
        # guitar: a V, neck up to the player's left (viewer's right)
        g=rz(q-V(-.12,.08,.33),.42)
        body=np.minimum(cap(g,(.05,0,0),(-.52,.26,0),.13,.10),cap(g,(.05,0,0),(-.52,-.26,0),.13,.10))
        body=np.maximum(body,np.abs(g[...,2])-.06);out.append((body,'gtr'))
        out.append((np.maximum(np.minimum(cap(g,(.02,0,0),(-.38,.18,0),.07,.05),cap(g,(.02,0,0),(-.38,-.18,0),.07,.05)),np.abs(g[...,2]-.03)-.045),'guard'))
        out.append((box(g,(.56,0,.03),(.52,.042,.035),.01),'neck'))
        for k in range(8): out.append((box(g,(.24+k*.1,0,.05),(.008,.044,.022)),'metal'))
        out.append((np.minimum(box(g,(1.16,.03,.03),(.12,.075,.03),.01,.25),box(g,(.02,0,.055),(.035,.07,.03),.01)),'gtr'));out.append((box(g,(-.10,0,.055),(.03,.07,.03),.01),'metal'))
        # arms
        hx=V(-.12,.08,.33)
        def gp(x,y,z): c,s=np.cos(.42),np.sin(.42);return tuple(hx+V(c*x-s*y,s*x+c*y,z))
        rh=gp(-.06,st*.9+.02,.17);lh=gp(.78,-.02,.10)
        out.append((smin(cap(q,(-.40,.68,0),(-.60,.24,.16),.095,.08),cap(q,(-.60,.24,.16),rh,.08,.06),.03),'skin'));out.append((ball(q,rh,.085),'skin'))
        out.append((smin(cap(q,(.40,.68,0),(.66,.30,.10),.095,.08),cap(q,(.66,.30,.10),lh,.08,.06),.03),'skin'));out.append((ball(q,lh,.085),'skin'))
        out.append((cap(q,tuple(V(*rh)*.7+V(-.60,.24,.16)*.3),tuple(V(*rh)*.82+V(-.60,.24,.16)*.18),.088),'belt'))
        # head swings about the neck
        out.append((cap(q,(0,.78,0),(0,.95,.02),.09),'skin'))
        h=q-V(0,.9,.02);c,s=np.cos(nod),np.sin(nod);h=np.stack([h[...,0],c*h[...,1]+s*h[...,2],-s*h[...,1]+c*h[...,2]],-1)
        out.append((smin(ell(h,(0,.24,.06),(.165,.20,.17)),ell(h,(0,.12,.11),(.11,.12,.10)),.05),'skin'))
        out.append((smin(ell(h,(0,.07,.15),(.105,.14,.08)),ell(h,(0,-.05,.15),(.055,.10,.05)),.05),'hair'))
        hair=ell(h,(0,.31,-.02),(.215,.17,.21))
        fl=[0,.10,.26,.16][fr]
        for x,z,l in((-.19,.02,.62),(.19,.02,.62),(-.12,-.12,.7),(.12,-.12,.7),(0,-.14,.72)):
            hair=smin(hair,cap(h,(x,.28,z),(x*1.35,.28-l,z+.10+fl),.085,.05),.05)
        out.append((hair,'hair'))
        out.append((np.minimum(box(h,(-.065,.235,.215),(.045,.022,.03),.01),box(h,(.065,.235,.215),(.045,.022,.03),.01)),'eye'))
        return out
    m={'jean':('0c1020 18203a 26355a 3c5284 5f7cab',.05,9),'boot':('08080c 14141b 26262f 42424e 74747f',.5,14),'shirt':('0a0a0f 15151c 22222b 34343f',.05,8),
       'vest':('100b10 221722 39263a 5a3b52 85586d',.12,10),'metal':('2a2e38 5c6472 9aa3ae d5dbe0 ffffff',.7,14),'belt':('0a0808 1c1413 33241f 54392c',.3,12),
       'skin':('3a1b1c 6b3329 a55a3c d08a58 eebb86 ffe0b4',.08,9),'hair':('140808 30100d 5c1f14 93391c c9622a f09a4a',.45,10),
       'gtr':('2a0510 5c0a18 9c1420 d62c28 f4643c ffc088',.65,16),'guard':('d6d6cf f1f1ea ffffff',0,8),'neck':('1c100c 3a2217 5f3a22 87573259'[:27],.1,8),'eye':('050508 0a0a10',0,8)}
    m['neck']=('1c100c 3a2217 5f3a22 875732',.1,8)
    return render(sc,84,88,31,.03,m,rimc=rimc,turn=-.18)
def slag(fr):
    b=[0,.03,.05,.03][fr];o=[.0,.06,.12,.06][fr]
    def sc(p):
        q=p-V(0,b,0);out=[]
        w=np.sin(q[...,0]*9+q[...,1]*7)*np.sin(q[...,1]*11-q[...,2]*8)*.03
        rock=smin(ell(q,(0,.42,0),(.78,.66,.6)),box(q,(0,-.06,.05),(.6,.3,.45),.16),.15)+w
        eye=np.minimum(ell(q,(-.30,.36,.62),(.19,.15,.25)),ell(q,(.30,.36,.62),(.19,.15,.25)));mouth=box(q,(0,-.16-o/2,.6),(.42,.13+o/2,.3),.05)
        rock=np.maximum(np.maximum(rock,-eye),-mouth);rock=np.maximum(rock,-ell(q,(0,.12,.68),(.07,.12,.16)))
        out.append((rock,'rock'));out.append((np.minimum(np.minimum(ell(q,(-.30,.36,.36),(.2,.16,.12)),ell(q,(.30,.36,.36),(.2,.16,.12))),box(q,(0,-.16-o/2,.28),(.44,.2,.1),.03)),'lava'))
        t=9.
        for i in range(6): t=np.minimum(t,np.minimum(box(q,(-.35+i*.14,-.05,.50),(.052,.09,.07),.03),box(q,(-.35+i*.14,-.33-o,.50),(.052,.07,.07),.03)))
        out.append((t,'iron'));out.append((smin(box(q,(0,-.47-o,.1),(.56,.12,.46),.1),box(q,(0,-.42-o,.1),(.5,.1,.4),.1),.05)+w,'rock'))
        out.append((box(q,(0,.60,.40),(.62,.085,.22),.05,0)+w*.4,'iron'))
        for s in(-1,1):
            h=cap(q,(s*.62,.70,0),(s*1.02,.92,.08),.17,.13);h=smin(h,cap(q,(s*1.02,.92,.08),(s*1.08,1.38+.0*b,.2),.13,.03),.05);out.append((h,'iron'))
            out.append((cyl(q,(s*.30,1.12,-.12),.12,.22,.02),'iron'));out.append((cyl(q,(s*.30,1.33,-.12),.09,.03),'lava'))
        return out
    m={'rock':('0c090d 1b1319 32212a 4f333a 7a4f4a a87862',.10,8),'iron':('0f1016 23252f 3f434f 6b707b a4a8ad e6e4da',.55,14),'lava':('b8331c ec5a20 ff8f2e ffc450 fff0a0 ffffff',0,8)}
    return render(sc,104,104,38,.36,m,rimc=(255,132,52),rim=(.8,-.6,.0),glow={'lava':lambda p,n:.35+.5*n[...,2]+.12*np.sin(p[...,0]*17+p[...,1]*13+fr*1.6)})
def bell(fr):
    sw=[-.10,0,.10,0][fr];b=[0,.03,0,.03][fr]
    def sc(p):
        out=[];q=rz(p-V(0,1.25,0),sw)+V(0,1.25,0)-V(0,b,0)
        r=np.hypot(q[...,0],q[...,2]);y=q[...,1]
        prof=.46+.10*np.clip((.85-y),0,2)+.30*np.exp(-((y+.28)/.17)**2)-.42*np.clip((y-.62)/.5,0,1)**2
        d=np.maximum((r-prof)*.62,np.maximum(-.36-y,y-1.02))
        eye=np.minimum(ell(q,(-.23,.42,.6),(.175,.19,.3)),ell(q,(.23,.42,.6),(.175,.19,.3)));eye=np.maximum(eye,(q[...,1]-.42-(np.abs(q[...,0])-.23)*.75-.03)*.8)
        mouth=9.
        for i in range(5): mouth=np.minimum(mouth,box(q,(-.30+i*.15,-.01,.72),(.062,.13-.02*abs(i-2),.3),.02))
        nose=np.minimum(cap(q,(-.03,.26,.62),(-.055,.16,.7),.03),cap(q,(.03,.26,.62),(.055,.16,.7),.03))
        d=np.maximum(np.maximum(d,-eye),np.maximum(-mouth,-nose));out.append((d,'brz'))
        out.append((np.minimum(np.abs(y-.80)*0+np.maximum(np.abs(r-prof-.0)-.05,np.abs(y-.82)-.035),np.maximum(np.abs(r-prof)-.05,np.abs(y+.17)-.03)),'gold'))
        out.append((np.minimum(ball(q,(-.23,.42,.27),.15),ball(q,(.23,.42,.27),.15)),'ghost'));out.append((box(q,(0,-.02,.36),(.36,.13,.06),.03),'ghost'))
        out.append((tor(q,(0,1.17,0),.15,.05),'gold'))
        for i in range(7):
            x=-.6+i*.2;ph=fr*np.pi/2+i*1.7;a=(x,-.26,.12*np.cos(i*2.));m1=(x*1.08+.07*np.sin(ph),-.55,.2*np.cos(i*2.));e=(x*1.25+.14*np.sin(ph+1),-.92-.08*(i%3),.25*np.cos(i*2.))
            out.append((smin(cap(q,a,m1,.10,.075),cap(q,m1,e,.075,.022),.03),'tent'))
        return out
    m={'brz':('07130f 10261f 1b4036 2c6352 4d8f73 86bd95 c8e6bd',.35,10),'gold':('241608 50330f 8c611e c89638 f2ce70 fff3c0',.6,14),'ghost':('5bab9b 97e0c4 d8fff0 ffffff',0,8),'tent':('0b0d1c 1c1838 352a5e 57448a 8670b4 bda9da',.5,12)}
    return render(sc,104,104,38,.10,m,rimc=(150,240,200),rim=(.8,.5,-.2),glow={'ghost':lambda p,n:.25+.6*n[...,2]})
def crow(fr):
    fl=[.30,.05,-.22,.05][fr];b=[0,.04,.08,.04][fr]
    def sc(p):
        q=p-V(0,b,0);out=[]
        out.append((smin(ell(q,(0,-.12,-.05),(.36,.52,.3)),ell(q,(0,.38,.0),(.26,.28,.24)),.15),'fea'))
        for i in range(5): out.append((cap(q,(-.2+i*.1,-.45,0),(-.34+i*.17,-1.0,-.05),.07,.02),'fea'))
        for s in(-1,1):
            el=(s*.78,.42+fl*.8,-.05);tip=(s*1.30,.18+fl*1.9,-.05)
            out.append((smin(cap(q,(s*.26,.22,-.05),el,.12,.09),cap(q,el,tip,.09,.04),.05),'fea'))
            for k in range(12):
                t=k/11.
                a=(np.array(el)*(1-t)+np.array(tip)*t) if k>4 else np.array([s*(.34+.10*k),.26+.035*k+fl*.17*k,-.08])
                L0=.60+.16*np.sin(t*3)
                out.append((cap(q,tuple(a),(a[0]+s*.16*t*1.5,a[1]-L0,-.12-.015*k),.085,.022),'fea' if k%2 else 'fea2'))
            hr=cap(q,(s*.15,.86,.05),(s*.44,1.04,.02),.075,.06);hr=smin(hr,cap(q,(s*.44,1.04,.02),(s*.46,1.42,.12),.06,.014),.04);out.append((hr,'horn'))
            out.append((smin(cap(q,(s*.14,-.58,.05),(s*.18,-.84,.12),.045),np.minimum(cap(q,(s*.18,-.84,.12),(s*.08,-.96,.26),.03,.012),cap(q,(s*.18,-.84,.12),(s*.29,-.96,.26),.03,.012)),.03),'horn'))
        sk=smin(ell(q,(0,.74,.14),(.255,.235,.26)),cap(q,(0,.66,.32),(0,.24,.58),.13,.02),.10)
        eye=np.minimum(ball(q,(-.135,.76,.37),.105),ball(q,(.135,.76,.37),.105));sk=np.maximum(sk,-eye);sk=np.maximum(sk,-np.minimum(cap(q,(-.045,.58,.52),(-.03,.48,.58),.022),cap(q,(.045,.58,.52),(.03,.48,.58),.022)))
        out.append((sk,'bone'));out.append((np.minimum(ball(q,(-.135,.755,.30),.05),ball(q,(.135,.755,.30),.05)),'bolt'))
        r=9.
        for a in range(9): r=np.minimum(r,ball(q,(-.28+.07*a,.40-.10*np.sin(a/8*np.pi),.25+.04*np.sin(a/8*np.pi)),.055))
        out.append((r,'bone'));return out
    m={'fea':('06070f 0f1224 1b2140 2d3763 4a5a90 7f95c4',.35,9),'fea2':('05060c 0c0e1c 151a33 232c50 3b4977',.25,9),'horn':('17131c 332a35 5c4c52 94806f cdb994 f3e6c2',.4,12),'bone':(BONE,.25,12),'bolt':('6fc7ff c4efff ffffff',0,8)}
    return render(sc,132,104,39,.14,m,rimc=(150,205,255),rim=(.8,.5,-.2),glow={'bolt':lambda p,n:.2+.8*n[...,2]})
def orrery(fr):
    b=[0,.03,.06,.03][fr];ph=fr*np.pi/8
    def sc(p):
        q=p-V(0,.12+b,0);out=[]
        w=np.sin(q[...,0]*8+1)*np.sin(q[...,1]*9)*np.sin(q[...,2]*7+2)*.03
        moon=ball(q,(0,0,0),.60)+w
        for c,r in(((-.36,.36,.36),.13),((.10,.50,.34),.09),((.44,-.22,.38),.10),((-.44,-.22,.36),.08)): moon=np.maximum(moon,-ball(q,c,r))
        eye=np.minimum(ell(q,(-.22,.10,.54),(.15,.13,.22)),ell(q,(.22,.10,.54),(.15,.13,.22)));eye=np.maximum(eye,(q[...,1]-.14-(np.abs(q[...,0])-.22)*.7)*.8)
        mouth=np.maximum(np.maximum(ell(q,(0,-.20,.52),(.32,.20,.22)),-ell(q,(0,-.09,.6),(.36,.17,.4))),-9)
        moon=np.maximum(np.maximum(moon,-eye),-mouth);out.append((moon,'moon'))
        out.append((np.minimum(ball(q,(-.22,.08,.40),.13),ball(q,(.22,.08,.40),.13)),'glow'));out.append((ell(q,(0,-.20,.36),(.28,.16,.12)),'glow'))
        for k,(R,tx,tz) in enumerate(((.92,1.22,.34),(1.14,1.30,-.30))):          # two tilted hoops, each with a planet on it
            z=rz(q,tz);c,s=np.cos(tx),np.sin(tx);t=np.stack([z[...,0],c*z[...,1]+s*z[...,2],-s*z[...,1]+c*z[...,2]],-1)
            out.append((tor(t,(0,0,0),R,.036),'brass'));a=ph*(1 if k else -1)*4+(2.2 if k else .5)
            out.append((ball(t,(R*np.cos(a),R*np.sin(a),0),.13 if k else .10),'red' if k else 'blue'))
        out.append((np.minimum(cyl(q,(0,.72,0),.05,.16),ball(q,(0,.94,0),.085)),'brass'))
        out.append((np.minimum(cyl(q,(0,-.80,0),.06,.24),np.minimum(cyl(q,(0,-1.04,0),.30,.05,.02),cyl(q,(0,-.95,0),.16,.06,.02))),'brass'))
        return out
    m={'moon':('120c22 251a3e 43306a 6b4f98 9d7fc4 cfb4e2 f4e6f6',.25,10),'brass':('241608 50330f 8c611e c89638 f2ce70 fff3c0',.65,14),'glow':('f0ac50 ffd45c fff2ae ffffff',0,8),
       'red':('3a0c18 7c1f2c c8443c f58a5c ffd0a0',.5,12),'blue':('0c1c3a 1c4474 3c84b8 84c8e6 e0f6ff',.5,12)}
    return render(sc,104,104,38,.0,m,rimc=(214,176,255),rim=(.8,.5,-.2),glow={'glow':lambda p,n:.25+.7*n[...,2]})
if __name__=='__main__':
    rows=[[hero(f,(255,196,110)) for f in range(4)],[slag(f) for f in range(4)],[bell(f) for f in range(4)],[crow(f) for f in range(4)],[orrery(f) for f in range(4)]]
    w=max(sum(i.shape[1] for i in r) for r in rows);h=sum(r[0].shape[0] for r in rows);A=np.zeros((h,w,4),np.uint8);y=0
    for r in rows:
        x=0
        for i in r: A[y:y+i.shape[0],x:x+i.shape[1]]=i;x+=i.shape[1]
        y+=r[0].shape[0]
    im=Image.fromarray(A,'RGBA');im.save('actors.png');print(im.size)
