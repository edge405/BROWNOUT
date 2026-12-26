"""Hair as thin cards that follow the scalp. UV.x picks a strand pattern, UV.y runs from root to tip."""
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
import body as B
from wear import mannequin
step = B.step
STYLES = {}

def scalp(v, line=1.636, side=True):
    """Points on the head where hair grows, spread evenly."""
    x, y, z = B.CANON.T; ax = np.abs(x); k = z+np.clip(y+.10, 0, .10)*.55 > line
    k |= (y > -.045+.25*np.clip(1.5737-z, 0, .1)*-1) & (z+.25*np.clip(y,0,.1) > 1.512); k &= ~((B.g((.090,-.005,1.553), (.017,.034,.040)) > .25) & (ax > .066)); k &= B.HEAD > .5; return k

def seeds(v, keep, count, seed=1):
    r = np.random.default_rng(seed); tri, area = [], []
    for q in B.FACES:
        if keep[q].all():
            for k in range(1, len(q)-1): t = (q[0], q[k], q[k+1]); tri.append(t); area.append(np.linalg.norm(np.cross(v[t[1]]-v[t[0]], v[t[2]]-v[t[0]])))
    tri = np.array(tri); area = np.array(area); i = r.choice(len(tri), count*6, p=area/area.sum()); a, b = r.random((2, count*6)); s = a+b > 1; a[s], b[s] = 1-a[s], 1-b[s]
    p = v[tri[i,0]]*(1-a-b)[:,None]+v[tri[i,1]]*a[:,None]+v[tri[i,2]]*b[:,None]; got = []; need = (area.sum()/2/count)**.5*.72
    grid = {}
    for k, q in enumerate(p):
        c = tuple(np.floor(q/need).astype(int)); near = [m for dx in (-1,0,1) for dy in (-1,0,1) for dz in (-1,0,1) for m in grid.get((c[0]+dx, c[1]+dy, c[2]+dz), ())]
        if all(np.linalg.norm(p[m]-q) > need for m in near): grid.setdefault(c, []).append(k); got.append(k)
        if len(got) >= count: break
    return p[got], r

def strands(v, roots, r, flow, length, segs=5, width=.011, lift=.004, sag=0., curl=0., gap=.003, bone='head', stick=1.):
    """flow(p) -> direction. Cards creep over the head, held just above it, then hang."""
    tree = BVHTree.FromPolygons(mannequin(v, False).tolist(), B.FACES); vs, ns, uv, fs, tag = [], [], [], [], []
    centre = np.array((0, .0, 1.60))
    for i, p in enumerate(roots):
        ln = (length(p) if callable(length) else length)*r.uniform(.75, 1.15); 
        if ln < .004: continue
        q = p.copy(); d = flow(p)+r.normal(size=3)*.18; pts, nn = [], []; u = r.integers(0, 4)/4; h = lift*r.uniform(.5, 1.3); twist = r.normal()*curl
        for s in range(segs+1):
            t = s/segs; hit, n, _, _ = tree.find_nearest(Vector(q)); n = np.array(n); hit = np.array(hit); over = (q-hit)@n
            target = gap+h*np.sin(min(1, t*1.4)*np.pi*.5); 
            if over < target or t < stick: q = q+n*(target-over)*(1 if over < target else .6)
            pts.append(q.copy()); nn.append(n); d = d-n*(d@n)*(1 if t < stick else .3); d = d/(np.linalg.norm(d)+1e-9); d = d+np.array((0,0,-1.))*sag*(1+t); d = d+np.cross(n, d)*twist; d /= np.linalg.norm(d); q = q+d*ln/segs
        pts, nn = np.array(pts), np.array(nn); a = len(vs)
        for s in range(segs+1):
            t = pts[min(s+1, segs)]-pts[max(s-1, 0)]; t /= np.linalg.norm(t)+1e-9; side = np.cross(t, nn[s]); side /= np.linalg.norm(side)+1e-9; w = width*.5*(1-.45*(s/segs)**2)
            vs += [pts[s]-side*w, pts[s]+side*w]; m = nn[s]+.4*(pts[s]-centre)/np.linalg.norm(pts[s]-centre); m /= np.linalg.norm(m); ns += [m-side*.12, m+side*.12]; uv += [(u+.005, s/segs), (u+.245, s/segs)]; tag += [i/len(roots)]*2
            if s: k = a+2*(s-1); fs += [(k, k+1, k+3), (k, k+3, k+2)]
    v_, n_ = np.array(vs), np.array(ns); n_ /= np.linalg.norm(n_, axis=1, keepdims=True); shade = np.array(tag)*7.13 % 1
    j = np.zeros((len(v_),4), int); j[:,0] = B.BONES.index(bone); w = np.zeros((len(v_),4)); w[:,0] = 1; c = np.ones((len(v_),4)); c[:,0] = shade
    return dict(name='hair', v=v_, n=n_, f=np.array(fs), uv=np.array(uv), c=c, j=j, w=w)

def style(fn): STYLES[fn.__name__] = fn; return fn

@style
def crop(f, v):
    """A short men's cut, brushed forward from the crown."""
    k = scalp(v, f.get('skin', {}).get('hairline', 1.632)-.004); p, r = seeds(v, k, f.get('locks', 620), 3); crown = np.array((.004, .045, 1.688-.02*0))
    def flow(q): d = (q-crown)*np.array((1.,1.,.6)); d /= np.linalg.norm(d)+1e-9; return d+np.array((.25,-.55,-.10))
    return [strands(v, p, r, flow, lambda q: .018+.022*step(1.60, 1.66, q[2]), 3, .0095, .0050, .0, .12, .0012)]

@style
def fringe(f, v):
    """Longer on top, falling over the forehead."""
    k = scalp(v, f.get('skin', {}).get('hairline', 1.632)-.004); p, r = seeds(v, k, f.get('locks', 560), 5); crown = np.array((.012, .040, 1.69))
    def flow(q): d = (q-crown)*np.array((1.,1.,.6)); d /= np.linalg.norm(d)+1e-9; return d+np.array((.30,-.45,-.15))
    return [strands(v, p, r, flow, lambda q: .024+.040*step(1.60, 1.66, q[2]), 4, .011, .0075, .05, .15, .0015, stick=.75)]

def pulled(f, v, knot, count):
    k = scalp(v, f.get('skin', {}).get('hairline', 1.630)-.010); p, r = seeds(v, k, count, 7); knot = np.array(knot)
    return strands(v, p, r, lambda q: (knot-q)/(np.linalg.norm(knot-q)+1e-9), lambda q: np.linalg.norm(knot-q)*1.08+.006, 7, .0085, .0065, 0, .05, .0020), r

def ball(centre, size, count, r):
    c = np.array(centre); vs = []; d = r.normal(size=(count,3)); d /= np.linalg.norm(d, axis=1, keepdims=True); V, N, U, F, C = [], [], [], [], []
    for i, n in enumerate(d):
        t = np.cross(n, (0,.25,1)); t /= np.linalg.norm(t); a = len(V); ln = size*1.5; u = r.integers(0,4)/4
        for s in range(5):
            th = (s/4-.5)*ln/size; q = c+(n*np.cos(th)+t*np.sin(th))*size*r.uniform(.94,1.05); m = (q-c)/np.linalg.norm(q-c); w = np.cross(t, n)*.0055
            V += [q-w, q+w]; N += [m, m]; U += [(u+.005, s/4*.7+.05), (u+.245, s/4*.7+.05)]; C += [i/count]*2
            if s: k = a+2*(s-1); F += [(k,k+1,k+3), (k,k+3,k+2)]
    j = np.zeros((len(V),4), int); j[:,0] = B.BONES.index('head'); w = np.zeros((len(V),4)); w[:,0] = 1; col = np.ones((len(V),4)); col[:,0] = np.array(C)*5.3 % 1
    return dict(name='hair', v=np.array(V), n=np.array(N), f=np.array(F), uv=np.array(U), c=col, j=j, w=w)

def join(parts):
    o = 0; out = {k: [] for k in ('v','n','f','uv','c','j','w')}
    for m in parts:
        for k in out: out[k].append(m[k]+o if k == 'f' else m[k])
        o += len(m['v'])
    return {**{k: np.concatenate(q) for k, q in out.items()}, 'name': 'hair'}

def back_of(v): h = v[(B.Z > 1.52) & (B.HEAD > .9)]; return h[:,1].max()

@style
def bun(f, v):
    y = back_of(v); z = v[B.Z > 1.6][:,2].max()-.075; m, r = pulled(f, v, (0, y+.004, z), 900); return [join([m, ball((0, y+.016, z), .030, 110, r)])]

def tail(v, at, r, count, long, spread=.016, curl=.0, sag=.35):
    p = np.array(at)+r.normal(size=(count,3))*spread*.5; return strands(v, p, r, lambda q: np.array((0,.55,-.5))+r.normal(size=3)*.12, long, 9, .012, .004, sag, curl, .008, stick=0.)

@style
def ponytail(f, v):
    y = back_of(v); z = v[B.Z > 1.6][:,2].max()-.055; m, r = pulled(f, v, (0, y+.002, z), 900); return [join([m, tail(v, (0, y+.012, z), r, 110, .20)])]

@style
def bob(f, v):
    """Chin-length, parted, with a slight wave."""
    k = scalp(v, f.get('skin', {}).get('hairline', 1.632)-.006); p, r = seeds(v, k, f.get('locks', 760), 9); part = f.get('part', .018)
    def flow(q): s = 1. if q[0] > part else -1.; front = q[1] < -.050; return np.array((s*(2.6 if front else 1.1), 1.25 if front else .25, -.22 if front else -.6))
    return [strands(v, p, r, flow, lambda q: .075+.10*step(1.50, 1.66, q[2]), 9, .014, .010, .30, .10, .002, stick=.45)]

@style
def long(f, v):
    """Wet hair hanging past the shoulders, over part of the face."""
    o = B.head_shift(f['shape']); k = scalp(v, f.get('skin', {}).get('hairline', 1.628)); p, r = seeds(v, k, f.get('locks', 820), 11); part = f.get('part', -.012); over = f.get('veil', .5)
    def flow(q): s = 1. if q[0] > part else -1.; front = q[1]-o[1] < -.055; return np.array((s*(.75 if front else 1.), (.10 if r.random() < over else .8) if front else .35, -.6))
    m = strands(v, p, r, flow, lambda q: f.get('hang', .46)*(.75+.35*step(1.50,1.68,q[2]-o[2])), 16, f.get('lock', .015), .009, .42, .05, .004, stick=.20); return [settle(m, v)]

def settle(m, v):
    """Hair below the jaw rests on the shoulders, so it follows them more than the head."""
    J = B.joints(v); top, low = J[B.JOINTS.index('neck')][2]+.03, J[B.JOINTS.index('chest')][2]; t = step(top, low, m['v'][:,2])*.85; m['j'][:,1] = B.BONES.index('chest'); m['w'][:,0] = 1-t; m['w'][:,1] = t; return m

def beard(f, v):
    o = B.head_shift(f['shape']); q = B.CANON; ax = np.abs(q[:,0]); k = (q[:,1] < -.02) & (q[:,2] < 1.512) & (q[:,2] > 1.435) & (B.HEAD > .6) & ~((ax < .027) & (np.abs(q[:,2]-1.4968) < .014) & (q[:,1] < -.10)); k |= (ax < .030) & (np.abs(q[:,2]-1.517) < .006) & (q[:,1] < -.11)
    p, r = seeds(v, k, 420, 13); return strands(v, p, r, lambda q: np.array((np.sign(q[0])*.25, -.35, -1.)), lambda q: f['beard']*(.45+.55*np.exp(-(q[0]/.05)**2)), 8, .014, .006, .55, .04, .003, stick=.0)

def grow(name, f, v, n):
    import beasts
    out = STYLES[f['hair']](f, v) if f.get('hair') else []
    if f.get('beard'): out.append(beard(f, v))
    if f.get('coat'): out += f['coat'](beasts, v)
    return [join(out)] if out else []
