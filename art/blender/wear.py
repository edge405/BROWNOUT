"""Clothes. A garment starts as part of the body's own surface, pushed out and smoothed, then falls as cloth.
It keeps the vertex order of the body, so it inherits the weights."""
import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
import body as B
step = B.step; bi = B.BONES.index
J0 = dict(zip(B.JOINTS, B.D['head']))

def along(a, b):
    a, b = np.array(J0[a]), np.array(J0[b]); d = b-a; q = B.CANON*np.array((1,1,1)); q = np.stack([B.AX, B.Y, B.Z], 1); return (q-a)@d/(d@d)
ARM = np.where(B.W[:, [bi('fore.l'), bi('fore.r')]].sum(1) > .5, 1+along('fore.l', 'hand.l'), along('upper.l', 'fore.l'))
ISARM = B.W[:, [i for i, b in enumerate(B.BONES) if b.split('.')[0] in ('upper','fore','hand','thumb1','thumb2','thumb3','index1','index2','index3','middle1','middle2','middle3','ring1','ring2','ring3','pinky1','pinky2','pinky3')]].sum(1)
ISLEG = B.W[:, [i for i, b in enumerate(B.BONES) if b.split('.')[0] in ('thigh','shin','foot','toe')]].sum(1)
HANDY = (B.AX > .30) & (ARM > 1.95)

def mannequin(v, room=True):
    """The body as cloth feels it: no ears, and room for hair."""
    v = v.copy(); E = np.array(sorted({(min(f[i-1], f[i]), max(f[i-1], f[i])) for f in B.FACES for i in range(len(f))})); deg = np.bincount(E.ravel(), minlength=len(v))[:,None]
    k = np.clip(B.g((.088,-.005,1.555), (.024,.050,.055))*2.2, 0, 1)[:,None]*(B.AX > .064)[:,None]
    for _ in range(120):
        a = np.zeros_like(v); np.add.at(a, E[:,0], v[E[:,1]]); np.add.at(a, E[:,1], v[E[:,0]]); v += (a/deg-v)*.7*k
    if not room: return v
    c = np.array((0, v[B.Z > 1.6][:,1].mean(), v[B.Z > 1.6][:,2].mean()-.08)); top = step(1.44, 1.56, B.Z)[:,None]; v = v+(v-c)*top*.13; v[:,0] += np.sign(v[:,0])*B.g((.076,-.005,1.555), (.03,.055,.055))*.007; return v

class Garment:
    def __init__(s, v, keep):
        """v: shaped body. keep: which vertices the cloth covers."""
        s.body = mannequin(v) if keep[B.Z > 1.6].any() else v; faces = [f for f in B.FACES if keep[f].all()]; used = np.unique(np.concatenate(faces)); at = np.full(len(v), -1); at[used] = np.arange(len(used))
        s.ids = used; s.v = s.body[used].copy(); s.f = [at[f].tolist() for f in faces]; s.w = B.W[used].copy(); s.canon = B.CANON[used].copy(); s.tag = np.zeros(len(used)); s.pin = np.zeros(len(used))
        s.tree = BVHTree.FromPolygons(s.body.tolist(), B.FACES)
    def n(s):
        n = np.zeros_like(s.v)
        for f in s.f:
            q = s.v[f]; a = np.cross(q[2]-q[0], q[-1]-q[1]); n[f] += a
        return n/(np.linalg.norm(n, axis=1, keepdims=True)+1e-12)
    def links(s):
        E = set()
        for f in s.f:
            for i in range(len(f)): E.add((min(f[i-1], f[i]), max(f[i-1], f[i])))
        return np.array(sorted(E))
    def edge(s):
        """Open edges, as ordered loops."""
        c = {}
        for f in s.f:
            for i in range(len(f)): c[(f[i-1], f[i])] = 1
        nxt = {a: b for a, b in c if (b, a) not in c}; loops = []
        while nxt:
            a, b = nxt.popitem(); l = [a, b]
            while l[-1] in nxt: l.append(nxt.pop(l[-1]))
            loops.append(l[:-1] if l[0] == l[-1] else l)
        return sorted(loops, key=len, reverse=True)
    def push(s, d): s.v += s.n()*np.broadcast_to(np.asarray(d, float), (len(s.v),))[:,None]; return s
    def clear(s, gap):
        """Moves cloth out to at least `gap` above the skin."""
        gap = np.broadcast_to(np.asarray(gap, float), (len(s.v),))
        for i, p in enumerate(s.v):
            q, n, _, d = s.tree.find_nearest(Vector(p))
            h = (Vector(p)-q).dot(n)
            if h < gap[i]: s.v[i] = np.array(q+n*gap[i])
        return s
    def smooth(s, times, amount=.5, where=None, gap=None):
        E = s.links(); deg = np.bincount(E.ravel(), minlength=len(s.v))[:,None]; w = np.ones((len(s.v),1)) if where is None else where[:,None]; rim = np.zeros(len(s.v), bool)
        for l in s.edge(): rim[l] = True
        for t in range(times):
            a = np.zeros_like(s.v); np.add.at(a, E[:,0], s.v[E[:,1]]); np.add.at(a, E[:,1], s.v[E[:,0]]); s.v += (a/deg-s.v)*amount*w*np.where(rim, 0, 1)[:,None]
            if gap is not None and t % 6 == 5: s.clear(gap)
        for l in s.edge():
            for _ in range(times//3): s.v[l] += ((np.roll(s.v[l], 1, 0)+np.roll(s.v[l], -1, 0))/2-s.v[l])*.5*w[l]
        return s
    def rim(s, times):
        """Evens out the steps left where faces were cut away."""
        for l in s.edge():
            if len(l) > 6:
                for _ in range(times): s.v[l] += ((np.roll(s.v[l], 1, 0)+np.roll(s.v[l], -1, 0))/2-s.v[l])*.6
        return s
    def grow(s, loop, rings, weight=None):
        """Adds rows of cloth to an open edge. rings: functions of the row's points giving the next row."""
        cur = list(loop)
        for k, move in enumerate(rings):
            new = move(s.v[cur]); a = len(s.v); ids = list(range(a, a+len(cur))); s.v = np.concatenate([s.v, new]); w = s.w[cur]
            if weight: w = weight(new, w)
            s.w = np.concatenate([s.w, w]); s.canon = np.concatenate([s.canon, s.canon[cur]]); s.tag = np.concatenate([s.tag, np.full(len(cur), .5)]); s.pin = np.concatenate([s.pin, np.zeros(len(cur))])
            for i in range(len(cur)): j = (i+1) % len(cur); s.f.append([cur[j], cur[i], ids[i], ids[j]])
            cur = ids
        return cur
    def split(s):
        """Quarters every face, for finer folds."""
        mid = {}; v, w, c, t, h = [list(q) for q in (s.v, s.w, s.canon, s.tag, s.pin)]; out = []
        def m(ids):
            k = tuple(sorted(ids))
            if k not in mid: mid[k] = len(v); [q.append(np.mean([q[i] for i in ids], 0)) for q in (v, w, c, t, h)]
            return mid[k]
        for f in s.f:
            o = m(f); e = [m((f[i-1], f[i])) for i in range(len(f))]
            for i in range(len(f)): out.append([f[i], e[(i+1) % len(f)], o, e[i]])
        s.v, s.w, s.canon, s.tag, s.pin, s.f = np.array(v), np.array(w), np.array(c), np.array(t), np.array(h), out; return s
    def fall(s, frames=30, extra=.05, bend=.6, stiff=18, solid=None):
        """Lets it drop onto the body. extra: how much more cloth there is than body."""
        for o in list(bpy.data.objects): bpy.data.objects.remove(o, do_unlink=True)
        sc = bpy.context.scene; sc.frame_start = 1; sc.frame_end = frames
        bm = bpy.data.meshes.new('b'); bm.from_pydata((s.body if solid is None else solid).tolist(), [], [f for f in B.FACES if not HANDY[f].any()]); bo = bpy.data.objects.new('b', bm); sc.collection.objects.link(bo)
        c = bo.modifiers.new('c', 'COLLISION'); bo.collision.thickness_outer = .004; bo.collision.cloth_friction = 8
        me = bpy.data.meshes.new('g'); me.from_pydata(s.v.tolist(), [], s.f); o = bpy.data.objects.new('g', me); sc.collection.objects.link(o)
        m = o.modifiers.new('cloth', 'CLOTH'); q = m.settings; q.quality = 6; q.mass = .25; q.tension_stiffness = q.compression_stiffness = stiff; q.shear_stiffness = 6; q.bending_stiffness = bend; q.air_damping = 3; q.shrink_min = -extra
        m.collision_settings.distance_min = .005; m.collision_settings.collision_quality = 3; m.point_cache.frame_start = 1; m.point_cache.frame_end = frames
        if s.pin.any():
            g = o.vertex_groups.new(name='pin'); [g.add([i], float(x), 'REPLACE') for i, x in enumerate(s.pin) if x > .01]; q.vertex_group_mass = 'pin'; q.pin_stiffness = 1.
        for f in range(1, frames+1): sc.frame_set(f)
        e = o.evaluated_get(bpy.context.evaluated_depsgraph_get()); a = np.empty(len(s.v)*3); e.data.vertices.foreach_get('co', a); a = a.reshape(-1, 3)
        assert np.isfinite(a).all(); s.v = a; return s
    def hem(s, width=.010, only=None):
        """Folds each open edge inwards, so cloth has a thickness you can see."""
        n = s.n(); c = s.v
        for l in s.edge():
            if len(l) < 6 or (only and not only(s.v[l].mean(0))): continue
            q = s.v[l]; a = len(s.v); inn = q-n[l]*.0035; near = np.zeros_like(q); k = np.zeros(len(l))
            s.v = np.concatenate([s.v, inn]); s.w = np.concatenate([s.w, s.w[l]]); s.canon = np.concatenate([s.canon, s.canon[l]]); s.tag = np.concatenate([s.tag, s.tag[l]])
            for i in range(len(l)): j = (i+1) % len(l); s.f.append([l[j], l[i], a+i, a+j])
        return s
