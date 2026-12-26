"""Builds figures into assets/figures/*.glb.
    blender -b --factory-startup --python art/blender/build.py -- [name ...]"""
import bpy, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
import body as B, glb, hair, outfits, beasts
from people import FIGURES
OUT = os.path.join(B.ROOT, 'assets', 'figures'); os.makedirs(OUT, exist_ok=True)

def four(w):
    j = np.argsort(-w, 1)[:,:4]; q = np.take_along_axis(w, j, 1); return j, q/(q.sum(1, keepdims=True)+1e-9)

def tris(faces): return np.array([(f[0], f[k], f[k+1]) for f in faces for k in range(1, len(f)-1)])

def vnormal(v, f):
    a = np.cross(v[f[:,1]]-v[f[:,0]], v[f[:,2]]-v[f[:,0]]); n = np.zeros_like(v); [np.add.at(n, f[:,i], a) for i in range(3)]; return n/(np.linalg.norm(n, axis=1, keepdims=True)+1e-12)

def flesh(name, v, n, pick, keys=None):
    """Body faces `pick`, with atlas UVs. Vertices are doubled where the atlas has a seam."""
    at, idx, uv, f = {}, [], [], []
    for i in pick:
        r = []
        for k, q in enumerate(B.FACES[i]):
            u = B.UV[B.S[i]+k]; c = (q, round(u[0]*8192), round(u[1]*8192))
            if c not in at: at[c] = len(idx); idx.append(q); uv.append(u)
            r.append(at[c])
        f += [(r[0], r[k], r[k+1]) for k in range(1, len(r)-1)]
    if not f: return None
    idx = np.array(idx); uv = np.array(uv); uv[:,1] = 1-uv[:,1]; j, w = four(B.W[idx])
    m = dict(name=name, v=v[idx], n=n[idx], f=np.array(f), uv=uv, uv2=B.CANON[idx][:,1:], j=j, w=w, at=idx)
    if keys: m['keys'] = {k: (q[idx]-v[idx], B.normals(q)[idx]-n[idx]) for k, q in keys.items()}
    return m

def eyes(p, bones, size=.01195):
    vs, ns, fs, uv, j = [], [], [], [], []; e = B.eye_of(p); R, S = 14, 20
    for s, b in ((1, 'eye.l'), (-1, 'eye.r')):
        base = sum(map(len, vs)); q = []
        for a in np.linspace(0, np.pi*.62, R):
            for t in np.linspace(0, 2*np.pi, S, endpoint=False): q.append((np.sin(a)*np.cos(t), -np.cos(a), np.sin(a)*np.sin(t)))
        q = np.array(q); bulge = 1+.07*np.exp(-((q[:,0]**2+q[:,2]**2)/.16)**2); vs.append(q*bulge[:,None]*size+np.array((s*e[0], e[1], e[2]))); ns.append(q); uv.append(np.stack([q[:,0]*.5+.5, q[:,2]*.5+.5], 1))
        for a in range(R-1):
            for t in range(S): u = (t+1) % S; c = base+a*S; fs += [(c+t, c+S+t, c+S+u), (c+t, c+S+u, c+u)]
        j += [bones.index(b)]*len(q)
    j = np.array(j); J = np.zeros((len(j),4), int); J[:,0] = j; w = np.zeros((len(j),4)); w[:,0] = 1; v = np.concatenate(vs)
    f = np.array(fs); n = np.concatenate(ns); t = v[f]; 
    if (np.cross(t[:,1]-t[:,0], t[:,2]-t[:,0])*n[f[:,0]]).sum() < 0: f = f[:,::-1]
    return dict(name='eyes', v=v, n=n, f=f, uv=np.concatenate(uv), j=J, w=w)

def teeth(p, face, how=None):
    """Two arcs behind the lips, added to the face so they share its material. The lower one follows the jaw."""
    fem = p.get('fem', 0.); how = how or {}; dz = -.036*fem; hinge = B.hinge_of(p); vs, uv, fs, low = [], [], [], []
    for lower in (0, 1):
        n = 12
        for i in range(n):
            t = (i-(n-1)/2)/((n-1)/2); wide = .0225; x0 = t*wide; y0 = -.1295+.028*abs(t)**2.2; h = (.0085, .0075)[lower]*how.get('long', 1.)*(1 if not how.get('sharp') else (.55+.45*((i*7) % 3 == 0)))
            gum = 1.5035 if not lower else 1.4885; gum += dz; tip = gum+(-h if not lower else h*.9); d = wide/(n-1)*.93; base = len(vs); point = .35 if how.get('sharp') else .92
            for (dx, z, s) in ((-d, gum, 1), (d, gum, 1), (d*point, tip, 1), (-d*point, tip, 1)):
                vs.append((x0+dx, y0+(.0012 if z == gum else 0)+.006*abs(dx+t*.0)*abs(t), z)); low.append(lower)
            uv += [(.004,.004),(.03,.004),(.03,.02),(.004,.02)]; fs += [(base, base+1, base+2), (base, base+2, base+3)]
    v = np.array(vs); v = v+(B.beast(v-np.array((0,0,dz)), **p['beast'])*np.array((1,1,1)) if p.get('beast') else 0)+B.head_shift(p); f = np.array(fs); a = len(face['v']); N = np.tile((0,-1,0.), (len(v),1)); low = np.array(low, float)
    head = B.BONES.index('head'); j = np.zeros((len(v),4), int); j[:,0] = head; w = np.zeros((len(v),4)); w[:,0] = 1
    for k, q in (('v', v), ('n', N), ('uv', np.array(uv)), ('uv2', np.zeros((len(v),2))), ('j', j), ('w', w)): face[k] = np.concatenate([face[k], q])
    face['f'] = np.concatenate([face['f'], f+a]); an = np.radians(15)*low; t = v-hinge; m = v.copy(); m[:,1] = hinge[1]+t[:,1]*np.cos(an)-t[:,2]*np.sin(an); m[:,2] = hinge[2]+t[:,2]*np.cos(an)+t[:,1]*np.sin(an)
    z = np.zeros_like(v)
    for k, (dv, dn) in list(face['keys'].items()): face['keys'][k] = (np.concatenate([dv, m-v if k == 'jaw' else z]), np.concatenate([dn, z]))

def tongue(p, face, long=.16):
    """Kept in the mouth until the key of the same name draws it out."""
    dz = -.036*p.get('fem', 0.); n, m = 14, 8; v0, v1, f = [], [], []; a = len(face['v']); at = np.array((0, -.100, 1.4925+dz))
    for i in range(n):
        t = i/(n-1); r = .0145*(1-t**3*.55)
        for k in range(m):
            c = 2*np.pi*k/m; o = np.array((np.cos(c)*r, 0, np.sin(c)*r*.45)); v0.append(at+o*.8+np.array((0, -.022*t, 0))); w = long*t; v1.append(at+o+np.array((.012*np.sin(t*5), -.022-w*(.75-.35*t), -w*.62*t+.012*np.sin(t*4))))
            if i: j = (k+1) % m; q = a+(i-1)*m; f += [(q+k, q+j, q+m+j), (q+k, q+m+j, q+m+k)]
    shift = lambda v: v+(B.beast(np.array(v)-np.array((0,0,dz)), **p['beast']) if p.get('beast') else 0)+B.head_shift(p)
    base = shift(np.array(v0)); out = np.array(v1)+(base-np.array(v0)); N = np.tile((0,0,1.), (len(base),1)); z = np.zeros_like(base); h = B.BONES.index('head'); j = np.zeros((len(base),4), int); j[:,0] = h; w = np.zeros((len(base),4)); w[:,0] = 1
    for k, q in (('v', base), ('n', N), ('uv', np.tile((.985,.62), (len(base),1))), ('uv2', np.zeros((len(base),2))), ('j', j), ('w', w)): face[k] = np.concatenate([face[k], q])
    face['f'] = np.concatenate([face['f'], np.array(f)]); hinge = B.hinge_of(p); an = np.radians(9); t = base-hinge; m2 = base.copy(); m2[:,1] = hinge[1]+t[:,1]*np.cos(an)-t[:,2]*np.sin(an); m2[:,2] = hinge[2]+t[:,2]*np.cos(an)+t[:,1]*np.sin(an)
    for k, (dv, dn) in list(face['keys'].items()): face['keys'][k] = (np.concatenate([dv, m2-base if k == 'jaw' else z]), np.concatenate([dn, z]))
    b = len(face['v'])-len(base); face['keys']['tongue'] = (np.concatenate([np.zeros((b,3)), out-base]), np.zeros((len(face['v']),3)))

def shade(meshes, rays=18, reach=.16):
    """Corner darkness, stored in vertex alpha: under hoods, inside sleeves, behind collars."""
    V, F, o = [], [], 0
    for m in meshes:
        if m['name'].startswith('hair'): continue
        V.append(m['v']); F.append(m['f']+o); o += len(m['v'])
    tree = BVHTree.FromPolygons(np.concatenate(V).tolist(), np.concatenate(F).tolist()); g = np.random.default_rng(1); d = g.normal(size=(rays,3)); d /= np.linalg.norm(d, axis=1, keepdims=True)
    for m in meshes:
        c = m.get('c', np.ones((len(m['v']),4))); a = np.empty(len(m['v']))
        for i, (p, n) in enumerate(zip(m['v'], m['n'])):
            q = np.where((d@n)[:,None] < 0, -d, d); s = Vector(p+n*.0025); hit = 0.
            for r in q:
                h = tree.ray_cast(s, Vector(r), reach)[3]
                if h is not None: hit += 1-(h/reach)*.6
            a[i] = 1-hit/rays
        c[:,3] = np.clip(a*1.12, 0, 1); m['c'] = c

def make(name, f):
    import time; t0 = time.time(); T = lambda k: print('P   %s %.1fs' % (k, time.time()-t0))
    p = dict(f['shape']); v = B.shape(p); part = f.get('cut')
    if 'stretch' in f:                                  # stand it back on the ground and carry the eyes along with the head
        h0 = B.joints(v)[B.JOINTS.index('head')]; v = B.stretch(v, f['stretch']); v[:,2] -= v[:,2].min()-B.CANON[:,2].min(); p['off'] = B.joints(v)[B.JOINTS.index('head')]-h0; f = {**f, 'shape': p}
    n = B.normals(v); J = B.joints(v); e = B.eye_of(p); bones = [(b, -1 if B.PARENT[B.JOINTS.index(b)] < 0 else B.BONES.index(B.JOINTS[B.PARENT[B.JOINTS.index(b)]]), J[B.JOINTS.index(b)]) for b in B.BONES]
    h = B.BONES.index('head'); bones += [('eye.l', h, np.array(e)), ('eye.r', h, np.array((-e[0], e[1], e[2])))]
    tip = {b: J[B.JOINTS.index(b)] for b in B.JOINTS if '_tip' in b}; bones += [(k, B.BONES.index(k.split('_')[0]+'3'+k[-2:]), t) for k, t in tip.items()]
    names = [b[0] for b in bones]
    clothes, cover = outfits.dress(name, f, v)
    if part: cover = cover | ~beasts.cut_mask(part)
    T('clothes')
    # Faces the head moves carry the expressions; the rest of the visible body is a second, plainer mesh.
    seen = [i for i, q in enumerate(B.FACES) if not (cover[q].any() if part else cover[q].all()) and not B.SOCKET[i]]; high = {i for i in seen if B.HEAD[B.FACES[i]].max() > .02}
    if f.get('hooves'): toes = B.W[:, [B.BONES.index('toe.l'), B.BONES.index('toe.r')]].sum(1); seen = [i for i in seen if toes[B.FACES[i]].min() < .5]
    if part == 'lower':
        m = flesh('skin', v, n, seen); m.pop('at'); meshes = [m, *clothes, beasts.gore(v, part)]; shade(meshes); return save(name, meshes, bones)
    A = flesh('face', v, n, sorted(high), B.expressions(v, p)); teeth(p, A, f.get('teeth')); tongue(p, A, f['tongue']) if f.get('tongue') else None; meshes = [A]
    R = flesh('skin', v, n, [i for i in seen if i not in high]); meshes += [R] if R else []
    meshes.append(eyes(p, names, f.get('eye', .01195))); meshes += clothes
    if part: meshes.append(beasts.gore(v, part))
    if f.get('hooves'): meshes.append(beasts.hooves(v))
    meshes += hair.grow(name, f, v, n)
    T('hair'); [m.pop('at', None) for m in meshes]; shade(meshes); T('shade'); save(name, meshes, bones)

def save(name, meshes, bones):
    glb.write(os.path.join(OUT, name+'.glb'), meshes, bones)
    print('P', name, {m['name']: len(m['v']) for m in meshes}, 'tris', sum(len(m['f']) for m in meshes), '%.2f MB' % (os.path.getsize(os.path.join(OUT, name+'.glb'))/1e6))

def loose_arm(name, f):
    """One bare arm cut at the shoulder, for hands that belong to nobody."""
    p = f['shape']; v = B.shape(p); v = B.stretch(v, f['stretch']) if 'stretch' in f else v; n = B.normals(v); J = B.joints(v); root = J[B.JOINTS.index('upper.l')]
    names = [b for b in B.BONES if b.endswith('.l') and b.split('.')[0].rstrip('123') in ('upper','fore','hand','thumb','index','middle','ring','pinky')]; tips = [j for j in B.JOINTS if j.endswith('_tip.l')]
    par = lambda j: B.JOINTS[B.PARENT[B.JOINTS.index(j)]]; bones = []
    for j in names+tips: bones.append((j, -1 if j == 'upper.l' else [b[0] for b in bones].index(par(j)), J[B.JOINTS.index(j)]-root))
    cols = [B.BONES.index(b) for b in names]; inside = B.W[:, cols].sum(1); pick = [i for i, q in enumerate(B.FACES) if inside[q].min() > .5]
    m = flesh('skin', v-root, n, pick); idx = m.pop('at'); w = B.W[idx][:, cols]; m['j'], m['w'] = four(w); shade([m]); glb.write(os.path.join(OUT, name+'.glb'), [m], bones); print('P', name, len(m['v']))

if __name__ == '__main__':
    who = sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
    for w in who or FIGURES:
        only = FIGURES[w].get('only')
        if only == 'wing': m, b = beasts.wing(); save(w, [m], b)
        else: (loose_arm if only == 'arm' else make)(w, FIGURES[w])
