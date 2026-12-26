"""Writes a GLB with skins and expressions. Input is Blender space; the file is Y up, facing +Z."""
import json, struct
import numpy as np
turn = lambda a: np.stack([a[:,0], a[:,2], -a[:,1]], 1)

def write(path, meshes, bones=None):
    """meshes: name,v,n,f(triangles), optional c(RGBA),uv,uv2,j,w,keys={name:(dv,dn)}. bones: (name,parent,head)."""
    blob, views, acc = bytearray(), [], []
    def add(a, kind, target=None, bounds=False, norm=False):
        while len(blob) % 4: blob.append(0)
        views.append({"buffer":0,"byteOffset":len(blob),"byteLength":a.nbytes, **({"target":target} if target else {})}); blob.extend(a.tobytes())
        e = {"bufferView":len(views)-1,"componentType":{'float32':5126,'uint32':5125,'uint8':5121}[a.dtype.name],"count":len(a),"type":kind}
        if norm: e["normalized"] = True
        if bounds: e["min"], e["max"] = a.min(0).tolist(), a.max(0).tolist()
        acc.append(e); return len(acc)-1
    nodes, gm, mats = [], [], []; f32 = lambda a: np.ascontiguousarray(a, 'float32')
    for m in meshes:
        at = {"POSITION":add(f32(turn(m["v"])),"VEC3",34962,True), "NORMAL":add(f32(turn(m["n"])),"VEC3",34962)}
        if "c" in m: at["COLOR_0"] = add((np.clip(m["c"],0,1)*255).round().astype('uint8'),"VEC4",34962,norm=True)
        for k, t in (("uv","TEXCOORD_0"),("uv2","TEXCOORD_1")):
            if k in m: at[t] = add(f32(m[k]),"VEC2",34962)
        if "j" in m: at["JOINTS_0"] = add(m["j"].astype('uint8'),"VEC4",34962); at["WEIGHTS_0"] = add(f32(m["w"]),"VEC4",34962)
        prim = {"attributes":at,"indices":add(m["f"].astype('uint32').reshape(-1),"SCALAR",34963),"material":len(mats)}
        mats.append({"name":m["name"],"doubleSided":True}); mesh = {"name":m["name"],"primitives":[prim]}
        if m.get("keys"):
            prim["targets"] = [{"POSITION":add(f32(turn(dv)),"VEC3",34962,True),"NORMAL":add(f32(turn(dn)),"VEC3",34962)} for dv, dn in m["keys"].values()]
            mesh["extras"] = {"targetNames":list(m["keys"])}; mesh["weights"] = [0.]*len(m["keys"])
        gm.append(mesh); nodes.append({"name":m["name"],"mesh":len(gm)-1, **({"skin":0} if bones else {})})
    out = {"asset":{"version":"2.0","generator":"BROWNOUT figure tools"},"scene":0}; roots = list(range(len(nodes)))
    if bones:
        base, ibm = len(nodes), []; H = turn(np.array([b[2] for b in bones], float))
        for i, (n, p, _) in enumerate(bones):
            nodes.append({"name":n.replace(".","_"),"translation":(H[i]-(H[p] if p >= 0 else 0)).tolist()})
            m4 = np.eye(4, dtype='float32'); m4[3,:3] = -H[i]; ibm.append(m4)
            if p >= 0: nodes[base+p].setdefault("children",[]).append(base+i)
        out["skins"] = [{"joints":[base+i for i in range(len(bones))],"inverseBindMatrices":add(np.array(ibm).reshape(-1,16),"MAT4"),"skeleton":base}]; roots.append(base)
    out.update(scenes=[{"nodes":roots}],nodes=nodes,meshes=gm,materials=mats,accessors=acc,bufferViews=views,buffers=[{"byteLength":len(blob)}])
    js = json.dumps(out,separators=(',',':')).encode(); js += b' '*(-len(js)%4); blob += b'\0'*(-len(blob)%4)
    with open(path,'wb') as f: f.write(struct.pack('<4sII',b'glTF',2,28+len(js)+len(blob))+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(blob),b'BIN\0')+blob)
