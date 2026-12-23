import numpy as np
from PIL import Image
B=np.array([[0,32,8,40,2,34,10,42],[48,16,56,24,50,18,58,26],[12,44,4,36,14,46,6,38],[60,28,52,20,62,30,54,22],[3,35,11,43,1,33,9,41],[51,19,59,27,49,17,57,25],[15,47,7,39,13,45,5,37],[63,31,55,23,61,29,53,21]])/64.-.492
def hexc(s): return [np.array([int(c[i:i+2],16) for i in (0,2,4)],float) for c in s.split()]
def ramp(v,cols,dither=1.0):
    """v 0..1 -> palette ramp with ordered dither; returns HxWx3"""
    c=np.array(hexc(cols) if isinstance(cols,str) else cols);h,w=v.shape
    b=np.tile(B,(h//8+1,w//8+1))[:h,:w]
    i=np.clip(np.round(v*(len(c)-1)+b*dither),0,len(c)-1).astype(int)
    return c[i]
def noise(h,w,fy,fx,seed,wrap=False):
    r=np.random.RandomState(seed);gy,gx=int(fy)+3,int(fx)+3
    g=r.rand(gy,gx)
    y=np.linspace(0,fy,h)[:,None]*np.ones((1,w));x=np.linspace(0,fx,w)[None]*np.ones((h,1))
    yi,xi=y.astype(int),x.astype(int);a,b=y-yi,x-xi;a=a*a*(3-2*a);b=b*b*(3-2*b)
    return (g[yi,xi]*(1-a)+g[yi+1,xi]*a)*(1-b)+(g[yi,xi+1]*(1-a)+g[yi+1,xi+1]*a)*b
def fbm(h,w,fy,fx,seed,o=5,gain=.5):
    s=0;t=0;a=1.
    for k in range(o): s=s+a*noise(h,w,fy*2**k,fx*2**k,seed+k*17);t+=a;a*=gain
    return s/t
def ridge(w,base,amp,f,seed,o=6,sharp=False):
    n=fbm(1,w,1,f,seed,o)[0]
    if sharp: n=1-np.abs(n*2-1)*1.6
    return base-(n-.5)*2*amp
def rgba(rgb,mask): return np.dstack([rgb,mask*255.]).clip(0,255).astype(np.uint8)
def over(dst,src):
    m=src[...,3:4]/255.;dst[...,:3]=dst[...,:3]*(1-m)+src[...,:3]*m;dst[...,3]=np.maximum(dst[...,3],src[...,3]);return dst
def save(layers,name):
    Image.fromarray(np.concatenate(layers,0).astype(np.uint8),'RGBA').save(name)
W,H=704,360
yy,xx=np.mgrid[0:H,0:W].astype(float)
def opaque(rgb): return rgba(rgb,np.ones(rgb.shape[:2]))
def mountains(base,amp,f,seed,cols,light=(-1,-.6),rough=1.,snow=None,fade=None,sharp=False):
    """a lit ridge: height field shaded from slopes of an fbm, silhouette by ridge()"""
    top=ridge(W,base,amp,f,seed,7,sharp)
    m=yy>=top[None]
    d=(yy-top[None])
    n=fbm(H,W,9*rough,16*rough,seed+99,5,.58)
    # diagonal facets running down from the crest
    crest=np.gradient(np.convolve(np.pad(top,8,'edge'),np.ones(17)/17,'valid'))
    g=np.gradient(n+0.0)
    s=(g[1]*light[0]+g[0]*light[1])*22+ -crest[None]*light[0]*-.35
    v=.5+s*.55-d/260.
    v=v+np.exp(-d/2.2)*.45
    if fade is not None: v=v*(1-np.clip((yy-fade)/(H-fade),0,1)*.75)
    return rgba(ramp(v.clip(0,1),cols,.9),m),top
def rects(img,x,y,w,h,c):
    x,y,w,h=map(int,(x,y,w,h));x0=max(0,x);y0=max(0,y);img[y0:max(0,y+h),x0:max(0,x+w)]=(*c,255)
def disc(cx,cy,r): return np.hypot(xx-cx,yy-cy)<=r
