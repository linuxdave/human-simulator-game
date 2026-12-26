"""Takes the scooter out of the town pack (Amazon Lumberyard Bistro, CC BY 4.0), stands it up straight, and splits it into body, steering and two wheels so that it can be ridden.
Writes assets/vehicles/vehicles.gltf, which uses the pictures of the town pack. x is to its left, y up, z forward, the ground at 0."""
import json,os,sys
import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
P=sys.argv[1] if len(sys.argv)>1 else './'; show='--show' in sys.argv
g=json.load(open(P+'assets/town/town.gltf')); raw=open(P+'assets/town/town.bin','rb').read(); T={5126:np.float32,5125:np.uint32,5123:np.uint16,5121:np.uint8}; N={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}
def get(i):
    a=g['accessors'][i]; v=g['bufferViews'][a['bufferView']]; t=T[a['componentType']]; n=N[a['type']]; return np.frombuffer(raw,t,count=a['count']*n,offset=v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(a['count'],n)
m=g['meshes'][[n for n in g['nodes'] if n['name']=='vespa_1'][0]['mesh']]; parts=[]          # (material, positions, normals, uvs) of every loose piece
for p in m['primitives']:
    pos=get(p['attributes']['POSITION']).astype(float); nor=get(p['attributes']['NORMAL']).astype(float); uv=get(p['attributes']['TEXCOORD_0']).astype(float); idx=get(p['indices']).reshape(-1,3).astype(int)
    u,inv=np.unique(np.round(pos*2000).astype(int),axis=0,return_inverse=True); inv=inv.reshape(-1); f=inv[idx]; r=np.concatenate([f[:,0],f[:,1]]); c=np.concatenate([f[:,1],f[:,2]]); k,lab=connected_components(coo_matrix((np.ones(len(r)),(r,c)),shape=(len(u),len(u))),directed=False); tl=lab[f[:,0]]
    for j in np.unique(tl): t=idx[tl==j]; parts.append([p['material'],pos[t].reshape(-1,3),nor[t].reshape(-1,3),uv[t].reshape(-1,2)])
name=lambda i:g['materials'][i]['name']
def axle(v): c=v.mean(0); w,e=np.linalg.eigh(np.cov((v-c).T)); return e[:,0]
def hub(v): return (v.max(0)+v.min(0))/2
tires=[q for q in parts if name(q[0]).startswith('tire')]; tires.sort(key=lambda q:-len(q[1])); wf,wr=sorted(tires[:2],key=lambda q:q[1][:,0].mean()); hf,hr=hub(wf[1]),hub(wr[1]); ar=axle(wr[1]); af=axle(wf[1])
z=hf-hr; ar-=0; x=ar if ar@np.cross([0,1,0],z)>0 else -ar; z-=x*(z@x); z/=np.linalg.norm(z); y=np.cross(z,x); y/=np.linalg.norm(y); R=np.stack([x,y,z]); rad=np.abs((wr[1]-hr)@y).max(); base=(hf+hr)/2
stood=(base.tolist(),float(np.degrees(np.arctan2(z[0],z[2]))))
for q in parts: q[1]=(q[1]-base)@R.T+[0,rad,0]; q[2]=q[2]@R.T
hf,hr=hub(wf[1]),hub(wr[1]); af=axle(wf[1]); af=af if af[0]>0 else -af; print('wheel radius %.3f, front hub %s, rear hub %s, front wheel turned %.1f degrees, tilt %.1f'%(rad,hf.round(3),hr.round(3),np.degrees(np.arctan2(-af[2],af[0])),np.degrees(np.arcsin(af[1]))))
if show:
    for q in sorted(parts,key=lambda q:-len(q[1]))[:46]: print(name(q[0]),len(q[1])//3,q[1].min(0).round(2),q[1].max(0).round(2))
# ---- which piece belongs where
A=np.array([0.0,1.0,0.235]); B=np.array([0.0,0.25,0.62]); a=(A-B)/np.linalg.norm(A-B)          # the steering turns about this line, from the front fork up to the handlebar
def turn(v,deg,o=A):
    t=np.radians(deg); c,s=np.cos(t),np.sin(t); K=np.array([[0,-a[2],a[1]],[a[2],0,-a[0]],[-a[1],a[0],0]]); M=np.eye(3)*c+s*K+(1-c)*np.outer(a,a); return (v-o)@M.T+o if o is not None else v@M.T
out={'scooter_body':[],'scooter_steer':[],'scooter_wheel_f':[],'scooter_wheel_r':[],'scooter_stand':[]}
def in_wheel(q,h): c=hub(q[1]); r=np.sqrt(((q[1]-h)[:,1:]**2).sum(1)).max(); return r<rad+0.012 and np.abs(c[0]-h[0])<0.075 and np.hypot(*(c-h)[1:])<0.17
for q in parts:
    c=hub(q[1]); lo,hi=q[1].min(0),q[1].max(0); n=name(q[0])
    front=(n.startswith('tire') or n.startswith('wheel')) and in_wheel(q,hf) or (n.startswith('wheel') and np.hypot(*(c-hf)[1:])<0.2); rear=(n.startswith('tire') or n.startswith('wheel')) and in_wheel(q,hr) and abs(c[0]-hr[0])<0.09
    if front: out['scooter_wheel_f'].append(q)
    elif rear: out['scooter_wheel_r'].append(q)
    elif lo[1]<-0.02 and hi[1]<0.3: out['scooter_stand'].append(q)
    elif (c[2]>0.40 and hi[1]<0.62) or (c[1]>0.925 and c[2]>-0.05) or (hi[1]>1.0 and hi[2]>0.6): out['scooter_steer'].append(q)
    else: out['scooter_body'].append(q)
# the front was parked with the bars turned: find how far, and turn it straight
best=min((abs(axle(np.concatenate([turn(q[1],d) for q in out['scooter_wheel_f'] if name(q[0]).startswith('tire')]))[2]),d) for d in np.arange(-40,40.1,0.25)); fix=best[1]
for k in ('scooter_wheel_f','scooter_steer'):
    for q in out[k]: q[1]=turn(q[1],fix); q[2]=turn(q[2],fix,None)
hf2=hub(np.concatenate([q[1] for q in out['scooter_wheel_f'] if name(q[0]).startswith('tire')])); shift=np.array([-hf2[0],0,0])
for k in ('scooter_wheel_f','scooter_steer'):
    for q in out[k]: q[1]=q[1]+shift
hf2=hf2+shift; print('straightened by %.1f degrees; front hub now %s'%(fix,hf2.round(3)))
for k,o in (('scooter_wheel_f',hf2),('scooter_wheel_r',hr),('scooter_steer',A)):
    for q in out[k]: q[1]=q[1]-o
bars=np.concatenate([q[1] for q in out['scooter_steer']]); grips=[bars[(np.abs(bars[:,0]-s)<0.05)&(np.abs(bars[:,1])<0.12)].mean(0) for s in (0.30,-0.30)]
seat=np.concatenate([q[1] for q in out['scooter_body']]); s=seat[(np.abs(seat[:,0])<0.05)&(seat[:,2]<0.0)&(seat[:,2]>-0.65)]; print('pieces',{k:len(v) for k,v in out.items()},'grips from the pivot',[g_.round(3).tolist() for g_ in grips],'seat top %.3f'%s[:,1].max())
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
new={'asset':{'version':'2.0','generator':'make_scooter.py','copyright':'Scooter from Amazon Lumberyard Bistro, ORCA, CC BY 4.0'},'scene':0,'scenes':[{'nodes':[]}],'nodes':[],'meshes':[],'materials':[],'textures':[],'images':[],'samplers':g.get('samplers',[{}]),'buffers':[],'bufferViews':[],'accessors':[]}; blob=bytearray(); mats={}; imgs={}
def tex(i):
    t=g['textures'][i]; s=t['source']
    if s not in imgs: new['images'].append({'uri':'../town/'+g['images'][s]['uri']}); new['textures'].append({**{k:v for k,v in t.items() if k!='source'},'source':len(new['images'])-1}); imgs[s]=len(new['textures'])-1
    return imgs[s]
def material(i):
    if i not in mats:
        m=json.loads(json.dumps(g['materials'][i])); 
        for d in (m.get('pbrMetallicRoughness',{}),m):
            for k in ('baseColorTexture','metallicRoughnessTexture','normalTexture','occlusionTexture','emissiveTexture'):
                if k in d: d[k]['index']=tex(d[k]['index'])
        new['materials'].append(m); mats[i]=len(new['materials'])-1
    return mats[i]
def put(arr,kind,target,ctype,lim=False):
    while len(blob)%4: blob.append(0)
    new['bufferViews'].append({'buffer':0,'byteOffset':len(blob),'byteLength':arr.nbytes,'target':target}); blob.extend(arr.tobytes()); q={'bufferView':len(new['bufferViews'])-1,'componentType':ctype,'count':len(arr),'type':kind}
    if lim: q['min']=[float(x) for x in arr.min(0)]; q['max']=[float(x) for x in arr.max(0)]
    new['accessors'].append(q); return len(new['accessors'])-1
for k,list_ in out.items():
    prims=[]
    for mt in sorted({q[0] for q in list_}):
        v=np.concatenate([np.concatenate([q[1],q[2],q[3]],1) for q in list_ if q[0]==mt]); u,inv=np.unique(np.round(v,5),axis=0,return_inverse=True); prims.append({'attributes':{'POSITION':put(u[:,:3].astype(np.float32),'VEC3',34962,5126,True),'NORMAL':put(u[:,3:6].astype(np.float32),'VEC3',34962,5126),'TEXCOORD_0':put(u[:,6:].astype(np.float32),'VEC2',34962,5126)},'indices':put(inv.reshape(-1).astype(np.uint32)[:,None],'SCALAR',34963,5125),'material':material(mt)})
    new['meshes'].append({'name':k,'primitives':prims}); new['nodes'].append({'name':k,'mesh':len(new['meshes'])-1}); new['scenes'][0]['nodes'].append(len(new['nodes'])-1); print(k,sum(new['accessors'][p['indices']]['count']//3 for p in prims),'tris')
os.makedirs(P+'assets/vehicles',exist_ok=True); new['buffers']=[{'uri':'vehicles.bin','byteLength':len(blob)}]; json.dump(new,open(P+'assets/vehicles/vehicles.gltf','w'),separators=(',',':')); open(P+'assets/vehicles/vehicles.bin','wb').write(blob)
json.dump({'wheel':round(float(rad),4),'front':hf2.round(4).tolist(),'rear':hr.round(4).tolist(),'pivot':A.tolist(),'axis':a.round(5).tolist(),'grips':[g_.round(3).tolist() for g_ in grips],'seat':[0.0,round(float(s[:,1].max()),3),-0.30],'floor':0.30,'stood':[round(stood[0][0]-15.8783,2),round(stood[0][2]+12.5148,2),round(stood[1],1)]},open(P+'data/scooter.json','w'),indent=1); print('vehicles.bin',len(blob)//1024,'kB',[i['uri'] for i in new['images']])
