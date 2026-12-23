// hand port of the two JSFX for a listening check
#include <stdio.h>
#include <stdlib.h>
#include <math.h>
#include <string.h>
#define SR 48000.0
#define NV 8
#define BL 8192
#define PI M_PI
static double rnd(){return 2.0*rand()/RAND_MAX-1;}
static double mx(double a,double b){return a>b?a:b;} static double mn(double a,double b){return a<b?a:b;}
static double sat(double x){x=mx(-9,mn(9,x));double e=exp(2*x);return (e-1)/(e+1);}
typedef struct{double t;int n,v;}Ev;
static int rd(const char*f,Ev*e){FILE*h=fopen(f,"r");int k=0;while(fscanf(h,"%lf %d %d",&e[k].t,&e[k].n,&e[k].v)==3)k++;fclose(h);return k;}
static Ev e[20000];
int main(int c,char**a){int mode=atoi(a[1]);double drv=atof(a[2]),vol=pow(10,atof(a[3])/20);int ne=rd(a[4],e);long N=atof(a[5])*SR;FILE*o=fopen(a[6],"wb");int q=0;
if(mode<2){static double b[NV][BL];double len[NV]={0},g[NV]={0},damp[NV]={0},lp[NV]={0},nlp[NV]={0},amp[NV]={0},env[NV]={0},fr[NV]={0};int on[NV]={0},note[NV]={0},ex[NV]={0};long age[NV]={0},ck=0;int pos=0;double h1=0,h1x=0,h2=0,h2x=0,c1=0,c2=0,c3=0;
 double drive=mode?1.5+drv*.08:2+drv*.6,hpa=exp(-2*PI*(mode?25:110)/SR),lpa=1-exp(-2*PI*(mode?2200:4200)/SR),hpb=exp(-2*PI*(mode?25:70)/SR);
 for(long s=0;s<N;s++){while(q<ne&&e[q].t*SR<=s){int n=e[q].n,v=e[q].v;for(int i=0;i<NV;i++)if(on[i]&&note[i]==n){g[i]=mn(g[i],pow(10,-3/(fr[i]*.09)));note[i]=-1;}
   if(v){int B=0;for(int i=0;i<NV;i++){if(!on[i]){if(on[B])B=i;}else if(on[B]&&age[i]<age[B])B=i;}int i=B;double f=440*pow(2,(n-69)/12.);int m=v<=64;double d=m?.72:mode?.3:.2;memset(b[i],0,sizeof b[i]);on[i]=1;note[i]=n;fr[i]=f;damp[i]=d;g[i]=pow(10,-3/(f*(m?.28:mode?5:7)));len[i]=mn(BL-4,SR/f-d/(1-d));lp[i]=nlp[i]=0;env[i]=1;ex[i]=SR/f;amp[i]=m?.85:v/127.;age[i]=++ck;}q++;}
  double mix=0;for(int i=0;i<NV;i++)if(on[i]){double rp=pos-len[i];if(rp<0)rp+=BL;int r0=floor(rp);double f=rp-r0;int r1=(r0+1)%BL;double y=b[i][r0]*(1-f)+b[i][r1]*f;lp[i]=y*(1-damp[i])+lp[i]*damp[i];double x=lp[i]*g[i];if(ex[i]>0){nlp[i]+=.45*(rnd()-nlp[i]);x+=nlp[i]*amp[i];ex[i]--;}b[i][pos]=x;mix+=x;env[i]=mx(fabs(x),env[i]*.9995);if(env[i]<.0004)on[i]=0;}
  pos=(pos+1)%BL;h1=hpa*(h1+mix-h1x);h1x=mix;double S=sat(h1*drive*.5);if(mode)S=S*1.6+mix*1.6;else S=sat((S+.08)*2.2)-.174;c1+=lpa*(S-c1);c2+=lpa*(c1-c2);c3+=lpa*(c2-c3);h2=hpb*(h2+c3-h2x);h2x=c3;float O=h2*vol;fwrite(&O,4,1,o);}}
else{double t[8],A[8]={0},ph[8]={0};for(int i=0;i<8;i++)t[i]=99;double hh=exp(-2*PI*7000/SR),hs=exp(-2*PI*1200/SR),hc=exp(-2*PI*3500/SR),nh=0,nhx=0,ns=0,nsx=0,nc=0,ncx=0,m[6]={0},mf[6]={2050,3070,4130,5430,6790,8210},dt=1/SR;
 for(long s=0;s<N;s++){while(q<ne&&e[q].t*SR<=s){int n=e[q].n,k=n==36?0:n==38?1:n==42?2:n==46?3:n==49?4:n==51?5:n==37?6:7;if(e[q].v){t[k]=0;A[k]=pow(e[q].v/127.,1.5);ph[k]=0;if(k==2)A[3]=0;}q++;}
  double n=rnd();nh=hh*(nh+n-nhx);nhx=n;ns=hs*(ns+n-nsx);nsx=n;double me=0;for(int i=0;i<6;i++){m[i]+=mf[i]/SR;if(m[i]>=1)m[i]--;me+=m[i]<.5?1:-1;}me/=6;double x=me*.6+n*.6;nc=hc*(nc+x-ncx);ncx=x;double O=0;
  ph[0]+=(48+130*exp(-t[0]*38))*dt;O+=A[0]*1.1*(sin(2*PI*ph[0])*exp(-t[0]*8)+.35*n*exp(-t[0]*350));ph[1]+=(180+60*exp(-t[1]*60))*dt;O+=A[1]*.8*(.7*sin(2*PI*ph[1])*exp(-t[1]*20)+.8*ns*exp(-t[1]*15));O+=A[2]*.9*nh*exp(-t[2]*60)+A[3]*.9*nh*exp(-t[3]*8)+A[4]*1.0*nc*exp(-t[4]*2.4)+A[5]*.8*(me*.4+nh*.5)*exp(-t[5]*7);ph[6]+=1900*dt;O+=A[6]*.6*sin(2*PI*ph[6])*exp(-t[6]*70);for(int i=0;i<8;i++)t[i]=mn(99,t[i]+dt);O=mx(-1.2,mn(1.2,O));float F=O*vol;fwrite(&F,4,1,o);}}
fclose(o);}
