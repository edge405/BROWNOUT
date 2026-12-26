"""Finds the joints of the base body, binds it once and stores the result for every figure.

    blender -b --factory-startup --python art/blender/rig.py

Each joint is remembered as a ring of nearby vertices, so it follows the body into any shape."""
import bpy, heapq, os
import numpy as np
from mathutils import Vector
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
BASE = os.path.join(ROOT, 'build', 'human', 'base.npz')
for o in list(bpy.data.objects): bpy.data.objects.remove(o)
d = dict(np.load(BASE)); V = d['male']; L, S, C = d['loops'], d['starts'], d['counts']
faces = [L[s:s+c].tolist() for s, c in zip(S, C)]
near = [set() for _ in V]
for f in faces:
    for i in range(len(f)): near[f[i]].add(f[i-1]); near[f[i-1]].add(f[i])

def walk(start, allow, limit=9.):
    D = np.full(len(V), 9.); h = [(0., i) for i in start]; D[start] = 0
    while h:
        x, i = heapq.heappop(h)
        if x > D[i] or x > limit: continue
        for j in near[i]:
            w = x+np.linalg.norm(V[i]-V[j])
            if allow[j] and w < D[j]: D[j] = w; heapq.heappush(h, (w, j))
    return D

mid = lambda q: (q.min(0)+q.max(0))/2
def section(a, b, t, r=.10):
    """Centre of the limb between a and b, at fraction t."""
    a, b = np.array(a), np.array(b); ax = (b-a)/np.linalg.norm(b-a); c = a+(b-a)*t
    k = (np.abs((V-c)@ax) < .014) & (np.linalg.norm(V-c, axis=1) < r) & (V[:,0] > .02)
    return mid(V[k])

J = {}  # name: (parent, head)
J['hips'] = (None, (0,.0,.94)); J['spine'] = ('hips', (0,.012,1.06)); J['chest'] = ('spine', (0,.02,1.19))
J['neck'] = ('chest', (0,.022,1.405)); J['head'] = ('neck', (0,-.012,1.495))
sh, wr = np.array((.172,.0,1.352)), section((.172,0,1.352), (.364,-.045,.916), 1., .05)
el = section(sh, wr, .515, .07)
J['clav'] = ('chest', (.025,-.02,1.375)); J['upper'] = ('clav', sh); J['fore'] = ('upper', el); J['hand'] = ('fore', wr)
hip = np.array((.092,.0,.885)); an = section((.13,.03,.3), (.17,.045,.085), 1., .07); kn = section(hip, an, .485, .09)
J['thigh'] = ('hips', hip); J['shin'] = ('thigh', kn); J['foot'] = ('shin', an); J['toe'] = ('foot', (an[0]+.02, -.075, .022))

handy = (V[:,0] > .28) & (V[:,2] < .97) & (V[:,2] > .5)
D = walk(np.where(handy & (np.linalg.norm(V-wr, axis=1) < .035))[0], handy)
tips = []
for i in np.argsort(-np.where(D < 9, D, 0)):
    if D[i] < .08: break
    if all(D[i] >= D[j] for j in near[i]) and all(np.linalg.norm(V[i]-V[t]) > .017 for t in tips): tips.append(i)
tips = tips[:5]; print('P tips', [(V[t].round(3).tolist(), round(D[t],3)) for t in tips])
thumb = min(tips, key=lambda t: D[t]); rest = [t for t in tips if t != thumb]
rest.sort(key=lambda t: np.linalg.norm(V[t]-V[thumb]))
for name, t in zip(('thumb','index','middle','ring','pinky'), [thumb]+rest):
    G = walk([t], handy, .13); long = dict(thumb=.95, index=1., middle=1.08, ring=1., pinky=.80)[name]
    at = lambda s: mid(V[(np.abs(G-s*long) < .005)])
    dip, pip, web = at(.026), at(.048), at(.066)
    mcp = pip+(web-pip)/np.linalg.norm(web-pip)*(.046 if name != 'thumb' else .042)*long
    tip = V[t]+(dip-V[t])*.15
    if name == 'thumb': dip, pip, mcp = at(.030), at(.058), at(.058)+(wr-at(.058))*.55
    J[name+'1'] = ('hand', mcp); J[name+'2'] = (name+'1', pip); J[name+'3'] = (name+'2', dip); J[name+'_tip'] = (name+'3', tip)
    print('P', name, mcp.round(3), pip.round(3), dip.round(3), tip.round(3))
for k in ('upper','fore','hand','thigh','shin','foot','toe'): print('P', k, np.round(J[k][1],3))

MIDDLE = ('hips','spine','chest','neck','head')
names, parent, head = [], [], []
for side in ('', '.l', '.r'):
    for k, (p, h) in J.items():
        if (k in MIDDLE) != (side == ''): continue
        names.append(k+side); h = np.array(h, float); head.append(h*(-1 if side == '.r' else 1, 1, 1))
        parent.append(-1 if p is None else names.index(p if p in MIDDLE else p+side))
head = np.array(head)

arm = bpy.data.armatures.new('rig'); ao = bpy.data.objects.new('rig', arm); bpy.context.scene.collection.objects.link(ao)
me = bpy.data.meshes.new('body'); me.from_pydata(V.tolist(), [], faces); bo = bpy.data.objects.new('body', me); bpy.context.scene.collection.objects.link(bo)
bpy.context.view_layer.objects.active = ao; bpy.ops.object.mode_set(mode='EDIT'); eb = []
kids = {i: [j for j, p in enumerate(parent) if p == i] for i in range(len(names))}
for i, n in enumerate(names):
    if '_tip' in n: eb.append(None); continue
    b = arm.edit_bones.new(n); b.head = Vector(head[i]); eb.append(b)
    if n == 'head': t = head[i]+(0,-.02,.19)
    elif n.startswith('toe'): t = head[i]+(0,-.05,-.005)
    elif n.startswith('hand'): t = head[[j for j in kids[i] if names[j].startswith('middle')][0]]
    elif n == 'hips': t = head[names.index('spine')]
    elif n == 'chest': t = head[names.index('neck')]
    else: t = head[kids[i][0]]
    b.tail = Vector(t)
    if parent[i] >= 0: b.parent = eb[parent[i]]
bpy.ops.object.mode_set(mode='OBJECT')
bo.select_set(True); ao.select_set(True); print('P bind', bpy.ops.object.parent_set(type='ARMATURE_AUTO'))
bones = [n for n in names if '_tip' not in n]
W = np.zeros((len(V), len(bones))); gi = {g.index: bones.index(g.name) for g in bo.vertex_groups if g.name in bones}
for v in me.vertices:
    for g in v.groups:
        if g.group in gi: W[v.index, gi[g.group]] = g.weight
print('P unweighted', int((W.sum(1) < .01).sum()))
W /= W.sum(1, keepdims=True)+1e-9
# The face belongs to the head alone; blend into the neck below the jaw and behind the ears.
hi, ni = bones.index('head'), bones.index('neck'); y, z = V[:,1], V[:,2]
face = np.clip((z-(1.445+np.clip(y+.10,0,.14)*.45))/.03, 0, 1); k = (z > 1.39) & (np.abs(V[:,0]) < .12)
W[k] *= (1-face[k])[:,None]; W[k, hi] += face[k]
W /= W.sum(1, keepdims=True)+1e-9

ring = {}
idx, off = [], []
for h in head:
    q = np.argsort(np.linalg.norm(V-h, axis=1))[:24]; idx.append(q); off.append(h-V[q].mean(0))
d.update(W=W.astype('float32'), bones=np.array(bones), joints=np.array(names), parent=np.array(parent), ring=np.array(idx), off=np.array(off), head=head)
np.savez(BASE, **d)

# Evidence: joints over the body, and a posed copy.
sc = bpy.context.scene; sc.render.engine = 'BLENDER_WORKBENCH'; sc.render.resolution_x = 700; sc.render.resolution_y = 900
sc.display.shading.show_xray = False; sc.display.shading.show_cavity = True; bo.show_wire = False
for h in head:
    bpy.ops.mesh.primitive_uv_sphere_add(radius=.0045, location=h); bpy.context.object.name = 'dot'
dots = [o for o in sc.objects if o.name.startswith('dot')]
cam = bpy.data.objects.new('c', bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera = cam; cam.data.type = 'ORTHO'
def shot(name, at, size, ry=0):
    from math import sin, cos, pi, radians
    r = radians(ry); cam.location = Vector(at)+Vector((sin(r)*3, -cos(r)*3, 0)); cam.rotation_euler = (pi/2, 0, r); cam.data.ortho_scale = size
    sc.render.filepath = os.path.join(ROOT, 'build', 'v3', name); bpy.ops.render.render(write_still=True)
sc.display.shading.show_xray = True; sc.display.shading.xray_alpha = .45
shot('rig_all.png', (0,0,.85), 1.8); shot('rig_hand.png', (.40,-.1,.82), .30, 60); shot('rig_side.png', (0,0,.85), 1.8, 90)
sc.display.shading.show_xray = False
for o in dots: o.hide_render = True
def turn(n, x=0, y=0, z=0):
    b = ao.pose.bones[n]; b.rotation_mode = 'XYZ'; b.rotation_euler = (x, y, z)
for s in ('.l', '.r'):
    turn('fore'+s, 1.2)
    for f in ('index','middle','ring','pinky'):
        for i in '123': turn(f+i+s, 0.7)
turn('head', .3, .5); turn('thigh.l', -.8); turn('shin.l', 1.2)
shot('rig_pose.png', (0,0,.85), 1.8, 30)
