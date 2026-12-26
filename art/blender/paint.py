"""Paints skin in 3D: every texel knows where it sits on the body, so marks cross UV seams.
    python art/blender/paint.py [name ...]     writes assets/textures/skin/<name>.png and skin_lines.png"""
import os, sys
import numpy as np
from PIL import Image
from scipy.ndimage import distance_transform_edt, gaussian_filter
import body as B
from people import FIGURES
OUT = os.path.join(B.ROOT, 'assets', 'textures', 'skin'); os.makedirs(OUT, exist_ok=True)
step = B.step

def raster(size, values):
    """Interpolates per-vertex values over the atlas, then grows the edges outwards."""
    cache = np.full((size, size, values.shape[1]), np.nan, 'float32')
    for f, s in zip(B.FACES, B.S):
        for k in range(1, len(f)-1):
            ids = [f[0], f[k], f[k+1]]; p = B.UV[[s, s+k, s+k+1]]*size-.5; lo = np.maximum(np.floor(p.min(0)).astype(int), 0); hi = np.minimum(np.ceil(p.max(0)).astype(int)+1, size)
            if (hi <= lo).any(): continue
            gx, gy = np.meshgrid(np.arange(lo[0], hi[0]), np.arange(lo[1], hi[1])); e1, e2 = p[1]-p[0], p[2]-p[0]; det = e1[0]*e2[1]-e1[1]*e2[0]
            if abs(det) < 1e-9: continue
            q = np.stack([gx-p[0,0], gy-p[0,1]], -1); b = (q[...,0]*e2[1]-q[...,1]*e2[0])/det; c = (e1[0]*q[...,1]-e1[1]*q[...,0])/det; a = 1-b-c
            k_ = (a > -.02) & (b > -.02) & (c > -.02); cache[gy[k_], gx[k_]] = a[k_][:,None]*values[ids[0]]+b[k_][:,None]*values[ids[1]]+c[k_][:,None]*values[ids[2]]
    hole = np.isnan(cache[...,0]); i = distance_transform_edt(hole, return_distances=False, return_indices=True)
    return cache[tuple(i)], hole

def noise(p, f, seed=0, oct=3):
    """Cheap value noise at 3D points."""
    out = 0; amp = 1; tot = 0
    for o in range(oct):
        q = p*f*(2**o)+seed*17.3+o*5.1; i = np.floor(q).astype(np.int64); t = q-i; t = t*t*(3-2*t); acc = 0
        for dx in (0,1):
            for dy in (0,1):
                for dz in (0,1):
                    h = (i[...,0]+dx)*374761393+(i[...,1]+dy)*668265263+(i[...,2]+dz)*2147483647; h = (h ^ (h >> 13))*1274126177; h = ((h ^ (h >> 16)) & 0xffff)/65535.
                    acc = acc+h*np.where(dx, t[...,0], 1-t[...,0])*np.where(dy, t[...,1], 1-t[...,1])*np.where(dz, t[...,2], 1-t[...,2])
        out = out+acc*amp; tot += amp; amp *= .5
    return out/tot

SIZE = 1024
def field(size):
    f = os.path.join(B.ROOT, 'build', 'human', f'pos{size}.npy')
    if not os.path.exists(f): p, h = raster(size, np.concatenate([B.CANON, B.normals(B.CANON)], 1)); np.save(f, np.concatenate([p, h[...,None]], 2).astype('float32'))
    return np.load(f)

def blob(p, c, r):
    r = np.broadcast_to(np.array(r, float), 3); x = np.abs(p[...,0]); return np.exp(-(((x-c[0])/r[0])**2+((p[...,1]-c[1])/r[1])**2+((p[...,2]-c[2])/r[2])**2))

def brow(p, thick, arch, seed, bald=0.):
    x = np.abs(p[...,0]); t = (x-.0115)/.043; zc = 1.5905+.0045*np.sin(np.clip(t,0,1)*np.pi*.75)*(1+arch)-.0035*t*t+.0018*arch
    half = (.0046-.0030*np.clip(t,0,1))*thick; u = (p[...,2]-zc)/half
    lean = p[...,0]*np.sign(p[...,0])*620+p[...,2]*np.where(t < .3, 260, 700); hairs = step(.30, .62, noise(np.stack([lean/9, p[...,2]*60+x*40, 0*x], -1), 11, seed, 2))
    k = np.exp(-(u*u)*1.1)*step(-.06, .10, t)*step(1.06, .82, t)*(p[...,1] < -.09)
    return np.clip(k*(.45+.75*hairs)*(1-bald*.6*noise(p, 500, seed+3, 1)), 0, 1)

def skin(name, f):
    P = field(SIZE); p = P[...,:3].astype('float64'); n = P[...,3:6]; a = f.get('skin', {}); seed = sum(map(ord, name)); z0 = 1.5737
    age, fem = a.get('age', 0.), f['shape'].get('fem', 0.); head = (p[...,2] > 1.37) & (np.abs(p[...,0]) < .1); x = np.abs(p[...,0])
    col = np.ones(p.shape); mul = lambda w, c: col.__imul__(1+(np.array(c)-1)*w[...,None])
    big, mid, fine = noise(p, 22, seed), noise(p, 70, seed+1), noise(p, 420, seed+2, 2)
    col *= (.90+.20*big)[...,None]; mul(step(.45, .75, mid), (1.04,.93,.90)); col *= (.95+.10*fine)[...,None]
    if True:  # blood under the skin, shade in the sockets, sun on the top planes
        mul(blob(p, (.045,-.115,z0-.034), (.022,.04,.018))*head, (1.05,.95,.93)); mul(blob(p, (0,-.165,z0-.040), (.016,.02,.014))*head, (1.05,.94,.92))
        mul(blob(p, (.033,-.13,z0-.002), (.021,.03,.013))*head, (.80,.73,.72)); mul(blob(p, (.031,-.13,z0-.016), (.014,.02,.005))*head*(.4+.6*age+a.get('tired',0)), (.82,.74,.76))
        mul(step(1.44, 1.41, p[...,2])*head*.5, (.93,.90,.88)); mul(blob(p, (.082,-.0,z0-.02), (.02,.05,.04))*head, (1.07,.90,.86))
    lipz = np.where(p[...,2] > 1.4968, (p[...,2]-1.4968)/.0068, (1.4968-p[...,2])/.0088); cup = 1-.18*np.exp(-(x/.004)**2)*(p[...,2] > 1.4968)
    w = np.clip(1-(x/.0275)**2, 0, 1)**.5; lips = step(1.12, .86, lipz/np.maximum(w*cup, .02))*(p[...,1] < -.105)*(x < .0285)*head
    lipc = a.get('lips', (.86,.66,.64) if not a.get('lipstick') else (.95,.30,.32)); mul(lips*(.75+.25*noise(p*np.array((3.,1,.6)), 300, seed)), lipc); mul(np.exp(-((p[...,2]-1.4968)/.0011)**2)*(x < .027)*(p[...,1] < -.10)*head, (.55,.42,.42))
    # The lid margins are wet and dark.
    r = np.sqrt((x-.0329)**2+(p[...,1]+.1222)**2+(p[...,2]-z0)**2); mul(step(.0146, .0126, r)*head, (.42,.30,.30))
    if a.get('stubble'):
        zone = np.clip(blob(p, (.0,-.13,1.458), (.05,.07,.028))+blob(p, (.05,-.08,1.475), (.022,.05,.03))+1.1*blob(p, (0,-.15,1.512), (.026,.03,.007)), 0, 1)*(1-lips)*head
        mul(zone*a['stubble']*(.35+.85*step(.45, .75, noise(p, 1500, seed, 1))), (.52,.52,.56))
    if a.get('moustache'): mul(np.clip(blob(p, (.012,-.15,1.5115), (.015,.03,.0048))*1.5, 0, 1)*(1-lips)*head*a['moustache']*(.5+.6*noise(p*np.array((1.,1,.25)), 1200, seed, 1)), a.get('beard', (.16,.14,.14)))
    tone = np.array(a.get('browc', (.13,.11,.10))); mul(brow(p, a.get('brow', 1.), a.get('arch', 0.), seed, age)*head, tone)
    if age: mul(step(.70, .84, noise(p, 85, seed+7, 2))*step(.45,.62,noise(p, 16, seed+8))*age*.8, (.80,.68,.62))
    for mx, mz, mr in a.get('moles', ()): mul(np.exp(-(((p[...,0]-mx)/mr)**2+((p[...,2]-mz)/mr)**2))*(p[...,1] < -.06)*head, (.32,.22,.20))
    # Where hair grows, the scalp is dark.
    line = a.get('hairline', 1.632); scalp = step(line-.010, line+.008, p[...,2]+np.clip(p[...,1]+.10, 0, .10)*np.where(p[...,1] < -.02, .55, .55)*1.0+.004*noise(p, 160, seed))
    side = step(-.055, -.040, p[...,1]+.25*np.clip(z0-p[...,2], 0, .1))*step(1.50, 1.515, p[...,2]+.25*np.clip(p[...,1],0,.1)); uy, ux = np.mgrid[0:SIZE, 0:SIZE]/SIZE; ears = 1-((uy > .865) & (np.abs(ux % .5-.425) < .062)).astype(float)
    mul(np.clip(scalp+side, 0, 1)*ears*head*a.get('scalp', .86), a.get('hairc', (.16,.14,.13)))
    hand = (x > .28) & (p[...,2] < 1.0); palm = hand & (n[...,0]*-1 > .25); mul(palm*.8, (1.18,1.08,1.05)); mul(step(.5,.8,noise(p, 120, seed+4))*hand, (.90,.80,.78))
    feet = p[...,2] < .10; mul((feet*step(.02,.0,p[...,2]))*.6, (.72,.66,.60))
    if a.get('dirt'): mul(np.clip(noise(p, 14, seed+9)*1.6-.55, 0, 1)*a['dirt'], (.42,.34,.27))
    if a.get('veins'):
        v = np.abs(noise(p, 34, seed+11, 2)-.5); mul(step(.022, .004, v)*a['veins'], (.62,.66,.78))
    for fn in f.get('marks', ()): fn(p, n, mul, noise)
    if a.get('blood'):                                  # fed recently
        run = noise(p*np.array((1.,1.,.12)), 260, seed+13, 2); zone = blob(p, (.0,-.13,1.480), (.034,.06,.022))+.8*blob(p, (.0,-.10,1.43), (.030,.08,.05))+.5*blob(p, (0,-.10,1.33), (.05,.06,.07)); mul(np.clip(zone*1.6*(.25+1.2*step(.42,.62,run)), 0, 1)*a['blood'], (.40,.055,.045)); mul(step(.45,.7,noise(p, 40, seed+14))*hand*a['blood'], (.42,.08,.06))
    if a.get('sores'): mul(step(.66, .74, noise(p, 38, seed+15, 2))*a['sores'], (.62,.26,.22))
    if a.get('grime'): mul(step(1.0, .2, p[...,2])*a['grime']*(.5+.5*noise(p, 30, seed+16)), (.35,.28,.22)); mul(step(1.05,1.75,np.where(x > .2, 2.7-p[...,2]*1.2, 0))*a['grime'], (.40,.32,.28))
    mouth = np.zeros((SIZE, SIZE), bool); mouth[int(.25*SIZE):int(.5*SIZE), int(.964*SIZE):] = True          # the bag inside the lips
    col[mouth] = np.array((.34,.10,.09))*(.6+.6*noise(p, 200, seed)[mouth])[:,None]
    im = np.clip(col*.5, 0, 1); im[int(.975*SIZE):, :int(.035*SIZE)] = np.array((.62,.55,.42))*(1+.0)                          # teeth sit in the empty corner of the atlas
    Image.fromarray((im[::-1]*255).round().astype('uint8')).save(os.path.join(OUT, name+'.png'), optimize=True)

def lines():
    """Creases, shared by every face and faded in by age. Height: .5 is flat."""
    s = 1024; P = field(s); p = P[...,:3].astype('float64'); x, z = np.abs(p[...,0]), p[...,2]; head = (z > 1.37) & (x < .1); h = np.zeros((s, s)); front = p[...,1] < -.07
    def crease(pts, width, deep, fade=1.):
        nonlocal h
        pts = np.array(pts); best = np.full((s, s), 9.); at = np.zeros((s, s))
        for i in range(len(pts)-1):
            a, b = pts[i], pts[i+1]; d = b-a; t = np.clip(((x-a[0])*d[0]+(z-a[1])*d[1])/(d@d), 0, 1); q = np.hypot(x-a[0]-t*d[0], z-a[1]-t*d[1]); k = q < best; best[k] = q[k]; at[k] = (i+t[k])/(len(pts)-1)
        env = np.sin(np.clip(at*.94+.03, 0, 1)*np.pi)**.6; h -= deep*np.exp(-(best/width)**2)*env*front*head; h += .35*deep*np.exp(-((best-width*2)/width)**2)*env*front*head
    for i in range(5): crease([(0,1.604+i*.0085), (.02,1.607+i*.0085+.002*(i%2)), (.045,1.604+i*.009)], .0011, .5-.05*i)
    crease([(.019,1.540), (.0285,1.522), (.034,1.505), (.036,1.490)], .0016, 1.0); crease([(.031,1.492), (.034,1.478), (.034,1.464)], .0014, .6)
    for i in range(4): crease([(.051+.002*i,1.5745-.002*i+.0035*(i-1.5)), (.060,1.576+.0045*(i-1.5)), (.068,1.577+.0075*(i-1.5))], .0008, .55)
    crease([(.019,1.560), (.028,1.5535), (.040,1.554), (.049,1.561)], .0012, .7); crease([(.021,1.555), (.030,1.547), (.043,1.5475)], .0011, .45)
    crease([(.0045,1.586), (.0050,1.598), (.0042,1.606)], .0010, .7)
    for i in range(7): crease([(.004+.0042*i,1.5055), (.0043+.0044*i,1.514)], .0006, .30)
    for i in range(3): crease([(0,1.436-.014*i), (.03,1.440-.014*i), (.05,1.447-.014*i)], .0014, .5)
    hand = (x > .27) & (z < 1.0); q = noise(p*np.array((1.,1.,.35)), 420, 5, 2); h += hand*(-.5*step(.60,.75,q)); fine = noise(p, 900, 3, 2)-.5; h += .18*fine
    Image.fromarray((np.clip(.6+.4*h, 0, 1)[::-1]*255).round().astype('uint8')).save(os.path.join(B.ROOT, 'assets', 'textures', 'skin_lines.png'), optimize=True)

if __name__ == '__main__':
    who = sys.argv[1:] or list(FIGURES)
    if not sys.argv[1:] or 'lines' in who: lines()
    for w in who:
        if w != 'lines' and 'shape' in FIGURES[w]: skin(w, FIGURES[w])
