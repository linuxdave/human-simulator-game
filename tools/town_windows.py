"""Gives every window in the town pack a room of its own. Each pane of glass learns where in its window it is, in metres from the middle (second texture coordinates),
and four numbers that belong to the whole window (colours): two at random, its width and its height. shaders/window.gdshader draws the rooms."""
import json,sys
import numpy as np
P=(sys.argv[1] if len(sys.argv)>1 else './')+'assets/town/'
PANES={'glass_clean_01_010','Glass_Dirty_01_031','glass_dirty_01_063','frosted_glass_072'}
g=json.load(open(P+'town.gltf')); blob=bytearray(open(P+'town.bin','rb').read()); T={5126:np.float32,5125:np.uint32,5123:np.uint16,5121:np.uint8}; N={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}
if any('TEXCOORD_1' in p['attributes'] for m in g['meshes'] for p in m['primitives']): sys.exit('already done')
def get(i):
    a=g['accessors'][i]; v=g['bufferViews'][a['bufferView']]; t=T[a['componentType']]; n=N[a['type']]; o=v.get('byteOffset',0)+a.get('byteOffset',0)
    return np.frombuffer(bytes(blob[o:o+a['count']*n*np.dtype(t).itemsize]),t).reshape(a['count'],n)
def put(arr,kind,target,ctype,lim=False):
    while len(blob)%4: blob.append(0)
    g['bufferViews'].append({'buffer':0,'byteOffset':len(blob),'byteLength':arr.nbytes,'target':target}); blob.extend(arr.tobytes()); a={'bufferView':len(g['bufferViews'])-1,'componentType':ctype,'count':len(arr),'type':kind}
    if lim: a['min']=[float(x) for x in arr.min(0)]; a['max']=[float(x) for x in arr.max(0)]
    g['accessors'].append(a); return len(g['accessors'])-1
rng=np.random.default_rng(11); total=0; book={}
for m in g['meshes']:
    for p in m['primitives']:
        if g['materials'][p['material']]['name'] not in PANES: continue
        pos=get(p['attributes']['POSITION']).astype(float); idx=get(p['indices']).reshape(-1,3).astype(int); t=pos[idx].reshape(-1,3)       # every triangle gets its own three points
        n=np.cross(t[1::3]-t[0::3],t[2::3]-t[0::3]); area=np.linalg.norm(n,axis=1); ok=area>1e-7; t=t.reshape(-1,3,3)[ok]; n=n[ok]/area[ok][:,None]; nor=get(p['attributes']['NORMAL'])[idx].reshape(-1,3,3)[ok]; uv=get(p['attributes']['TEXCOORD_0'])[idx].reshape(-1,3,2)[ok] if 'TEXCOORD_0' in p['attributes'] else np.zeros((len(t),3,2))
        s=np.sign((n*nor.mean(1)).sum(1)); n*=np.where(s==0,1,s)[:,None]; c=t.mean(1); flat=np.abs(n[:,1])<0.75; h=np.stack([n[:,0],n[:,2]],1); h/=np.maximum(np.linalg.norm(h,axis=1,keepdims=True),1e-6); side=np.stack([h[:,1],np.zeros(len(h)),-h[:,0]],1)          # cross(up, outward)
        group=-np.ones(len(t),int); k=0
        for i in range(len(t)):         # panes close to each other in the same wall are one window
            if group[i]>=0: continue
            group[i]=k; todo=[i]
            while todo:
                a=todo.pop(); lo=t[a].min(0)-0.16; hi=t[a].max(0)+0.16; same=(group<0)&((n@n[a])>0.93)&np.all((t.max(1)>=lo)&(t.min(1)<=hi),axis=1); group[same]=k; todo+=list(np.nonzero(same)[0])
            k+=1
        off=np.zeros((len(t),3,2),np.float32); col=np.zeros((len(t),3,4),np.uint8)
        for w in range(k):
            q=group==w; pts=t[q].reshape(-1,3); sd=side[q][0]; u=pts@sd; v=pts[:,1]; u0=(u.min()+u.max())/2; v0=(v.min()+v.max())/2; off[q,:,0]=(t[q]@sd-u0); off[q,:,1]=t[q][:,:,1]-v0
            mid=pts.mean(0); base=m.get('name','').replace('__f1',''); a,b=rng.integers(0,256),rng.integers(0,256)
            if m.get('name','').endswith('__f1') and base in book: near=min(book[base],key=lambda e:np.abs(e[0]-mid).sum()); a,b=near[1]          # the far copy keeps the same rooms
            else: book.setdefault(base,[]).append((mid,(a,b)))
            col[q]=[a,b,int(np.clip((u.max()-u.min())/5*255,1,255)),int(np.clip((v.max()-v.min())/5*255,1,255))]
        cnt=len(t)*3; p['attributes']={'POSITION':put(t.reshape(-1,3).astype(np.float32),'VEC3',34962,5126,True),'NORMAL':put(np.repeat(n,3,0).astype(np.float32),'VEC3',34962,5126),'TEXCOORD_0':put(uv.reshape(-1,2).astype(np.float32),'VEC2',34962,5126),'TEXCOORD_1':put(off.reshape(-1,2),'VEC2',34962,5126)}
        a=put(col.reshape(-1,4),'VEC4',34962,5121); g['accessors'][a]['normalized']=True; p['attributes']['COLOR_0']=a; p['indices']=put(np.arange(cnt,dtype=np.uint16)[:,None],'SCALAR',34963,5123); total+=k; print(m.get('name'),g['materials'][p['material']]['name'],'panes',len(t),'windows',k)
g['buffers'][0]['byteLength']=len(blob); json.dump(g,open(P+'town.gltf','w'),separators=(',',':')); open(P+'town.bin','wb').write(blob); print(total,'windows, town.bin',len(blob)//1024,'kB')
