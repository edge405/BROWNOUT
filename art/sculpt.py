"""Sculpts every BROWNOUT visitor as signed distance fields and writes assets/models/*.glb.
Run: python art/sculpt.py [name ...]   Metres, +Y up, characters face +Z.
Channels: COLOR rgb = tint, COLOR a = blink mask, UV.x = jaw mask, UV.y = smile mask."""
import os, sys
from concurrent.futures import ProcessPoolExecutor
import numpy as np
from skimage.measure import marching_cubes
import glb
OUT = os.path.join(os.path.dirname(__file__),'..','assets','models')
A = lambda *p: np.array(p,'float32')

# --- distance field vocabulary
def ell(P,c,r):
    r=A(*r); q=(P-A(*c))/r; k=np.linalg.norm(q,axis=1); g=np.linalg.norm(q/r,axis=1)+1e-9
    return k*(k-1)/g
def cap(P,a,b,ra,rb=None):
    a,b=A(*a),A(*b); rb=ra if rb is None else rb; ab=b-a
    t=np.clip(((P-a)@ab)/(ab@ab),0,1); return np.linalg.norm(P-a-t[:,None]*ab,axis=1)-(ra+(rb-ra)*t)
def rbox(P,c,h,r):
    q=np.abs(P-A(*c))-A(*h)+r; return np.linalg.norm(np.maximum(q,0),axis=1)+np.minimum(q.max(1),0)-r
def U(a,b,k):  # smooth union
    h=np.maximum(k-np.abs(a-b),0)/k; return np.minimum(a,b)-h*h*k*.25
def S(a,b,k): return -U(-a,b,k)  # subtract b from a
def I(a,b,k): return -U(-a,-b,k)
def bump(P,c,r):
    q=(P-A(*c))/A(*r); return np.exp(-(q*q).sum(1))
def step(a,b,x):
    t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def folds(P,seed,f):
    x,y,z=P.T; s=seed*1.7
    w=np.sin(y*f*.35+s+2*np.sin(x*f*.3+s))+.6*np.sin(z*f*.4+s*2)
    return .5*np.sin(x*f+w*1.9+s)+.3*np.sin((x*.6+z)*f*1.5+w*2.4+y*f*.3)+.2*np.sin((y+x*.5)*f*1.9+w*2)

def mesh(name,fn,lo,hi,res,paint=None,masks=None):
    lo,hi=A(*lo),A(*hi); n=np.ceil((hi-lo)/res).astype(int)+1
    ax=[lo[i]+np.arange(n[i],dtype='float32')*res for i in range(3)]
    # Sparse evaluation: probe block centres, then sample only the blocks that can touch the surface.
    B=8; nb=(n+B-1)//B; bi=np.stack(np.meshgrid(*[np.arange(k) for k in nb],indexing='ij'),-1).reshape(-1,3)
    mid=fn((lo+(bi*B+B/2)*res).astype('float32')); vol=np.repeat(np.repeat(np.repeat(np.where(mid>0,1,-1).reshape(nb).astype('float32'),B,0),B,1),B,2)
    near=bi[np.abs(mid)<B*res*.87*1.5+.010]; o=np.stack(np.meshgrid(*[np.arange(B)]*3,indexing='ij'),-1).reshape(-1,3)
    for s in range(0,len(near),400):
        ix=(near[s:s+400,None]*B+o).reshape(-1,3); vol[tuple(ix.T)]=fn((lo+ix*res).astype('float32'))
    v,f,_,_=marching_cubes(vol,0.0,spacing=(res,)*3); v=(v+lo).astype('float32')
    e=res*.6; g=np.stack([fn(v+A(*(e*(i==j) for j in range(3))))-fn(v-A(*(e*(i==j) for j in range(3)))) for i in range(3)],1)
    nr=g/(np.linalg.norm(g,axis=1,keepdims=True)+1e-9)
    # drop slivers, then make winding agree with the outward normal
    t=v[f]; fnm=np.cross(t[:,1]-t[:,0],t[:,2]-t[:,0]); f=f[np.linalg.norm(fnm,axis=1)>1e-11]
    t=v[f]; fnm=np.cross(t[:,1]-t[:,0],t[:,2]-t[:,0])
    if (fnm*nr[f[:,0]]).sum()<0: f=f[:,::-1]
    c=np.ones((len(v),4),'float32'); c[:,3]=0; uv=np.zeros((len(v),2),'float32')
    if paint is not None: c[:,:3]=paint(v)
    if masks is not None: c[:,3],uv[:,0],uv[:,1]=masks(v)
    return dict(name=name,v=v,n=nr,f=f,c=c,uv=uv)

# --- people
BASE=dict(jaw=1.,cheek=1.,nose=1.,age=0.,brow=1.,lip=1.,eye=1.,fem=0.,hair='short',hood=1.,peak=0.,girth=1.,seed=1,coat='kapote',stubble=0.)
PEOPLE=dict(
 berto=dict(jaw=1.08,cheek=.95,nose=1.18,age=.75,brow=1.2,girth=1.1,seed=1,stubble=.5),
 nena=dict(jaw=.94,cheek=1.2,nose=.98,age=.3,brow=.7,lip=1.2,fem=1,hair='bob',girth=1.06,seed=2),
 totoy=dict(jaw=.92,cheek=1.08,nose=1.02,brow=.85,eye=1.12,girth=.86,seed=3,hood=.95,coat='hoodie',hair='fringe'),
 joy=dict(jaw=.9,cheek=1.05,nose=.92,brow=.7,lip=1.2,fem=1,eye=1.08,hair='bob',girth=.9,seed=4,peak=.5),
 dado=dict(jaw=1.14,cheek=1.,nose=1.2,age=.4,brow=1.35,girth=1.16,seed=5,stubble=1.,peak=1.),
 ising=dict(jaw=1.0,cheek=1.3,nose=1.12,age=.85,brow=.6,lip=.9,eye=.85,fem=1,hair='bun',girth=1.18,seed=7),
 boyet=dict(jaw=.98,cheek=.82,nose=.95,brow=1.1,eye=.95,girth=.92,seed=8,stubble=.7,hair='fringe',peak=.4),
 tess=dict(jaw=.88,cheek=1.25,nose=.96,brow=.8,lip=1.35,fem=1,eye=1.1,hair='bob',girth=.94,seed=9,hood=1.04),
 kap=dict(jaw=1.2,cheek=1.25,nose=1.25,age=.55,brow=1.1,eye=.85,girth=1.28,seed=10,hood=1.04),
 lina=dict(jaw=.96,cheek=.86,nose=1.05,age=1.,brow=.55,lip=.8,eye=.92,fem=1,hair='bun',girth=.96,seed=6,coat='shawl'),
)
def head_fn(p):
    j,ck,nw,ag=p['jaw'],p['cheek'],p['nose'],p['age']
    def fn(P0):
        P=P0.copy(); P[:,0]=np.abs(P[:,0])+.0*P[:,0]; x,y,z=P.T
        d=ell(P,(0,.170,-.012),(.074,.084,.092))
        d=U(d,ell(P,(0,.108,.018),(.057*j,.074,.068)),.03)
        d=U(d,cap(P,(.040*j,.072,.012),(.012*j,.046,.060),.020,.016),.022)       # jaw line
        d=U(d,ell(P,(0,.045,.066),(.017*j,.013,.014)),.018)                        # chin
        d=U(d,ell(P,(.043,.113,.052),(.021*ck,.019*ck,.020)),.020)                 # cheek
        d=U(d,cap(P,(.012,.158,.083),(.044,.158,.062),.0085*(1+.18*p['brow']),.006),.016)
        d=S(d,ell(P,(.031,.140,.099),(.019,.0125,.017)),.014)                      # socket
        d=U(d,cap(P,(0,.150,.086),(0,.117,.1005),.0062,.0088),.012)                # bridge
        d=U(d,ell(P,(0,.1105,.1035),(.0115*nw,.0092,.0105)),.007)
        d=U(d,ell(P,(.0128*nw,.1075,.0945),(.0074*nw,.0068,.0088)),.006)
        d=S(d,ell(P,(.0068*nw,.1008,.1000),(.0036*nw,.0032,.0048)),.0025)          # nostril
        d=U(d,ell(P,(0,.079,.079),(.024,.0165,.012)),.014)                         # muzzle
        d=S(d,cap(P,(0,.0975,.0945),(0,.091,.0935),.0022),.004)                    # philtrum
        l=p['lip']; mx=x/.0225
        up=np.sqrt((x/.0215)**2+((y-.0815-.0012*np.cos(x*190))/(.0050*l))**2+((z-.0875+.16*x*x*60*.0225)/.0070)**2)-1
        lo=np.sqrt((x/.0195)**2+((y-.0725)/(.0058*l))**2+((z-.0868+.14*x*x*60*.0225)/.0074)**2)-1
        d=U(d,up*.0052,.005); d=U(d,lo*.0056,.005)
        d=S(d,ell(P,(0,.0772-0*mx[0],.092),(.0215,.0011+.0006*(1-p['fem']),.012)),.0022)  # mouth line
        E=P-A(.031,.1395,.0725)                                                     # lids over the eyeball
        lid=np.linalg.norm(E,axis=1)-.0154
        d=U(d,lid,.005)
        slit=np.sqrt((E[:,0]/.0132)**2+((E[:,1]-.0006-.0016*np.clip(E[:,0]/.012,-1,1))/(.0046*p['eye']))**2)-1
        d=np.where(z>.066,S(d,np.maximum(slit*.0055,-(E[:,2]-.002)),.0012),d)
        d=np.maximum(d,-(np.linalg.norm(E,axis=1)-.0129))
        ear=ell(P,(.077,.128,-.008),(.0075,.031,.019)); ear=S(ear,ell(P,(.086,.130,-.004),(.007,.020,.011)),.005)
        d=U(d,ear,.007)
        d=U(d,cap(P,(0,.06,-.016),(0,-.075,-.030),.047-.006*p['fem'],.054-.008*p['fem']),.022)
        d=U(d,cap(P,(.040,.03,-.03),(.014,-.055,.012),.008,.008),.016)             # neck tendon
        # age: forehead, naso-labial fold, crow's feet, eye bags
        d=d+ag*.0011*np.sin(y*760+18*np.abs(x))*bump(P,(0,.187,.075),(.05,.014,.04))
        fold=np.abs((x-.0165)-(.104-y)*.42)
        d=d+(.0009+.0022*ag)*np.exp(-(fold/.0028)**2)*step(.066,.078,y)*step(.108,.098,y)*step(.05,.07,z)
        d=d+ag*.0010*np.sin((y-.1395)/(x-.02+1e-4)*13)*bump(P,(.053,.139,.055),(.009,.010,.02))
        d=d-(.0008+.0016*ag)*bump(P,(.031,.1235,.083),(.012,.004,.012))
        d=d+ag*.0035*bump(P,(.047,.088,.05),(.016,.018,.03))                       # hollow cheek
        return d
    return fn
def head_paint(p):
    def paint(v):
        x,y,z=np.abs(v[:,0]),v[:,1],v[:,2]; P=np.stack([x,y,z],1); c=np.ones((len(v),3),'float32')
        def tint(w,col): c[:]=c*(1-w[:,None])+c*A(*col)*w[:,None]
        tint(.55*bump(P,(.042,.108,.07),(.022,.018,.03)),(1.06,.80,.74)); tint(.5*bump(P,(0,.109,.105),(.016,.012,.02)),(1.05,.82,.76))
        tint(.6*bump(P,(.031,.128,.08),(.016,.008,.02)),(.70,.60,.62)); tint(.5*bump(P,(.031,.150,.08),(.016,.006,.02)),(.78,.68,.66))
        lip=np.maximum(bump(P,(0,.0815,.088),(.0205,.0042*p['lip'],.03)),bump(P,(0,.0725,.088),(.0185,.0050*p['lip'],.03)))
        tint(step(.35,.75,lip)*(.95 if p['fem'] else .7),(.80,.47,.45))
        tint(step(.0024,.0010,np.abs(y-.0772))*step(.0225,.0195,x)*step(.07,.08,z),(.13,.07,.07))
        by=.1625+.0045*np.sin(np.clip((x-.012)/.036,0,1)*2.4)-.004*step(.036,.05,x)
        th=.0040*p['brow']*(1-.6*step(.030,.052,x))
        n=.75+.25*np.sin(x*2600+y*900)
        tint(.92*step(th*1.5,th*.5,np.abs(y-by))*step(.007,.013,x)*step(.054,.046,x)*step(.03,.05,z)*n,(.20,.16,.15) if p['age']<.9 else (.62,.60,.60))
        E=np.linalg.norm(P-A(.031,.1395,.0725),axis=1); tint(step(.0148,.0136,E)*.8,(.35,.24,.23))
        if p['stubble']: tint(p['stubble']*.42*step(.095,.075,y)*step(-.01,.03,z)*step(.02,.05,y+.01),(.52,.52,.55))
        if p['age']>.5:
            s=np.sin(v[:,0]*310+3)*np.sin(y*270+1)*np.sin(z*290+v[:,0]*90); tint(.35*step(.55,.8,s),(.72,.60,.52))
        return c
    return paint
def head_masks(v):
    x,y,z=np.abs(v[:,0]),v[:,1],v[:,2]; P=np.stack([x,y,z],1)
    E=P-A(.031,.1395,.0725); r=np.linalg.norm(E,axis=1)
    blink=step(.024,.0155,r)*step(-.0002,.0028,E[:,1]-.0002)*step(.0,.004,E[:,2])
    jaw=step(.0785,.0760,y+.0*x)*step(-.005,.035,z)*step(.070,.035,x)*step(-.005,.03,y)
    smile=bump(P,(.0235,.0785,.080),(.013,.011,.025))
    return blink,jaw,smile
def hair_fn(p):
    st,sd=p['hair'],p['seed']
    def fn(P):
        x,y,z=P.T; ax=np.abs(x)
        d=ell(P,(0,.176,-.016),(.083,.090,.100))
        if st=='bob':
            d=U(d,ell(P,(0,.10,-.045),(.076,.115,.058)),.03)
            d=U(d,cap(np.stack([ax,y,z],1),(.066,.16,.028),(.066,.040,.018),.013,.010),.02)
        if st=='bun': d=U(d,ell(P,(0,.185,-.125),(.040,.038,.036)),.012)
        if st=='fringe': d=U(d,ell(P,(.012,.215,.062),(.060,.026,.034)),.018)
        face=ell(P,(0,.105,.105),(.066 if st!='bob' else .062,.093 if st!='fringe' else .083,.085)); d=S(d,face,.010)
        d=np.maximum(d,-(ell(P,(0,.165,-.012),(.070,.080,.088))))
        if st!='bob': d=S(d,ell(P,(0,.02,.02),(.12,.088,.085)),.012)
        g=np.sin((x*.9+.25*np.sin(y*30+sd))*620+z*260)+.6*np.sin(x*1400+y*330+z*420)
        return d+.0011*g
    return fn
def hood_fn(p):
    h,pk,sd,shawl=p['hood'],p['peak'],p['seed'],p['coat']=='shawl'
    def fn(P0):
        P=P0/h; x,y,z=P.T
        out=ell(P,(0,.155,-.018),(.111,.136,.126)); out=U(out,cap(P,(0,.03,-.03),(0,-.13,-.022),.092,.150),.06)
        out=U(out,cap(P,(0,.262,-.06),(0,.225,-.118),.020,.014),.06)
        if pk: out=U(out,ell(P,(0,.232,.085),(.072,.010,.045*pk+.02)),.022)
        out=out+(.0034 if not shawl else .0050)*folds(P,sd,34 if not shawl else 46)*step(.12,.02,z)
        inn=ell(P,(0,.150,-.012),(.0945,.121,.112)); inn=U(inn,cap(P,(0,.03,-.025),(0,-.13,-.020),.080,.138),.05)
        d=S(out,inn,.006)
        q=P-A(0,.120,.12); op=np.sqrt((q[:,0]/.076)**2+((q[:,1])/.112)**2)-1
        d=np.where(z>-.01,S(d,np.maximum(op*.085,-(z-.0)*1.),.007),d)
        rim=np.abs(op*.085-.004); d=U(d,np.maximum(rim-.0045,np.abs(out)-.0055),.006)*1. if not shawl else d
        d=S(d,y+.075,.012)
        return d*h*.8
    return fn
def body_fn(p):
    g,sd,kind=p['girth'],p['seed'],p['coat']
    def fn(P):
        x,y,z=P.T; Q=np.stack([np.abs(x),y,z],1)
        t=np.clip((1.30-y)/.95,0,1); w=(.150+.105*t)*g; dp=(.108+.085*t)*g
        r=np.sqrt((x/w)**2+(z/dp)**2); d=(r-1)*np.minimum(w,dp)
        d=np.maximum(d,y-1.30); d=np.maximum(d,.40-y)*.85
        d=U(d,cap(Q,(.02,1.315,-.012),(.150*g,1.262,-.005),.075,.066),.06)           # shoulders
        d=U(d,cap(Q,(.150*g,1.262,-.005),(.178*g,1.17,.012),.064,.055),.04)
        amp={'kapote':.0085,'hoodie':.0060,'shawl':.0100}[kind]
        d=d+amp*folds(P,sd,24+4*(sd%3))*step(1.36,1.15,y)
        for by,ax in ((1.18,1.2),(.86,-.9)): d=d+.005*np.sin((y-by+x*ax*.4)*95+3*np.sin(x*16))*np.exp(-((y-by)/.07)**2)
        d=U(d,cap(P,(0,1.33,-.01),(0,1.37,-.018),.066,.058),.03)
        if kind!='shawl':
            fl=rbox(P,(0.012,.90,dp[0]*0+.0),(.021,.40,.40),.006); d=np.where(z>0,U(d,np.maximum(d-.0055,fl),.004),d)
            for py in (.86,): d=U(d,np.maximum(d-.006,rbox(Q,(.115*g,py,.1),(.056,.060,.3),.012)),.004)
        d=S(d,y-.40-.012*np.sin(x*22+sd)-.008*np.sin(z*30),.010)
        return d
    return fn
def legs_fn(P):
    Q=P.copy(); Q[:,0]=np.abs(Q[:,0])
    d=cap(Q,(.085,.62,0),(.088,.12,-.008),.068,.043); d=U(d,cap(Q,(.088,.12,-.01),(.090,.05,-.015),.038,.036),.02)
    return U(d,ell(Q,(.092,.036,.045),(.043,.030,.105)),.02)*.9

# --- arm: straight along +Z, palm down
Z1,Z2=.255,.495
F=[(-.040,.030,.050,.0100,.040,.034),(-.0275,.088,.0,.0086,.042,.040),(-.0090,.092,.0,.0089,.047,.044),(.0095,.089,.0,.0085,.044,.041),(.0265,.081,.0,.0074,.035,.032)]
def finger_pts(k,L):
    x,z,_,r,a,b=F[k]
    if k==0: s=A(-.030,-.004,Z2+.026); u=A(-.62,-.10,.78)
    else: s=A(x,0,Z2+z); u=A(x*1.6,0,1.)
    u=u/np.linalg.norm(u); return s,s+u*a*L,s+u*(a+b)*L,r
def joints(L):
    J=[('upper',-1,A(0,0,0)),('fore',0,A(0,0,Z1)),('hand',1,A(0,0,Z2-Z1))]
    for k,n in enumerate(('thumb','index','middle','ring','pinky')):
        s,m,e,_=finger_pts(k,L); J+= [(n+'1',2,s-A(0,0,Z2)),(n+'2',3+2*k,m-s)]
    return J
def hand_fn(L,thin,wrong):
    def fn(P):
        d=rbox(P,(0,-.001,Z2+.052),(.038*thin,.0135*thin,.041),.0125)
        d=U(d,cap(P,(0,0,Z2-.10),(0,0,Z2+.012),.026*thin,.0235*thin),.026)
        d=U(d,ell(P,(-.024,-.008,Z2+.036),(.017*thin,.014,.030)),.016); d=U(d,ell(P,(.026,-.008,Z2+.038),(.012*thin,.012,.032)),.014)
        for k in range(5):
            s,m,e,r=finger_pts(k,L); r*=thin
            f=U(cap(P,s-(m-s)*.3,m,r*1.08,r*.95),cap(P,m,e,r*.97,r*.80),.004)
            f=U(f,ell(P,m+A(0,.0012,0),(r*1.10,r*1.08,r*1.25)),.005)                 # knuckle
            tip=m+(e-m)*.93; f=U(f,ell(P,tip+A(0,r*.50,0),(r*.66,r*.40,r*(1.0 if not wrong else 1.9))),.0012)  # nail
            mid=m+(e-m)*.12
            f=f+.0006*np.sin((P[:,2]-mid[2])*2300)*np.exp(-(np.linalg.norm(P-mid-A(0,r*.8,0),axis=1)/.006)**2)
            d=U(d,f,.0062)
            if k:
                d=U(d,ell(P,s+A(0,.0085*thin,-.004),(.0072,.0062,.0085)),.007)       # knuckle row
                d=U(d,cap(P,s+A(0,.0095*thin,-.006),(F[k][0]*.45,.0100*thin,Z2+.012),.0022 if not wrong else .0032),.006)
        return d
    return fn
def hand_paint(L,wrong):
    def paint(v):
        c=np.ones((len(v),3),'float32')
        for k in range(5):
            s,m,e,r=finger_pts(k,L)
            for q,col,rad in ((m,(1.03,.80,.76),.009),(s,(1.03,.84,.80),.010),(e,(1.05,.80,.76),.011)):
                w=.55*np.exp(-(np.linalg.norm(v-q-A(0,.006,0),axis=1)/rad)**2)[:,None]; c=c*(1-w)+c*A(*col)*w
            tip=m+(e-m)*.93; q=(v-tip-A(0,r*.72,0))/A(r*.72,r*.42,r*1.15); w=step(1.25,.8,np.linalg.norm(q,axis=1))[:,None]
            c=c*(1-w)+A(*((1.12,.98,.95) if not wrong else (.32,.27,.27)))*w
        w=(.35*step(.0,-.012,v[:,1])*step(Z2,Z2+.03,v[:,2]))[:,None]; return c*(1-w)+c*A(1.12,.90,.86)*w
    return paint
def sleeve_fn(P):
    x,y,z=P.T; end=Z2-.030; t=np.clip(z/end,0,1)
    r=.066+(.047-.066)*t+.004*step(.8,1.,t); q=np.sqrt(x*x+(y*1.06)**2)
    out=np.maximum(q-r,z-end); out=np.maximum(out,-.045-z)
    out=U(out,ell(P,(0,0,0),(.068,.066,.060)),.03)
    out=out+.0052*np.sin((z+.35*y)*105+2.2*np.sin(np.arctan2(y,x)*2+z*18))*np.exp(-((z-Z1)/.085)**2)
    out=out+.0032*folds(P[:,[2,1,0]],2,40)+.0026*np.sin(z*190+x*40)*step(.75,.95,t)
    return S(out,np.maximum(q-r+.013,end-.05-z),.004)*.85
def bare_fn(P):   # shoulder, biceps, elbow, forearm: skin over not much
    x,y,z=P.T; d=U(ell(P,(0,.004,.0),(.056,.054,.060)),cap(P,(0,0,.02),(0,-.002,Z1),.041,.031),.03)
    d=U(d,ell(P,(0,.012,.125),(.036,.030,.075)),.03); d=U(d,ell(P,(0,-.012,Z1),(.034,.036,.036)),.02)
    d=U(d,cap(P,(0,0,Z1),(0,0,Z2-.02),.033,.0215),.02); d=U(d,ell(P,(-.006,.008,Z1+.070),(.032,.027,.070)),.025)
    for k in (-1,1): d=U(d,cap(P,(.008*k,-.013,Z1+.10),(.007*k,-.014,Z2-.02),.0075,.006),.010)
    return np.maximum(d,z-Z2+.012)+.0012*folds(P,6,70)
def bind(m,L):
    v=m['v']; J=joints(L); pos=[]
    for n,p,t in J: pos.append(t+(pos[p] if p>=0 else 0))
    seg=[(pos[0]-A(0,0,.06),pos[1]),(pos[1],pos[2]),(pos[2],A(0,0,Z2+.075))]
    for k in range(5): s,mm,e,_=finger_pts(k,L); seg+=[(s,mm),(mm,e)]
    D=np.stack([np.maximum(cap(v,a,b,0.),.001) for a,b in seg],1)
    W=D**-5.0
    # forearm chain: blend by position so elbows and wrists bend smoothly
    z=v[:,2]; e=step(Z1-.05,Z1+.05,z); h=step(Z2-.028,Z2+.018,z)
    big=np.stack([1-e,e*(1-h),e*h],1); f=step(Z2+.062,Z2+.100,z); f=np.where(D[:,3]<.016,np.maximum(f,step(Z2+.016,Z2+.040,z)),f)
    f=np.where(D[:,4]<.014,1.,f)
    W[:,:3]=0; W/=W.sum(1,keepdims=True); W=W*f[:,None]; W[:,:3]=big*(1-f)[:,None]
    j=np.argsort(-W,axis=1)[:,:4]; w=np.take_along_axis(W,j,1); w[w<.004]=0; w/=w.sum(1,keepdims=True); j=np.where(w>0,j,0)
    m['j'],m['w']=j,w
def mirror(m):
    m={**m}; m['v']=m['v']*A(-1,1,1); m['n']=m['n']*A(-1,1,1); m['f']=m['f'][:,::-1]; return m
def make_arm(kind):
    L,thin,wrong=dict(plain=(1.,1.,False),fine=(.98,.86,False),wrong=(1.55,.80,True),bare=(1.40,.82,True))[kind]
    hx=.16
    hand=mesh('skin',hand_fn(L,thin,wrong),(-hx,-.05,Z2-.10),(.09,.05,Z2+.115+.10*L),.0021,hand_paint(L,wrong))
    slv=mesh('cloth',sleeve_fn,(-.09,-.09,-.08),(.09,.09,Z2),.0068) if kind!='bare' else mesh('cloth',bare_fn,(-.075,-.07,-.075),(.075,.07,Z2),.0052)
    for m in (hand,slv): bind(m,L)
    J=joints(L)
    glb.write(f'{OUT}/arm_{kind}_r.glb',[hand,slv],J)
    glb.write(f'{OUT}/arm_{kind}_l.glb',[mirror(hand),mirror(slv)],[(n,p,t*A(-1,1,1)) for n,p,t in J])
    return f'arm_{kind}: {len(hand["v"])}+{len(slv["v"])} verts'
# --- Tiktik: a severed torso that walks on its hands
def tik_body(P):
    x,y,z=P.T; Q=np.stack([np.abs(x),y,z],1)
    d=ell(P,(0,.40,.0),(.135,.20,.085)); d=U(d,cap(P,(0,.06,-.015),(0,.28,-.01),.052,.075),.07)
    d=U(d,cap(Q,(.02,.565,-.01),(.165,.555,-.005),.040,.034),.05); d=U(d,cap(P,(0,.55,-.01),(0,.70,.03),.036,.030),.04)
    d=S(d,ell(P,(0,.23,.085),(.085,.095,.050)),.05)
    rib=np.sin((y+.45*np.abs(x)**1.2+.12*z)*150); d=d-.0050*np.maximum(rib,0)*np.exp(-((y-.40)/.115)**2)*step(.02,.05,np.abs(x))
    d=U(d,cap(Q,(.02,.545,.066),(.150,.575,.030),.0085),.012)
    for i in range(13): d=U(d,ell(P,(0,.10+i*.043,-.068-.018*np.sin(i/12*3.1)),(.010,.013,.018)),.014)
    for a in range(9): d=U(d,cap(P,(.032*np.cos(a*.7),.07,.03*np.sin(a*.7)-.01),(.05*np.cos(a*.7+.4),-.05-.03*(a%3),.05*np.sin(a*.7+.4)-.02),.011,.004),.012)
    return d
def tik_head(P0):
    P=P0*A(1.06,.88,1.); P[:,1]+=.010; d=head_fn({**BASE,'jaw':.84,'cheek':.55,'nose':.8,'age':1.6,'brow':1.4,'lip':.35,'eye':1.7})(P)
    Q=np.stack([np.abs(P[:,0]),P[:,1],P[:,2]],1); d=S(d,ell(Q,(.052,.094,.055),(.018,.030,.022)),.016)
    return S(d,ell(P,(0,.066,.098),(.018,.017,.030)),.006)
def tik_paint(v):
    c=np.ones((len(v),3),'float32'); w=np.exp(-(v[:,1]/.10)**2)[:,None]; c=c*(1-w)+A(.42,.05,.05)*w; return c
def tik_hpaint(v):
    c=head_paint({**BASE,'age':1.,'brow':.2,'lip':.4})(v*A(1,.88,1)); P=np.abs(v[:,0:1]); q=((v-A(0,.066,.080))/A(.020,.024,.03)); w=np.exp(-(q*q).sum(1)**2)[:,None]
    e=np.minimum(np.linalg.norm(v-A(.031,.15,.0725),axis=1),np.linalg.norm(v-A(-.031,.15,.0725),axis=1)); k=step(.032,.014,e)[:,None]
    return (c*(1-w)+A(.10,.012,.015)*w)*(1-k*.75)
def tik_hair(P):
    x,y,z=P.T; d=ell(P,(0,.185,-.016),(.082,.094,.102)); a=np.arctan2(x,z)
    for i in range(26):
        t=(i/25-.5)*5.3; s=np.sin(i*7.3); b=(np.sin(t)*.074,.17+.02*s,-.015+np.cos(t)*.082); e=(np.sin(t+.12*s)*(.098+.02*s),-.17-.09*np.abs(np.sin(i*3.1)),-.005+np.cos(t+.1*s)*(.105))
        if abs(t)<.42 : continue
        d=U(d,cap(P,b,e,.0155,.0025),.006)
    d=np.maximum(d,-ell(P,(0,.165,-.012),(.068,.078,.086))); d=S(d,ell(P,(0,.09,.12),(.036,.105,.07)),.006)
    return d+.0016*np.sin((x+.3*z+.012*np.sin(y*25))*700)
def make_tiktik():
    ms=[mesh('skin',tik_head,(-.095,-.09,-.115),(.095,.32,.13),.0026,tik_hpaint,head_masks),mesh('hair',tik_hair,(-.14,-.30,-.15),(.14,.30,.14),.0038)]
    b=mesh('skin',tik_body,(-.24,-.16,-.13),(.24,.76,.12),.0052,tik_paint)
    glb.write(f'{OUT}/tiktik_head.glb',ms); glb.write(f'{OUT}/tiktik_body.glb',[b]); return 'tiktik '+str([len(m['v']) for m in ms+[b]])
def make_person(name):
    p={**BASE,**PEOPLE[name]}
    ms=[mesh('skin',head_fn(p),(-.095,-.085,-.115),(.095,.265,.125),.0024,head_paint(p),head_masks),
        mesh('hair',hair_fn(p),(-.105,-.045,-.175),(.105,.285,.115),.0040)]
    hood=mesh('hood',hood_fn(p),(-.17,-.10,-.20),(.17,.33,.18),.0052)
    body=mesh('cloth',body_fn(p),(-.42,.36,-.33),(.42,1.46,.33),.0105); legs=mesh('legs',legs_fn,(-.16,0,-.12),(.16,.70,.18),.009)
    glb.write(f'{OUT}/{name}_head.glb',ms+[hood]); glb.write(f'{OUT}/{name}_body.glb',[body,legs])
    return name+': '+' '.join(f"{m['name']} {len(m['v'])}" for m in ms+[hood,body,legs])
if __name__=='__main__':
    os.makedirs(OUT,exist_ok=True); want=sys.argv[1:] or list(PEOPLE)+['tiktik','arm:plain','arm:fine','arm:wrong','arm:bare']
    with ProcessPoolExecutor(5) as ex:
        for r in [ex.submit(make_arm,w[4:]) if w.startswith('arm:') else ex.submit(make_tiktik) if w=='tiktik' else ex.submit(make_person,w) for w in want]: print(r.result(),flush=True)
