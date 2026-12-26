"""Minimal GLB writer: static or skinned meshes with colour and mask channels."""
import json, struct
import numpy as np

def write(path, meshes, joints=None):
    """meshes: dicts of name,v,n,f,c(RGBA),uv and optional j,w. joints: (name,parent,translation)."""
    blob, views, acc = bytearray(), [], []
    def add(a, kind, target=None, bounds=False):
        while len(blob) % 4: blob.append(0)
        views.append({"buffer":0,"byteOffset":len(blob),"byteLength":a.nbytes, **({"target":target} if target else {})})
        blob.extend(a.tobytes())
        ct = {np.dtype('float32'):5126,np.dtype('uint32'):5125,np.dtype('uint8'):5121,np.dtype('uint16'):5123}[a.dtype]
        d = {"bufferView":len(views)-1,"componentType":ct,"count":len(a),"type":kind}
        if a.dtype == np.uint8 and kind == "VEC4" and target == 34962 and not bounds and add.norm: d["normalized"] = True
        if bounds: d["min"],d["max"] = a.min(0).tolist(),a.max(0).tolist()
        acc.append(d); return len(acc)-1
    add.norm = False
    nodes, gm, mats = [], [], []
    for m in meshes:
        at = {"POSITION":add(m["v"].astype('float32'),"VEC3",34962,True),"NORMAL":add(m["n"].astype('float32'),"VEC3",34962)}
        add.norm = True
        at["COLOR_0"] = add((np.clip(m["c"],0,1)*255).round().astype('uint8'),"VEC4",34962)
        add.norm = False
        at["TEXCOORD_0"] = add(m["uv"].astype('float32'),"VEC2",34962)
        if "j" in m:
            at["JOINTS_0"] = add(m["j"].astype('uint8'),"VEC4",34962)
            at["WEIGHTS_0"] = add(m["w"].astype('float32'),"VEC4",34962)
        idx = add(m["f"].astype('uint32').reshape(-1),"SCALAR",34963)
        mats.append({"name":m["name"]})
        gm.append({"name":m["name"],"primitives":[{"attributes":at,"indices":idx,"material":len(mats)-1}]})
        nodes.append({"name":m["name"],"mesh":len(gm)-1, **({"skin":0} if joints else {})})
    g = {"asset":{"version":"2.0","generator":"BROWNOUT sculpt.py"},"scene":0}
    roots = list(range(len(nodes)))
    if joints:
        base, world, ibm = len(nodes), [], []
        for i,(n,p,t) in enumerate(joints):
            nodes.append({"name":n,"translation":list(map(float,t))})
            world.append(np.array(t,float)+(world[p] if p>=0 else 0))
            m4 = np.eye(4,dtype='float32'); m4[3,:3] = -world[-1]; ibm.append(m4)
            if p>=0: nodes[base+p].setdefault("children",[]).append(base+i)
        g["skins"] = [{"joints":[base+i for i in range(len(joints))],"inverseBindMatrices":add(np.array(ibm).reshape(-1,16),"MAT4"),"skeleton":base}]
        roots.append(base)
    g.update(scenes=[{"nodes":roots}],nodes=nodes,meshes=gm,materials=mats,accessors=acc,bufferViews=views,buffers=[{"byteLength":len(blob)}])
    js = json.dumps(g,separators=(',',':')).encode(); js += b' '*(-len(js)%4); blob += b'\0'*(-len(blob)%4)
    with open(path,'wb') as f:
        f.write(struct.pack('<4sII',b'glTF',2,28+len(js)+len(blob))+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(blob),b'BIN\0')+blob)
