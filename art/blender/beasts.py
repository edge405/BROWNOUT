"""Parts that only creatures have: fur, manes, tails, hooves, torn flesh and wings."""
import numpy as np
import body as B, hair
from outfits import Piece, mesh, finish
from wear import Garment, ISARM, step
Z, AX = B.Z, B.AX
CUT = 1.045                                             # where the manananggal comes apart

def cut_mask(which):
    """Vertices that stay when a body is parted at the waist, along an uneven line."""
    line = CUT+.010*np.sin(np.arctan2(B.Y, B.X)*7)+.006*np.sin(np.arctan2(B.Y, B.X)*17); arm = ISARM > .5
    return (Z > line) | arm if which == 'upper' else (Z < line) & ~arm

def tube(path, radius, sides=9):
    path = np.array(path, float); n = len(path); radius = np.broadcast_to(radius, n); v, f = [], []; up = np.array((.3,.9,.1))
    for i in range(n):
        t = path[min(i+1, n-1)]-path[max(i-1, 0)]; t /= np.linalg.norm(t)+1e-9; a = np.cross(t, up); a /= np.linalg.norm(a); b = np.cross(t, a)
        for k in range(sides): c = 2*np.pi*k/sides; v.append(path[i]+(a*np.cos(c)+b*np.sin(c))*radius[i])
        if i:
            for k in range(sides): j = (k+1) % sides; q = (i-1)*sides; f.append([q+k, q+j, q+sides+j, q+sides+k])
    return np.array(v), f

def join(parts):
    """[(v, faces, colour)] into one Piece-ready set."""
    V, F, C, o = [], [], [], 0
    for v, f, c in parts: V.append(v); F += [[i+o for i in q] for q in f]; C.append(np.broadcast_to(np.array(c, float), (len(v),3))); o += len(v)
    return np.concatenate(V), F, np.concatenate(C)

def solid(name, parts, bone):
    v, f, c = join(parts); w = np.zeros((len(v), len(B.BONES)))
    if isinstance(bone, str): w[:, B.BONES.index(bone)] = 1
    else: w = bone(v)
    return mesh(name, Piece(v, f, w), c)

def gore(v, which):
    """What shows where the waist was: a wet uneven face, the end of the spine, and for the top half what hangs out."""
    keep = cut_mask(which); stay = [q for q in B.FACES if keep[q].all()]; gone = np.zeros(len(v), bool); gone[[i for q in B.FACES if not keep[q].all() for i in q]] = True; edge = np.zeros(len(v), bool); edge[[i for q in stay for i in q]] = True; ring = v[edge & gone & (ISARM < .3)]; c = ring.mean(0); s = 1 if which == 'lower' else -1; r = np.random.default_rng(4)
    a = np.arctan2(ring[:,1]-c[1], ring[:,0]-c[0]); d = np.hypot(ring[:,0]-c[0], ring[:,1]-c[1]); N, R = 44, 9; V, F, C = [], [], []
    for i in range(R):
        t = 1-i/(R-1)
        for k in range(N):
            th = 2*np.pi*k/N-np.pi; near = np.exp(-(((a-th+np.pi) % (2*np.pi)-np.pi)/.07)**2)+1e-9; rad = (d*near).sum()/near.sum(); rim = (ring[:,2]*near).sum()/near.sum()-c[2]; lump = np.sin(th*5+i*1.7)*np.cos(i*1.3+th*2)
            V.append(c+np.array((np.cos(th)*rad*t*1.004, np.sin(th)*rad*t*1.004, s*(.026*(1-t**4)+.012*lump*(i > 0))+rim*t**2))); C.append((1.15,.75,.55) if i < 1 else ((.62,.045,.04) if lump > -.2 else (.32,.02,.025)))
            if i: j = (k+1) % N; q = (i-1)*N; F.append([q+k, q+j, q+N+j, q+N+k])
    parts = [(np.array(V), F, np.array(C))]; back = np.array((0, c[1]+.055, c[2]))
    for i in range(3 if which == 'lower' else 6):                                                   # vertebrae
        z = s*(.012+i*.024); p = [back+np.array((0,.004*i,z-.010)), back+np.array((0,.004*i,z-.008)), back+np.array((0,.004*i,z+.008)), back+np.array((0,.004*i,z+.010))]; parts.append((*tube(p, [.004,.019-.0015*i,.019-.0015*i,.004]), (.62,.46,.32)))
        for x in (-1, 1): parts.append((*tube([back+np.array((x*.012,.004*i,z)), back+np.array((x*.036,.012+.004*i,z+s*.004))], [.006,.003], 6), (.58,.42,.30)))
    if which == 'upper':
        for i in range(8):
            q = c+np.array((r.uniform(-.09,.09), r.uniform(-.055,.05), .01)); ln = r.uniform(.12,.42); ph = r.uniform(0, 6, 3); p = []
            for t in np.linspace(0, 1, 16): p.append(q+np.array((.034*np.sin(t*(5+ph[2])*ln*3+ph[0])*t**.5, .028*np.sin(t*(4+ph[1])*ln*3+ph[1])*t**.5, -ln*t)))
            fat = i < 4; parts.append((*tube(p, (.0135 if fat else .004)*(1-.55*np.linspace(0,1,16)**4)*(1+.12*np.sin(np.linspace(0,30,16)))), (.40,.075,.065) if fat else (.36,.03,.035)))
    return solid('gore', parts, 'spine' if which == 'upper' else 'hips')

def skirt(v, top=1.0, hem=.45, flare=.16, ease=.012, extra=.03, ragged=0., frames=20, thighs=.62):
    keep = (Z < top) & (Z > .885) & (ISARM < .4); g = Garment(v, keep); g.push(ease).smooth(16, .5, None, .006); loops = g.edge(); low = min(loops, key=lambda l: g.v[l,2].mean()); hi = max(loops, key=lambda l: g.v[l,2].mean())
    # Below the hips a skirt hangs as one tube, so keep only the longest low edge.
    z0 = g.v[low,2].mean(); n = max(3, int((z0-hem)/.035)); dz = (z0-hem)/n; g.v[low,2] = z0
    def down(q):
        c = q.mean(0); d = q-c; d[:,2] = 0; r = q+d/(np.linalg.norm(d, axis=1, keepdims=True)+1e-9)*dz*flare; r[:,2] = q[:,2]-dz; return r
    b = B.BONES.index
    def weight(q, w): w = w*0; t = np.clip((z0-q[:,2])/.36, 0, thighs); side = step(-.09, .09, q[:,0]); w[:,b('hips')] = 1-t; w[:,b('thigh.l')] = t*side; w[:,b('thigh.r')] = t*(1-side); return w
    g.grow(low, [down]*n, weight); g.pin[g.canon[:,2] > top-.03] = 1; g.pin[len(g.canon)-n*len(low):] = 0; g.split(); g.fall(frames, extra, .8); return finish(g, ragged)

# --- hair that grows from the body -----------------------------------------------------------------------------------
def rooted(m, v, segs):
    """Gives each card the weights of the skin it grows from."""
    from mathutils.kdtree import KDTree
    t = KDTree(len(v)); [t.insert(p, i) for i, p in enumerate(v)]; t.balance(); row = 2*(segs+1); near = [t.find(m['v'][k])[1] for k in range(0, len(m['v']), row)]
    j = np.argsort(-B.W[near], 1)[:,:4]; w = np.take_along_axis(B.W[near], j, 1); w /= w.sum(1, keepdims=True); m['j'] = np.repeat(j, row, 0); m['w'] = np.repeat(w, row, 0); return m

def fur(v, keep, count, length, seed=2, width=.020, lift=.010, flow=None, segs=3):
    """Short coarse hair lying down along the limbs."""
    p, r = hair.seeds(v, keep, count, seed); J = B.joints(v); down = np.array((0,.25,-1.))
    return rooted(hair.strands(v, p, r, flow or (lambda q: down), length, segs, width, lift, .05, .25, .002, stick=.55), v, segs)

def ridge(v, path, count, length, seed=3, width=.024, spread=.012, lean=(0,.9,-.5), segs=6, sag=.25):
    """A mane: cards standing along a line, falling to both sides."""
    r = np.random.default_rng(seed); path = np.array(path, float); t = np.linspace(0, len(path)-1, count); p = np.stack([np.interp(t, np.arange(len(path)), path[:,k]) for k in range(3)], 1)+r.normal(size=(count,3))*spread
    return rooted(hair.strands(v, p, r, lambda q: np.array(lean)+np.array((r.normal()*.8,0,0)), length, segs, width, .012, sag, .1, .004, stick=.10), v, segs)

def spine_line(v, top, bottom, n=12):
    """Points down the middle of the back, on the skin."""
    k = (AX < .012) & (B.Y > -.02); out = []
    for z in np.linspace(top, bottom, n):
        near = k & (np.abs(Z-z) < .018)
        if near.any(): i = np.where(near)[0]; out.append(v[i[np.argmax(B.Y[i])]])
    return out

def hooves(v):
    """Split hooves over the toes; the rest of the foot becomes the lower leg."""
    parts = []; ids = []
    for s, side in ((1, 'l'), (-1, 'r')):
        k = B.W[:, B.BONES.index('toe.'+side)] > .5; q = v[k]; c = q.mean(0); y0, y1 = q[:,1].min(), q[:,1].max(); w = (q[:,0].max()-q[:,0].min())/2; h = q[:,2].max()-q[:,2].min()
        for x in (-1, 1):
            p = [(c[0]+x*w*.45, y1+.030, c[2]+.010), (c[0]+x*w*.47, y1+.004, c[2]+.006), (c[0]+x*w*.50, (y0+y1)/2, c[2]), (c[0]+x*w*.52, y0-.018, c[2]-.004), (c[0]+x*w*.50, y0-.022, c[2]-.004)]
            a, f = tube(p, np.array((.60,.72,.84,.96,.05))*w*.78, 14); parts.append((a, f, (.13,.105,.09))); ids += ['toe.'+side]*len(a)
    def weight(v): w = np.zeros((len(v), len(B.BONES))); w[np.arange(len(v)), [B.BONES.index(i) for i in ids]] = 1; return w
    return solid('hoof', parts, weight)

def tail(v, length=.55, seed=8):
    k = (AX < .015) & (np.abs(Z-.93) < .02) & (B.Y > 0); at = v[k][np.argmax(v[k][:,1])]; r = np.random.default_rng(seed); path = np.array([at+np.array((0, -.02+length*(.25*t+.35*t*t), .02-length*t)) for t in np.linspace(0, 1, 14)]); n = 150
    t = r.uniform(0, 1, n)**.8; p = np.stack([np.interp(t*13, np.arange(14), path[:,i]) for i in range(3)], 1)+r.normal(size=(n,3))*.008; m = hair.strands(v, p, r, lambda q: np.array((r.normal()*.3,.35+r.normal()*.2,-1.)), .16, 4, .020, .004, .1, .1, .004, stick=0.)
    m['j'][:] = 0; m['w'][:] = 0; m['j'][:,0] = B.BONES.index('hips'); m['w'][:,0] = 1; return m

# --- wings --------------------------------------------------------------------------------------------------------------
def wing():
    """One left wing in its own file: upper arm, forearm and four long fingers with skin between. Hangs from the origin."""
    P = {'arm': (0,0,0), 'fore': (.50,.06,.26), 'wrist': (1.02,-.02,.60)}; tips = [(2.30,.05,.62), (2.18,.09,-.10), (1.74,.12,-.62), (1.18,.12,-.86)]; mids = [(1.68,-.02,.76), (1.62,.0,.36), (1.38,.02,.02), (1.08,.02,-.12)]
    names = ['arm','fore']; pos = [P['arm'], P['fore']]; par = [-1, 0]
    for i in range(4): names += [f'f{i}a', f'f{i}b']; par += [1, len(names)-2]; pos += [P['wrist'], mids[i]]
    bones = [(n, p, np.array(q, float)) for n, p, q in zip(names, par, pos)]; B_ = len(names); V, F, C, W = [], [], [], []
    def add(v, f, c, w): o = sum(map(len, V)); V.append(v); F.extend([[i+o for i in q] for q in f]); C.append(np.broadcast_to(np.array(c, float), (len(v),3))); W.append(w)
    one = lambda n, b: np.eye(B_)[np.full(n, b)]
    A, E, H = (np.array(P[k], float) for k in ('arm','fore','wrist'))
    def rod(a, b, r0, r1, bone, c=(.9,.72,.66)):
        t = np.linspace(0, 1, 7); p = a*(1-t)[:,None]+b*t[:,None]; r = r0*(1-t)+r1*t; r[0] *= 1.25; r[-1] *= 1.2; v, f = tube(p, r, 8); add(v, f, c, one(len(v), bone))
    rod(A, E, .034, .024, 0); rod(E, H, .025, .017, 1); rod(H, H+np.array((.02,-.05,.13)), .010, .001, 1, (.25,.2,.16))
    M, T = [np.array(m, float) for m in mids], [np.array(m, float) for m in tips]
    for i in range(4): rod(H, M[i], .013, .009, 2+2*i); rod(M[i], T[i], .009, .003, 3+2*i)
    def along(k, t):
        """Point and weights on spoke k (0-3 fingers, 4 the arm back to the shoulder and down the ribs)."""
        w = np.zeros(B_)
        if k < 4:
            a = np.linalg.norm(M[k]-H); b = np.linalg.norm(T[k]-M[k]); d = t*(a+b)
            if d < a: w[2+2*k] = 1; p = H+(M[k]-H)*d/a
            else: w[3+2*k] = 1; p = M[k]+(T[k]-M[k])*(d-a)/b
            s = np.clip((d-a)/.14+.5, 0, 1); w[2+2*k], w[3+2*k] = 1-s, s; return p, w
        q = np.array([H, E, A, (.02,.03,-.30), (.0,.03,-.62)]); d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))]; x = t*d[-1]; p = np.array([np.interp(x, d, q[:,i]) for i in range(3)])
        s = np.clip((x-d[1])/.2+.5, 0, 1); w[1], w[0] = 1-s, s; return p, w
    n, m = 22, 12
    for k in range(4):
        v, w = [], []
        for i in range(n):
            t = i/(n-1); p0, w0 = along(k, t); p1, w1 = along(k+1, t)
            for j in range(m):
                u = j/(m-1); arch = np.sin(u*np.pi); q = p0*(1-u)+p1*u
                if k < 3 or t > .3: q = q+(H-q)*.17*arch*t**4*(1.4 if k == 3 else 1)                       # scalloped edge
                q = q+np.array((0,.055,0))*arch*np.sin(t*np.pi*.8)+np.array((0,.006,0))*np.sin(t*40+u*9)*arch; v.append(q); w.append(w0*(1-u)+w1*u)
        f = [[i*m+j, i*m+j+1, (i+1)*m+j+1, (i+1)*m+j] for i in range(n-1) for j in range(m-1)]; add(np.array(v), f, (1.,.9,.85), np.array(w))
    from build import tris, vnormal, four
    v = np.concatenate(V); f = tris(F); j, w = four(np.concatenate(W)); c = np.ones((len(v),4)); c[:,:3] = np.concatenate(C)
    return dict(name='wing', v=v, n=vnormal(v, f), f=f, uv=v[:,[0,2]].copy(), uv2=v[:,[1,1]].copy(), c=c, j=j, w=w), bones
