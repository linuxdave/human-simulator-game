"""Leaves and flowers in the town pack, for further away: fewer and larger leaves instead of melted ones.
Adds three thinner copies of every leafy surface to assets/town as meshes called <name>__l1 .. __l3. The game joins them into levels of detail,
and data/leaf_levels.json says how much each level may be off, in metres."""
import json,sys
import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
P=(sys.argv[1] if len(sys.argv)>1 else './')+'assets/town/'
g=json.load(open(P+'town.gltf')); blob=bytearray(open(P+'town.bin','rb').read())
keep=[n for n in g['nodes'] if '__l' not in n.get('name','')]
if len(keep)!=len(g['nodes']): sys.exit('already done')
T={5126:np.float32,5125:np.uint32,5123:np.uint16,5121:np.uint8}; N={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}
def get(i):
    a=g['accessors'][i]; v=g['bufferViews'][a['bufferView']]; t=T[a['componentType']]; n=N[a['type']]
    return np.frombuffer(bytes(blob[v.get('byteOffset',0)+a.get('byteOffset',0):][:a['count']*n*np.dtype(t).itemsize]),t).reshape(a['count'],n)
def put(arr,kind,target,ctype,lim=False):
    while len(blob)%4: blob.append(0)
    g['bufferViews'].append({'buffer':0,'byteOffset':len(blob),'byteLength':arr.nbytes,'target':target}); blob.extend(arr.tobytes())
    a={'bufferView':len(g['bufferViews'])-1,'componentType':ctype,'count':len(arr),'type':kind}
    if lim: a['min']=[float(x) for x in arr.min(0)]; a['max']=[float(x) for x in arr.max(0)]
    g['accessors'].append(a); return len(g['accessors'])-1
LEVELS=[(0.45,1.38),(0.17,2.05),(0.065,3.0)]; rng=np.random.default_rng(4); done=0; keys={}
for n in list(keep):
    if 'mesh' not in n: continue
    m=g['meshes'][n['mesh']]; leafy=[]
    for si,p in enumerate(m['primitives']):
        mat=g['materials'][p['material']]
        if mat.get('alphaMode')=='MASK' and g['accessors'][p['indices']]['count']//3>=600: leafy.append((si,p))
    if not leafy or 'awning' in n['name']: continue
    cut=[]
    for si,p in leafy:
        pos=get(p['attributes']['POSITION']); nor=get(p['attributes']['NORMAL']); uv=get(p['attributes']['TEXCOORD_0']); idx=get(p['indices']).reshape(-1,3).astype(int)
        u,inv=np.unique(np.round(pos*5000).astype(int),axis=0,return_inverse=True); inv=inv.reshape(-1); f=inv[idx]; r=np.concatenate([f[:,0],f[:,1]]); c=np.concatenate([f[:,1],f[:,2]]); k,lab=connected_components(coo_matrix((np.ones(len(r)),(r,c)),shape=(len(u),len(u))),directed=False); card=lab[inv]        # which card each point belongs to
        ids=np.unique(card[idx[:,0]]); tri=card[idx[:,0]]
        if len(ids)<40 or len(idx)/len(ids)>30: continue
        cen=np.zeros((k,3)); cnt=np.bincount(card,minlength=k)[:,None]; 
        for a in range(3): cen[:,a]=np.bincount(card,weights=pos[:,a],minlength=k)
        cen/=np.maximum(cnt,1); order=rng.permutation(ids); cut.append((si,p,pos,nor,uv,idx,card,tri,cen,order))
    if not cut: continue
    size=np.concatenate([np.linalg.norm(c[2][c[5][:,0]]-c[8][c[7]],axis=1)*2 for c in cut]); s_=float(np.median(size)); keys[n['name']]=[round(min(s_*x,c),4) for x,c in ((0.30,0.06),(0.75,0.15),(1.5,0.32))]
    for l,(share,grow) in enumerate(LEVELS):
        prims=[]
        for si,p,pos,nor,uv,idx,card,tri,cen,order in cut:
            chosen=np.zeros(len(cen),bool); chosen[order[:max(int(len(order)*share),12)]]=True; t=idx[chosen[tri]]; used,back=np.unique(t,return_inverse=True); q=cen[card[used]]+(pos[used]-cen[card[used]])*grow
            prims.append({'attributes':{'POSITION':put(q.astype(np.float32),'VEC3',34962,5126,True),'NORMAL':put(nor[used].astype(np.float32),'VEC3',34962,5126),'TEXCOORD_0':put(uv[used].astype(np.float32),'VEC2',34962,5126)},'indices':put(back.reshape(-1).astype(np.uint32)[:,None],'SCALAR',34963,5125),'material':p['material']})
        g['meshes'].append({'name':f"{m.get('name',n['name'])}__l{l+1}",'primitives':prims}); g['nodes'].append({'name':f"{n['name']}__l{l+1}",'mesh':len(g['meshes'])-1}); node=len(g['nodes'])-1
        g['scenes'][0]['nodes'].append(node)
    done+=1; print(n['name'],[len(c[5]) for c in cut],'->',[sum(g['accessors'][q['indices']]['count']//3 for q in g['meshes'][g['nodes'][-3+l]['mesh']]['primitives']) for l in range(3)])
g['buffers'][0]['byteLength']=len(blob); json.dump(g,open(P+'town.gltf','w'),separators=(',',':')); open(P+'town.bin','wb').write(blob); json.dump(keys,open(P+'../../data/leaf_levels.json','w'),indent=1); print(done,'meshes, town.bin',len(blob)//1024,'kB')
