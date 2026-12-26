"""Turns the CC0 Human Base Meshes into one base for every figure.

    blender -b --factory-startup human_base_meshes_bundle.blend --python art/blender/prep.py

Writes build/human/base.npz and assets/textures/skin_{m,f}_n.png. The male and female bodies share a UV layout, so
the female body is re-indexed onto the male topology. Everything after this step works on that single topology."""
import bpy, os
import numpy as np
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, 'build', 'human'); os.makedirs(OUT, exist_ok=True)

# UDIM tile -> (left, bottom, scale) in the atlas, and the tile corner that lands there. The halves of the head are
# separate so faces can be asymmetric. Limbs and torso share one side, mirrored.
CELLS = {(0,0):(0,.5,.5,0,0), (0,2):(.5,.5,.5,0,0), (2,0):(0,.25,.25,0,0), (4,0):(.245,.25,.25,.13,0), (3,0):(.415,.25,.25,.19,0),
         (0,1):(.585,.25,.25,0,0), (1,1):(.81,.25,.25,.09,0), (1,0):(.965,.25,.25,.09,0), (2,1):(0,0,.25,.12,0),
         (5,0):(.145,0,.25,.13,0), (6,0):(.31,0,.25,.10,0), (7,0):(.475,0,.25,.07,0), (8,0):(.68,0,.25,.07,0)}

def atlas(uv):
    t = np.floor(uv).astype(int); out = np.empty_like(uv)
    for i in range(len(uv)):
        k = tuple(t[i])
        if k not in CELLS: k = (k[0], k[1]-2)
        x, y, s, ox, oy = CELLS[k]
        out[i] = (x+(uv[i,0]-t[i,0]-ox)*s, y+(uv[i,1]-t[i,1]-oy)*s)
    return out

def grab(sex):
    o = bpy.data.objects[f'GEO-body_{sex}_realistic']; m = o.data
    v = np.empty(len(m.vertices)*3); m.vertices.foreach_get('co', v)
    uv = np.empty(len(m.loops)*2); m.uv_layers[0].data.foreach_get('uv', uv)
    lv = np.empty(len(m.loops), int); m.loops.foreach_get('vertex_index', lv)
    return o, v.reshape(-1,3), uv.reshape(-1,2), lv

mo, mv, muv, ml = grab('male'); fo, fv, fuv, fl = grab('female')
key = lambda uv: [tuple(k) for k in np.round(uv*2000).astype(int)]
at = {}
for k, i in zip(key(fuv), fl): at[k] = i
match = np.full(len(mv), -1); far = []
for k, i in zip(key(muv), ml):
    if match[i] >= 0: continue
    for dx in (0,1,-1):
        for dy in (0,1,-1):
            j = at.get((k[0]+dx, k[1]+dy))
            if j is not None and match[i] < 0: match[i] = j
# A few coordinates differ between the two. Walk outwards from the matches: two corners of a face fix the rest of it.
def faces(o): return [list(p.vertices) for p in o.data.polygons]
mf, ff = faces(mo), faces(fo)
edge = {}
for f in ff:
    for i in range(len(f)): edge.setdefault((f[i], f[(i+1) % len(f)]), f)
used = np.bincount(match[match >= 0], minlength=len(fv)); match[(match >= 0) & (used[match] > 1)] = -1
print('P matched by position', int((match >= 0).sum()), 'of', len(mv))
more = True
while more:
    more = False
    for f in mf:
        n = len(f); got = [match[i] >= 0 for i in f]
        if all(got): continue
        for i in range(n):
            if got[i] and got[(i+1) % n]:
                g = edge.get((match[f[i]], match[f[(i+1) % n]]))
                if g is None or len(g) != n: continue
                k = g.index(match[f[i]])
                for j in range(n):
                    if match[f[(i+j) % n]] < 0: match[f[(i+j) % n]] = g[(k+j) % n]; more = True
                break
wrong = sum(frozenset(match[f]) not in same for same in [set(map(frozenset, ff))] for f in mf)
print('P unmatched', int((match < 0).sum()), 'unique', len(set(match)), 'faces that differ', wrong)
assert (match >= 0).all() and len(set(match)) == len(mv) and wrong == 0
quads = np.array([list(p.vertices) for p in mo.data.polygons if len(p.vertices) == 4])
print('P quads', len(quads), 'of', len(mo.data.polygons))
au = atlas(muv)
np.savez(os.path.join(OUT, 'base.npz'), male=mv, female=fv[match], loops=ml, starts=np.array([p.loop_start for p in mo.data.polygons]),
         counts=np.array([p.loop_total for p in mo.data.polygons]), uv=au)

sc = bpy.context.scene; sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'
sc.render.use_bake_multires = True; sc.render.bake_type = 'NORMALS'; sc.render.bake_margin = 12
for tag, o, uv in (('m', mo, muv), ('f', fo, fuv)):
    c = o.copy(); c.data = o.data.copy(); sc.collection.objects.link(c); c.hide_viewport = c.hide_render = False
    c.data.uv_layers[0].data.foreach_set('uv', atlas(uv).ravel())
    for a in ('sharp_face', 'custom_normal', 'sharp_edge'):
        if a in c.data.attributes: c.data.attributes.remove(c.data.attributes[a])
    im = bpy.data.images.new('n'+tag, 2048, 2048, alpha=False); im.colorspace_settings.name = 'Non-Color'
    im.generated_color = (.5,.5,1,1)
    mat = bpy.data.materials.new('n'+tag); mat.use_nodes = True
    node = mat.node_tree.nodes.new('ShaderNodeTexImage'); node.image = im; mat.node_tree.nodes.active = node
    c.data.materials.clear(); c.data.materials.append(mat)
    c.modifiers[0].levels = 0; c.modifiers[0].render_levels = 3
    for x in bpy.context.selected_objects: x.select_set(False)
    c.select_set(True); bpy.context.view_layer.objects.active = c
    print('P bake', tag, bpy.ops.object.bake_image())
    # Areas that are always clothed stay flat.
    px = np.empty(2048*2048*4, 'float32'); im.pixels.foreach_get(px); px = px.reshape(2048,2048,4)
    for x, y, w, h in ((.585,.25,.415,.25), (0,0,.47,.25))[1 if tag == 'm' else 0:]: px[int(y*2048):int((y+h)*2048), int(x*2048):int((x+w)*2048)] = (.5,.5,1,1)
    if tag == 'f': px[:int(.25*2048), :int(.47*2048)] = (.5,.5,1,1)
    im.pixels.foreach_set(px.ravel())
    im.filepath_raw = os.path.join(ROOT, 'assets', 'textures', f'skin_{tag}_n.png'); im.file_format = 'PNG'; im.save()
