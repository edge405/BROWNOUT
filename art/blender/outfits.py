"""What people wear. Each outfit returns its meshes and which parts of the body it hides."""
import numpy as np
import body as B
from wear import Garment, ARM, ISARM, ISLEG, HANDY, step
X, Y, Z, AX = B.X, B.Y, B.Z, B.AX
TORSO = (Z < 1.405) & (Z > .5) & ~HANDY
def flatten(g, loop, z): g.v[loop,2] = z

def mesh(name, g, colour=None):
    from build import tris, vnormal, four
    f = tris(g.f); j, w = four(g.w); c = np.ones((len(g.v),4)); 
    if colour is not None: c[:,:3] = colour(g) if callable(colour) else colour
    return dict(name=name, v=g.v, n=vnormal(g.v, f), f=f, uv=g.rest[:,:2], uv2=np.stack([g.rest[:,2], np.clip(g.tag, 0, 1)], 1), c=c, j=j, w=w)

def placket(g, v, top, bottom, x=0., width=.018, snaps=6, colour=1.12):
    """The strip and snaps down the front of a coat."""
    from mathutils import Vector
    from mathutils.bvhtree import BVHTree
    from build import tris
    tree = BVHTree.FromPolygons(g.v.tolist(), g.f); rows = []; zs = np.linspace(top, bottom, 34)
    for z in zs:
        r = []
        for dx in (-width, -width*.9, width*.9, width):
            h, n, _, _ = tree.ray_cast(Vector((x+dx, -1, z)), Vector((0, 1, 0)))
            if h is None: r = None; break
            r.append(np.array(h)+np.array(n)*(.0008 if abs(dx) == width else .0032))
        if r: rows.append(r)
    P = np.array(rows).reshape(-1, 3); a = len(g.v); near = lambda q: np.argmin(np.linalg.norm(g.v-q, axis=1)); k = [near(q) for q in P]; V = [P]; F = []; ids = list(k)
    for i in range(len(rows)-1):
        for j in range(3): F.append([a+4*i+j, a+4*i+4+j, a+4*i+5+j, a+4*i+1+j])
    tag = [0.]*len(P); base = a+len(P)
    for s in np.linspace(1, len(rows)-3, snaps).astype(int):
        c = (np.array(rows[s][1])+np.array(rows[s][2]))/2; ring = [c+np.array((np.cos(t)*.0062, 0, np.sin(t)*.0062)) for t in np.linspace(0, 2*np.pi, 10, endpoint=False)]; top_ = [q*np.array((1,1,1))+np.array((0,-.0022,0))+(c-q)*.18 for q in ring]
        V.append(np.array(ring+top_+[c+np.array((0,-.0028,0))])); w0 = near(c); ids += [w0]*21; tag += [2.]*21
        for i in range(10): j = (i+1) % 10; F += [[base+i, base+j, base+10+j, base+10+i], [base+10+i, base+10+j, base+20]]
        base += 21
    V = np.concatenate(V); g.v = np.concatenate([g.v, V]); g.w = np.concatenate([g.w, g.w[ids]]); g.canon = np.concatenate([g.canon, g.canon[ids]]); g.tag = np.concatenate([g.tag, tag]); g.f += F; return g

def finish(g, ragged=0.):
    """Evens the hems (or tears them), folds them in and remembers where the cloth sat."""
    if ragged: tear(g, ragged)
    else: g.rim(16); g.hem()
    g.rest = g.v.copy(); return g

def tear(g, deep):
    """Cuts uneven strips up from the lowest edges."""
    r = np.random.default_rng(5); ph = r.uniform(0, 6, 5); low = min(g.v[l,2].mean() for l in g.edge()); a = np.arctan2(g.v[:,1], g.v[:,0]); line = low+deep*(.28+.25*np.sin(a*5+ph[0])+.22*np.sin(a*11+ph[1])+.20*np.sin(a*23+ph[2])); keep = g.v[:,2] > line; g.f = [f for f in g.f if keep[f].all()]

def sleeve_end(limit): return (ISARM < .5) | (ARM < limit)

def opening(z):
    """How far forward a hood reaches at height z, on the base body."""
    return np.interp(z, [1.42, 1.46, 1.50, 1.57, 1.625, 1.66, 1.70], [-.060, -.052, -.052, -.062, -.090, -.115, -.13])

def coat(v, p, f, hood=True, sleeve=1.82, hem=.60, ease=.016, flare=.10, extra=.022, bend=3., frames=22, ragged=0.):
    low = .935; keep = (Z > low-.012) & sleeve_end(sleeve) & (Z < 1.72)
    if hood: keep &= ~((Z > 1.425) & (Y < opening(Z)))
    else: keep &= (Z < 1.44) & ~((Z > 1.345) & (np.hypot(X, (Y-.012)*.95) < .068+.012*(Y > 0))) & ~((Y < -.02) & (Z > 1.375-(.065 if f.get('vneck') else 0)*np.clip(1-AX/.05, 0, 1)) & (AX < .07))
    keep &= ~((ISARM < .3) & (Z < low))
    g = Garment(v, keep); head = g.canon[:,2] > 1.42; arm = ISARM[g.ids]
    gap = ease*(1-arm*.25)+np.where(head, .006, 0)+.012*step(1.0, 1.9, ARM[g.ids])*arm
    g.push(gap).smooth(26, .5, np.where(head, 1., .75), gap*.72)
    if head.any(): g.smooth(40, .5, step(1.40, 1.46, g.canon[:,2]), .010); g.rim(12)
    loops = g.edge(); hips = min((l for l in loops if abs(g.v[l,0].mean()) < .06), key=lambda l: g.v[l,2].mean()); flatten(g, hips, low)
    n = max(3, int((low-hem)/.035)); dz = (low-hem)/n
    def down(q):
        c = q.mean(0); d = q-c; d[:,2] = 0; r = q+d/np.linalg.norm(d, axis=1, keepdims=True)*dz*flare; r[:,2] = q[:,2]-dz; return r
    th = [B.BONES.index('thigh.l'), B.BONES.index('thigh.r')]; hi = B.BONES.index('hips')
    def weight(q, w):
        w = w*.0; t = np.clip((low-q[:,2])/.42, 0, .62); side = step(-.09, .09, q[:,0]); w[:,hi] = 1-t; w[:,th[0]] = t*side; w[:,th[1]] = t*(1-side); return w
    if hem < low-.02: g.grow(hips, [down]*n, weight)
    if hood:
        g.pin = step(1.56, 1.64, g.canon[:,2])*.6
        face = max((l for l in g.edge() if g.v[l,2].mean() > 1.3), key=len, default=None)
        if face is not None: g.pin[face] = 1
    else:
        g.pin = step(1.32, 1.385, g.canon[:,2])*.5 if sleeve > .2 else step(1.20, 1.31, g.canon[:,2])*.97
        g.pin[max((l for l in g.edge() if g.v[l,2].mean() > 1.3 and abs(g.v[l,0].mean()) < .05), key=len)] = 1
    g.split().rim(6)
    g.fall(frames, extra, bend); return finish(g, ragged)

def trousers(v, p, length=.075, top=1.0, ease=.017, extra=.03, frames=18, wide=.016):
    keep = (Z < top) & (Z > length) & (ISARM < .4) & ~HANDY; g = Garment(v, keep)
    low = 1-step(length, .75, g.canon[:,2]); g.push(np.where(g.canon[:,2] > top-.09, .006, ease+wide*low)).smooth(22, .5, None, .005); g.split(); g.pin[g.canon[:,2] > top-.035] = 1
    g.fall(frames, extra, .8); return finish(g)

def hidden(torso=True, sleeve=1.6, legs=.14, neck=1.355):
    h = np.zeros(len(X), bool)
    if torso: h |= (Z < neck) & (Z > .80) & (ISARM < .5) | ((ISARM >= .5) & (ARM < sleeve))
    if legs is not None: h |= (Z < .95) & (Z > legs) & (ISARM < .5) & ~HANDY
    return h


class Piece:
    """Hand-made geometry that rides on something else."""
    def __init__(s, v, f, w): s.v, s.f, s.w = np.array(v, float), f, w; s.tag = np.zeros(len(s.v)); s.canon = s.v.copy(); s.rest = s.v.copy()
    n, edge = Garment.n, Garment.edge

def tree_of(*gs):
    from mathutils.bvhtree import BVHTree
    V, F, o = [], [], 0
    for g in gs: V.append(g.v); F += [[i+o for i in f] for f in g.f]; o += len(g.v)
    V = np.concatenate(V); return BVHTree.FromPolygons(V.tolist(), F), V, np.concatenate([g.w for g in gs])

class Skin:
    def __init__(s, v): s.v, s.f, s.w = v, B.FACES, B.W

def drape(path, width, gs, gap=.006, rows=5, seed=1, thick=.004):
    """A strip of cloth laid along a path over other surfaces: towels and scarves."""
    from mathutils import Vector
    tree, V, W = tree_of(*gs); path = np.array(path, float); d = np.r_[0, np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))]; n = max(12, int(d[-1]/.016)); P = np.stack([np.interp(np.linspace(0, d[-1], n), d, path[:,k]) for k in range(3)], 1); r = np.random.default_rng(seed); ph = r.uniform(0, 6, 4)
    for _ in range(6): P[1:-1] = P[1:-1]*.5+(P[2:]+P[:-2])*.25
    v = []
    for i in range(n):
        t = P[min(i+1, n-1)]-P[max(i-1, 0)]; t /= np.linalg.norm(t); o = P[i]-np.array((P[i][0]*.60, .012, min(P[i][2], 1.31))); o /= np.linalg.norm(o); side = np.cross(t, o); side /= np.linalg.norm(side)
        for k in range(rows):
            u = (k/(rows-1)-.5); q = P[i]+side*u*width; m = q-np.array((q[0]*.60, .012, min(q[2], 1.31))); m /= np.linalg.norm(m); h, _, _, _ = tree.ray_cast(Vector(q+m*.25), Vector(-m), .5)
            fold = .5+.5*np.sin(u*13+i*.18+ph[0])*np.cos(i*.30+u*5+ph[1]); v.append(np.array(h)+m*(gap+thick*2*fold) if h is not None else q)
    g = np.array(v).reshape(n, rows, 3)
    for _ in range(3): g[1:-1] = g[1:-1]*.6+(g[2:]+g[:-2])*.2; g[:,1:-1] = g[:,1:-1]*.7+(g[:,2:]+g[:,:-2])*.15
    v = g.reshape(-1, 3)
    v = np.array(v); f = [[i*rows+k, i*rows+k+1, (i+1)*rows+k+1, (i+1)*rows+k] for i in range(n-1) for k in range(rows-1)]
    near = [int(np.argmin(((V-q)**2).sum(1))) for q in v]; g = Piece(v, f, W[near]); return g

def cap(v, brim=.062, line=1.618, lift=.004):
    from wear import mannequin
    keep = (Z+np.clip(-Y-.02, 0, .1)*.10 > line) & (AX < .2); g = Garment(v, keep); g.tree = None; g.push(lift).rim(30)
    l = g.edge()[0]; q = g.v[l]; c = q.mean(0)
    for k in l: g.v[k,2] = g.v[k,2]*.3+c[2]*.7
    # Brim: a curved plate from the front of the band.
    fr = [i for i in l if g.v[i,1] < c[1]-.028]; fr.sort(key=lambda i: g.v[i,0]); m = len(fr); rows = 6; base = len(g.v); add = []; ids = []
    for r in range(rows):
        t = r/(rows-1)
        for k, i in enumerate(fr):
            u = (k/(m-1)-.5)*2; a = g.v[i]; out = brim*(1-u*u)**.62*t; add.append(a+np.array((0, -out, -out*.24-.010*u*u*t))); ids.append(i)
    g.f += [[base+r*m+k, base+r*m+k+1, base+(r+1)*m+k+1, base+(r+1)*m+k] for r in range(rows-1) for k in range(m-1)]
    g.v = np.concatenate([g.v, np.array(add)]); g.w = np.concatenate([g.w, g.w[ids]]); g.canon = np.concatenate([g.canon, g.canon[ids]]); g.tag = np.concatenate([g.tag, np.ones(len(add))])
    g.split(); g.rest = g.v.copy(); return g

def collar(g, top=1.40):
    """Stands the neck edge up into a small band."""
    l = max((l for l in g.edge() if g.v[l,2].mean() > 1.3), key=len); g.grow(l, [lambda q: q+np.array((0,0,.012))+(q.mean(0)-q)*np.array((.05,.05,0)), lambda q: q+(q-q.mean(0))*np.array((.10,.10,0))+np.array((0,0,-.014))]); return g

def tsinelas(v):
    """Rubber slippers: a slab the shape of the foot and a strap between the toes."""
    from mathutils import Vector
    V, F, T, W = [], [], [], []; foot = [B.BONES.index(k) for k in ('foot.l', 'toe.l')]
    for s in (1, -1):
        k = (Z < .06) & (X*s > 0); q = v[k]; c = q[:,:2].mean(0); y0, y1 = q[:,1].min()-.008, q[:,1].max()+.006; ring = []
        for y in np.linspace(y0+.001, y1-.001, 15):
            m = q[np.abs(q[:,1]-y) < .014]; m = m[m[:,2] < .035]; lo, hi = (m[:,0].min(), m[:,0].max()) if len(m) > 2 else (c[0], c[0]); u = (y-y0)/(y1-y0); e = 1-max(0, abs(2*u-1)-.72)/.28*.55; mid = (lo+hi)/2; ring.append((mid-(mid-lo+.006)*e, mid+(hi-mid+.006)*e, y))
        out = [(r[0], r[2]) for r in ring]+[(r[1], r[2]) for r in ring[::-1]]; n = len(out); a = len(V); low = q[:,2].min()
        for z in (low-.013, low+.0015): V += [(x, y, z) for x, y in out]; T += [0]*n
        F += [[a+i, a+(i+1) % n, a+n+(i+1) % n, a+n+i] for i in range(n)]; F += [[a+n+i, a+n+i+1, a+2*n-2-i, a+2*n-1-i] for i in range(n//2-1)]+[[a+i+1, a+i, a+n-1-i, a+n-2-i] for i in range(n//2-1)]
        toe = np.array((c[0]-s*.012, y0+.045, low+.02)); top = q[:,2].max()
        for side in (-1, 1):
            end = np.array(((ring[8][0]+.002) if side < 0 else (ring[8][1]-.002), ring[8][2], low+.004)); m = 9; b = len(V)
            for i in range(m):
                t = i/(m-1); p = toe*(1-t)+end*t; near = q[(np.abs(q[:,1]-p[1]) < .015) & (np.abs(q[:,0]-p[0]) < .010)]; p[2] = max(p[2], near[:,2].max()+.003 if len(near) else p[2]) if 0 < i < m-1 else p[2]; w = .0045+.004*t; V += [(p[0], p[1]-w, p[2]), (p[0], p[1]+w, p[2]+.001)]; T += [1, 1]
                if i: F.append([b+2*i-2, b+2*i, b+2*i+1, b+2*i-1])
        W += [foot[0] if s > 0 else B.BONES.index('foot.r')]*(len(V)-len(W))
    w = np.zeros((len(V), len(B.BONES))); w[np.arange(len(V)), W] = 1; ytoe = [np.interp(p[1], (-.10, -.06), (1, 0)) for p in V]
    for i, t in enumerate(ytoe):
        if t > 0: b = W[i]; w[i] = 0; w[i,b] = 1-t; w[i, B.BONES.index(B.BONES[b].replace('foot', 'toe'))] = t
    g = Piece(V, F, w); g.tag = np.array(T, float); return g

# --- what creatures have left ----------------------------------------------------------------------------------------
def gown(v, p, f, o):
    """A long white dress, torn at the ground."""
    c = coat(v, p, f, hood=False, **{**dict(sleeve=1.35, hem=.06, ease=.018, flare=.20, extra=.035, bend=.7, frames=26, ragged=.26), **o}); return [mesh('cloth', c)], hidden(sleeve=1.0, legs=.40, neck=1.34)
def robe(v, p, f, o): c = coat(v, p, f, **{**dict(hem=.05, ease=.020, flare=.16, extra=.035, bend=1.), **o}); return [mesh('cloth', c)], hidden(legs=.20)
def blouse(v, p, f, o): c = coat(v, p, f, hood=False, **{**dict(sleeve=.55, hem=.90, ease=.013, flare=.0, extra=.03, bend=.8, ragged=.13), **o}); return [mesh('cloth', c)], hidden(sleeve=.30, legs=None, neck=1.33) & (Z > 1.10)
def saya(v, p, f, o):
    from beasts import skirt
    return [mesh('cloth', skirt(v, **{**dict(top=1.03, hem=.36, flare=.24), **o}))], hidden(torso=False, legs=.50) & (Z < .90)
def bahag(v, p, f, o):
    from beasts import skirt
    return [mesh('cloth', skirt(v, **{**dict(top=.99, hem=.52, flare=.10, ragged=.16, extra=.02), **o}))], hidden(torso=False, legs=.72) & (Z < .93)
CREATURES = dict(gown=gown, robe=robe, blouse=blouse, saya=saya, bahag=bahag)

def dress(name, f, v):
    p = f['shape']; kind = f.get('wear', 'kapote'); out = []; o = f.get('fit', {})
    if kind == 'bare': return [], np.zeros(len(X), bool)
    if kind in CREATURES: return CREATURES[kind](v, p, f, o)
    snaps = lambda g: np.where(g.tag > 1.5, .22, 1.)[:,None]*np.ones(3)
    if kind in ('kapote', 'hoodie'):
        c = coat(v, p, f, **o); placket(c, v, 1.405, o.get('hem', .60)+.06, snaps=6 if kind == 'kapote' else 0, width=.018 if kind == 'kapote' else .006); c.rest = c.v.copy()
        out += [mesh('cloth', c, snaps), mesh('legs', trousers(v, p, top=o.get('hem', .6)+(.17 if kind == 'hoodie' else .07)))]; cover = hidden()
    elif kind == 'duster':                                      # the loose housedress every tita owns
        c = coat(v, p, f, hood=False, **{**dict(sleeve=.46, hem=.42, ease=.016, flare=.16, extra=.03, bend=.8), **o}); out += [mesh('cloth', c)]; cover = hidden(sleeve=.24, legs=.52, neck=1.34)
    elif kind in ('shirt', 'scrubs', 'jersey'):
        d = dict(shirt=dict(sleeve=.50, hem=.80), scrubs=dict(sleeve=.52, hem=.78, ease=.015), jersey=dict(sleeve=.10, hem=.74, ease=.018))[kind]
        c = coat(v, p, f, hood=False, **{**dict(flare=.10, extra=.026, bend=.8), **d, **o}); long = kind != 'jersey'
        out += [mesh('cloth', c), mesh('legs', trousers(v, p, length=.075 if long else .56, ease=.016 if long else .018, wide=.016 if long else .026, top=(o.get('hem') or d['hem'])+.05))]
        cover = hidden(sleeve={'jersey': -.05}.get(kind, .28), legs=.13 if long else .66, neck=1.335)
        if kind == 'jersey': cover &= ~((ARM < .12) & (ISARM > .3))
        if f.get('vest'):
            armw = c.w[:, [i for i, q in enumerate(B.BONES) if q.startswith(('upper','fore'))]].sum(1); q = c.canon; k = (armw < .42) & ~((q[:,1] < .0) & (q[:,2] > 1.16) & (np.abs(q[:,0]) < (q[:,2]-1.16)*.34))
            faces = [q for q in c.f if k[q].all()]; used = np.unique(np.concatenate(faces)); at = np.full(len(c.v), -1); at[used] = np.arange(len(used)); g = Piece((c.v+c.n()*.0085)[used], [at[q].tolist() for q in faces], c.w[used]); g.canon = c.canon[used]
            Garment.rim(g, 14); Garment.hem(g); g.rest = g.v.copy()
            band = lambda g: np.where((np.abs(g.v[:,2]-1.10) < .022) | (np.abs(np.abs(g.v[:,0])-.115) < .017) & (g.v[:,2] > 1.12), 1., 0.)[:,None]*np.array((1.6,1.6,1.3))+np.where((np.abs(g.v[:,2]-1.10) < .022) | (np.abs(np.abs(g.v[:,0])-.115) < .017) & (g.v[:,2] > 1.12), 0., 1.)[:,None]*np.array(f['vest'])
            out[0] = {**out[0], 'name': 'shirt'}; out.append(mesh('cloth', g, band)); c = g
    top = [c, Skin(v)]; J = B.joints(v); neck = J[B.JOINTS.index('neck')]
    if f.get('towel'):
        x = neck[0]; yb, zf = neck[1], neck[2]
        out.append(mesh('towel', drape([(x-.085,yb-.17,1.17), (x-.082,yb-.13,1.30), (x-.078,yb-.045,1.42), (x-.045,yb+.055,1.445), (x,yb+.080,1.448), (x+.045,yb+.055,1.445), (x+.078,yb-.045,1.42), (x+.084,yb-.13,1.30), (x+.090,yb-.17,1.12)], .085, top, .007)))
    if f.get('shawl'):
        out.append(mesh('towel', drape([(-.10,-.18,1.02), (-.13,-.17,1.16), (-.17,-.09,1.33), (-.15,.05,1.40), (0,.105,1.37), (.15,.05,1.40), (.17,-.09,1.33), (.13,-.17,1.16), (.10,-.18,1.00)], .20, top, .014, rows=11)))
    out.append(mesh('slippers', tsinelas(v), lambda g: np.where(g.tag > .5, 1., .35)[:,None]*np.ones(3)))
    if f.get('cap'): out.append(mesh('cap', cap(v), lambda g: np.ones((len(g.v), 3))))
    return out, cover
