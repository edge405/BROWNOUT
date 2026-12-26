"""Sculpts the Tiktik as a signed distance field: python art/bird.py. Metres, +Y up, facing +Z.
Channels: COLOR rgb = tint, COLOR a = blink mask, UV.x = jaw mask, UV.y = smile mask (unused by a bird)."""
import os, sys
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

def sym(P): Q=P.copy(); Q[:,0]=np.abs(Q[:,0]); return Q
def write(name,ms): glb.write(f"{OUT}/{name}.glb",ms); return name+" "+" ".join(f"{m['name']} {len(m['v'])}" for m in ms)
def fur(P,f,amp):   # downward clumps with no visible repeat
    x,y,z=P.T; w=.02*np.sin(y*f*.21+x*f*.13)+.03*np.sin(z*f*.17+y*f*.09); out=0
    for k,(a,b,c) in enumerate(((1,.18,.55),(-.62,.25,.95),(.35,.12,-1.1),(1.45,.30,-.4),(-1.2,.22,.3))): out=out+np.sin((x*a+y*b+z*c+w*(1+k*.4))*f*(1+.23*k)+k*1.9)
    return amp*.42*out

# --- Tiktik, the bird that is not quite a bird
def bird(P):
    x,y,z=P.T; Q=sym(P); d=U(ell(P,(0,0,-.02),(.075,.070,.150)),ell(P,(0,.045,.150),(.050,.048,.058)),.05); d=U(d,cap(P,(0,.040,.19),(0,.015,.345),.018,.004),.012); d=U(d,cap(Q,(.02,-.0,-.14),(.055,-.01,-.32),.022,.010),.02); d=U(d,cap(Q,(.028,-.05,-.03),(.034,-.17,-.01),.010,.007),.012); return d+fur(P,230,.0030)
def bwing(P):
    x,y,z=P.T; u=np.clip(x/.55,0,1); d=np.maximum(np.maximum(np.abs(y-.05*np.sin(u*3))-.0095,-x),np.maximum(z-.055+.09*u*u,-(z+.17*(1-u*.55)+.02*np.sin(x*80)))); d=np.maximum(d,x-.56); return U(d,cap(P,(0,0,.03),(.55,.0,-.03),.014,.004),.012)
def make_tiktik_bird(): return write('tiktik_bird',[mesh('body',bird,(-.10,-.20,-.34),(.10,.12,.37),.0055),mesh('wing',bwing,(-.03,-.05,-.22),(.58,.09,.09),.0058)])

if __name__=='__main__': print(make_tiktik_bird())
