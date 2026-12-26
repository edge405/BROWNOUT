"""The one body behind every figure: shape, expressions, joints and weights. Plain numpy.

Blender space: metres, Z up, facing -Y, the figure's left at +X. Masks are measured on the male base ("canon"), so a
mask made once fits every shape."""
import os
import numpy as np
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
D = dict(np.load(os.path.join(ROOT, 'build', 'human', 'base.npz')))
CANON, FEM = D['male'], D['female']
L, S, C = D['loops'], D['starts'], D['counts']
FACES = [L[s:s+c].tolist() for s, c in zip(S, C)]
UV = D['uv']
def _socket(s, c):
    u = UV[s:s+c].mean(0); return abs(u[1]-.595) < .052 and (abs(u[0]-.43) < .05 or abs(u[0]-.93) < .05)
SOCKET = np.array([_socket(s, c) for s, c in zip(S, C)])     # the lining behind the lids, which would hide the eyeball
W = D['W']; BONES = [str(b) for b in D['bones']]; JOINTS = [str(j) for j in D['joints']]; PARENT = D['parent']
X, Y, Z = CANON.T; AX = np.abs(X)
EYE = np.array((.0329, -.1222, 1.5737)); EYE_F = np.array((.0329, -.1220, 1.5344))

def step(a, b, x): t = np.clip((x-a)/(b-a), 0, 1); return t*t*(3-2*t)
def g(c, r):
    """Soft blob on both sides of the face."""
    c = np.array(c, float); r = np.broadcast_to(np.array(r, float), 3)
    return np.exp(-(((AX-c[0])/r[0])**2+((Y-c[1])/r[1])**2+((Z-c[2])/r[2])**2))
SIDE = np.sign(X)
HEAD = W[:, BONES.index('head')]

def normals(v):
    n = np.zeros_like(v)
    for k in (3, 4, 5, 6):
        f = np.array([q for q in FACES if len(q) == k])
        if not len(f): continue
        a = np.cross(v[f[:,2]]-v[f[:,0]], v[f[:,3 if k > 3 else 1]]-v[f[:,1]]) if k > 3 else np.cross(v[f[:,1]]-v[f[:,0]], v[f[:,2]]-v[f[:,0]])
        for i in range(k): np.add.at(n, f[:,i], a)
    return n/(np.linalg.norm(n, axis=1, keepdims=True)+1e-12)

def joints(v): return np.array([v[q].mean(0)+o for q, o in zip(D['ring'], D['off'])])

# --- shape -------------------------------------------------------------------------------------------------------
def shape(p):
    """p: numbers around 0 (or 1 for sizes). Every neighbour starts from a broad-cheeked, low-bridged, full-lipped face."""
    q = dict(fem=0., wide=.0, jaw=.0, chin=.0, chin_out=.0, cheek=.0, fat=.0, nose_w=.0, bridge=.0, nose_tip=.0, nose_len=.0, brow=.0,
             lip=.0, mouth_w=.0, hood=.0, bags=.0, hollow=.0, jowl=.0, temple=.0, ear=.0, neck=.0, belly=.0, girth=.0, slope=.0,
             stoop=.0, crook=.0, tilt=.0, sock=.0, beast=None, gaunt=0., off=None); q.update(p); P = type('P', (), q)
    v = CANON*(1-P.fem)+FEM*P.fem; d = np.zeros_like(v); z0 = EYE[2]
    def push(w, x=0, y=0, z=0): d[:,0] += SIDE*w*x; d[:,1] += w*y; d[:,2] += w*z
    # Shared Filipino features, then the person's own.
    push(g((0,-.150,z0-.012), (.012,.03,.018)), y=.0045+.006*P.bridge)                             # nose bridge
    push(g((.016,-.142,z0-.043), (.012,.02,.012)), x=.0032+.005*P.nose_w, y=.001)                  # wings of the nose
    push(g((0,-.165,z0-.040), (.013,.014,.012)), y=.002-.004*P.nose_tip, z=.001+.005*P.nose_tip)
    push(g((0,-.155,z0-.040), (.024,.03,.016)), z=-.006*P.nose_len)
    push(g((.056,-.105,z0-.030), (.022,.04,.020)), x=.003+.006*P.cheek, y=-.002-.004*P.cheek)     # cheekbones
    push(g((.045,-.100,z0-.065), (.026,.04,.026)), x=.010*P.fat-.007*P.hollow, y=-.008*P.fat+.007*P.hollow)
    push(g((.040,-.090,z0-.105), (.030,.05,.022)), x=.008*P.fat+.007*P.jowl, y=-.004*P.fat, z=-.007*P.jowl)
    push(g((0,-.110,z0-.130), (.035,.05,.020)), y=-.010*P.fat, z=-.010*P.fat-.004*P.jowl)          # under the chin
    push(g((.062,-.045,z0-.095), (.024,.05,.035)), x=.008*P.jaw)
    push(g((0,-.135,z0-.118), (.030,.04,.022)), z=-.010*P.chin, y=-.007*P.chin_out)
    push(g((.024,-.150,z0+.022), (.024,.03,.012)), y=.0015-.005*P.brow, z=-.0015*P.brow)            # brow ridge
    push(g((.070,-.080,z0+.040), (.020,.05,.030)), x=-.006*P.temple)
    lipw = g((0,-.150,1.504), (.020,.02,.0065)); lipl = g((0,-.148,1.489), (.018,.02,.0065))
    push(lipw, y=-.0012-.0045*P.lip, z=.0008+.0022*P.lip); push(lipl, y=-.0012-.0045*P.lip, z=-.0008-.0022*P.lip)
    push(g((.024,-.140,1.4965), (.012,.02,.010)), x=.005*P.mouth_w)
    push(g((.033,-.135,z0-.020), (.017,.02,.008)), y=-.0035*P.bags, z=-.002*P.bags)
    push(g((.033,-.135,z0+.014), (.018,.02,.006)), y=-.0015-.0025*P.hood, z=-.0012-.0035*P.hood)
    push(g((.050,-.118,z0), (.010,.03,.012)), z=.0008+.003*P.tilt)
    push(g((.033,-.120,z0), (.022,.03,.020)), y=.004*P.sock)
    k = HEAD*step(-.14, -.02, Y)*step(1.60, 1.54, Z)*step(.06, .08, AX); push(k, x=.004*P.ear)
    d[:,0] += X*HEAD*(.02+.06*P.wide)*step(1.64, 1.58, Z)
    nk = step(1.36, 1.41, Z)*step(1.52, 1.46, Z)*step(-.13, -.09, Y)*(AX < .11)
    d[:,0] += X*nk*.18*P.neck; d[:,1] += (Y-.0)*nk*.12*P.neck
    # Body: weight sits on the belly, waist and upper arms.
    tor = W[:, [BONES.index(b) for b in ('hips','spine','chest')]].sum(1)
    n = normals(v)
    d += n*(tor*g((.0,-.05,1.05), (.20,.16,.16)))[:,None]*.055*P.belly
    limb = 1-tor-W[:, [BONES.index(b) for b in ('head','neck')]].sum(1)-W[:, [i for i, b in enumerate(BONES) if any(b.startswith(f) for f in ('hand','thumb','index','middle','ring','pinky','foot','toe'))]].sum(1)
    d += n*((tor*.9+np.clip(limb,0,1)*.6)*.016*P.girth)[:,None]
    v = v+d
    if P.slope: v[:,2] -= .03*P.slope*step(.06, .20, AX)*step(1.0, 1.35, Z)
    if P.crook: v += (HEAD*step(1.44,1.62,Z)*.008*P.crook)[:,None]*np.array((1.,0,0)); v[:,2] += SIDE*g((.03,-.13,1.50),(.02,.03,.015))*.003*P.crook
    if P.beast:
        v = v+beast(CANON, **P.beast)*np.clip(HEAD*1.4-.2, 0, 1)[:,None]
        if P.beast.get('ears', .1): v = ears_up(v, P.beast.get('ears', .1))
    if P.gaunt:                                                                                    # ribs, hollow belly, collarbones
        n = normals(v); side = W[:, [BONES.index(b) for b in ('spine','chest')]].sum(1); rib = np.sin((Z-AX*.45+Y*.35)*2*np.pi/.036)*g((.09,-.05,1.17), (.075,.12,.11))
        v = v+n*(side*(rib*.0035-g((0,-.09,1.03), (.13,.08,.10))*.030))[:,None]*P.gaunt
    if P.stoop: v = stoop(v, P.stoop)
    rest = .16+.10*P.hood                                                                          # nobody stands with their eyes wide
    return v+(expressions(v, p, only='blink')['blink']-v)*rest

def stoop(v, a):
    """Old backs bend: the chest tips forward, the head stays level."""
    k = step(1.02, 1.36, v[:,2]); out = v.copy(); out[:,1] -= k*k*.075*a; out[:,2] -= k*k*.035*a; return out

def stretch(v, how):
    """how: {bone prefix: (length, thickness)}. Longer bones carry everything after them."""
    J = joints(v); idx = {n: i for i, n in enumerate(JOINTS)}; kids = {}
    for i, p in enumerate(PARENT): kids.setdefault(p, []).append(i)
    def rule(n):
        best = max((k for k in how if n.startswith(k)), key=len, default=None); return how[best] if best else (1., 1.)
    J2 = J.copy(); T = {}
    for i, n in enumerate(JOINTS):
        p = PARENT[i]
        if p >= 0:
            pn = JOINTS[p]; M = T.get(pn, np.eye(3)); J2[i] = J2[p]+M@(J[i]-J[p])
        if n in BONES:
            c = kids.get(i, []); m = next((k for k in c if JOINTS[k].startswith(('middle','spine','chest','neck','head'))), c[0] if c else None)
            ln, th = rule(n)
            a = J[m]-J[i] if m is not None else np.array((0,0,1.)); a = a/(np.linalg.norm(a)+1e-9)
            T[n] = np.eye(3)*th+np.outer(a, a)*(ln-th)
    out = np.zeros_like(v)
    for b, n in enumerate(BONES):
        i = idx[n]; out += W[:,b:b+1]*(J2[i]+(v-J[i])@T[n].T)
    return out

# --- expressions ---------------------------------------------------------------------------------------------------
MOUTH_Z = 1.4972
def _lower():
    """1 on the lower lip and jaw, 0 above the mouth. Sharp between the lips, soft across the cheeks and corners."""
    corner = .0275; z = MOUTH_Z-step(.0, .03, AX)*.0012; below = z-Z
    lips = np.where(below > 0, np.maximum(step(corner, .017, AX), step(.004, .030, below)), 0)
    soft = step(-.022, .034, below-np.clip(Y+.10, 0, .2)*.50)
    out = step(corner-.003, corner+.012, AX+np.clip(below-.012, 0, .02)*.4); deep = step(-.070, -.100, Y)
    return np.clip(lips*(1-out)*deep+soft*(1-(1-out)*deep), 0, 1)*step(.02, -.05, Y)*HEAD*step(1.415, 1.445, Z+np.clip(Y+.12,0,.2)*.2)
LOWER = _lower()

def eye_of(p):
    f = p.get('fem', 0.); e = EYE*(1-f)+EYE_F*f+head_shift(p); 
    return e+beast(EYE[None], **p['beast'])[0]*np.array((1,1,1)) if p.get('beast') else e

def head_shift(p): return np.array((0., -.075, -.035))*p.get('stoop', 0.)+np.array(p.get('off', (0.,0.,0.)))
def hinge_of(p): return np.array((0, -.030, 1.535-.036*p.get('fem', 0.)))+head_shift(p)

def expressions(v, p, only=None):
    """Each is the moved copy of v."""
    e = eye_of(p); out = {}; z0 = EYE[2]
    # Lids slide around the eyeball, measured on canon.
    r = np.stack([AX-EYE[0], Y-EYE[1], Z-EYE[2]], 1); R = np.linalg.norm(r, axis=1)
    phi = np.degrees(np.arctan2(r[:,2], -r[:,1])); near = step(.030, .0165, R)*(r[:,1] < .004)
    def lids(up, down):
        a = near*np.where(phi > 1, up*step(72, 22, phi), down*step(-66, -20, phi)); a = np.radians(a)
        q = v.copy(); c = np.stack([SIDE*e[0], np.full(len(v), e[1]), np.full(len(v), e[2])], 1); t = v-c
        cs, sn = np.cos(a), np.sin(a)
        # +a raises the lid.
        q[:,1] = c[:,1]+t[:,1]*cs+t[:,2]*sn; q[:,2] = c[:,2]+t[:,2]*cs-t[:,1]*sn; return q
    out['blink'] = lids(-29, 6)
    if only: return out
    out['wide'] = lids(13, -7)
    def moved(q, parts):
        q = q.copy()
        for w, x, y, z in parts: q[:,0] += SIDE*w*x; q[:,1] += w*y; q[:,2] += w*z
        return q
    hinge = hinge_of(p)
    a = np.radians(15)*LOWER; t = v-hinge; q = v.copy()
    q[:,1] = hinge[1]+t[:,1]*np.cos(a)-t[:,2]*np.sin(a); q[:,2] = hinge[2]+t[:,2]*np.cos(a)+t[:,1]*np.sin(a); out['jaw'] = q
    corner, cheek = g((.027,-.135,1.497), (.012,.025,.012)), g((.042,-.120,1.530), (.020,.03,.018))
    out['smile'] = moved(v, [(corner, .0075, .0045, .0085), (cheek, .002, -.0045, .005), (g((.033,-.13,z0-.014), (.018,.02,.007)), 0, 0, .0022)])
    out['sad'] = moved(v, [(corner, .000, .001, -.0065), (g((.014,-.150,z0+.024), (.013,.03,.014)), -.003, -.001, .007), (g((.046,-.13,z0+.022), (.014,.03,.012)), 0, 0, -.004), (g((0,-.145,1.478), (.02,.02,.010)), 0, -.002, .003)])
    out['angry'] = moved(v, [(g((.014,-.150,z0+.020), (.015,.03,.013)), -.0045, -.002, -.0062), (g((.046,-.13,z0+.024), (.014,.03,.012)), 0, 0, .003), (g((.017,-.15,z0-.040), (.010,.02,.010)), .002, 0, .0025), (g((.018,-.145,1.507), (.012,.02,.007)), 0, 0, .0028)])
    out['raise'] = moved(v, [(g((.028,-.145,z0+.026), (.026,.03,.016)), 0, -.0005, .0078)])
    out['oo'] = moved(v, [(corner, -.0085, -.004, 0), (g((0,-.15,MOUTH_Z), (.018,.02,.014)), -.001, -.0055, 0)])
    return out

# --- things that are not people ------------------------------------------------------------------------------------
EAR = np.clip(g((.088,-.005,1.553), (.020,.036,.040))*1.5, 0, 1)*(AX > .062)
def beast(q, long=.16, drop=.08, narrow=.35, ears=.10, eyes=.020, girth=1., blunt=0.):
    """Draws the face out into a muzzle. q: points on the base head. Returns how far each one moves."""
    x, y, z = q.T; ax = np.abs(x); s = np.sign(x); z0 = EYE[2]; d = np.zeros_like(q)
    front = step(-.045, -.150, y)*step(z0+.020, z0-.045, z)*step(1.425, 1.450, z+np.clip(-y-.10, 0, .1)*.3)
    d[:,1] -= long*front**1.25; d[:,2] -= drop*front; d[:,0] -= x*narrow*front
    bridge = step(z0+.05, z0-.03, z)*step(-.07, -.13, y); d[:,1] -= long*.10*bridge
    tip = step(-.115, -.150, y)*step(z0-.005, z0-.040, z)*step(1.425, 1.450, z); d[:,2] += (z-1.497)*blunt*tip; d[:,0] += x*blunt*.55*tip      # a muzzle ends blunt
    e = np.exp(-(((ax-EYE[0])/.030)**2+((y-EYE[1])/.040)**2+((z-z0)/.026)**2)); d[:,0] += s*eyes*e; d[:,1] += eyes*.55*e; d[:,2] += eyes*.35*e
    nose = np.exp(-(((ax-.014)/.014)**2+((y+.145)/.03)**2+((z-(z0-.045))/.014)**2)); d[:,0] += s*.012*nose*girth
    return d

def ears_up(v, tall=.10, back=.02, w=EAR):
    """Moves the ears to the top of the skull and draws them to a point."""
    base = np.array((.072, .0, 1.553)); t = np.stack([AX, Y, Z], 1)-base; up = np.clip((t[:,2]+.03)/.065, 0, 1.1); point = 1-.80*up**1.6; out = np.stack([.052+(t[:,0]*.9+t[:,1]*.75)*point+.016*up, back+(t[:,1]*.7-t[:,0]*.5)*point, 1.640+up*(tall+.02)], 1); out[:,0] *= SIDE
    return v*(1-w[:,None])+out*w[:,None]
