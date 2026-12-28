"""What hides what: for every building, a few plain boxes that lie well inside its walls. The engine skips whatever is wholly behind them.
Reads assets/town, writes data/occluders.json. A building you can see through (an arch, an open back) gets a box only where it is truly solid."""
import json,sys
import numpy as np
from scipy import ndimage
P=sys.argv[1] if len(sys.argv)>1 else './'
V=0.35
g=json.load(open(P+'assets/town/town.gltf')); raw=open(P+'assets/town/town.bin','rb').read()
def get(i):
    a=g['accessors'][i]; v=g['bufferViews'][a['bufferView']]; t={5126:np.float32,5125:np.uint32,5123:np.uint16,5121:np.uint8}[a['componentType']]; n={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]
    return np.frombuffer(raw,t,count=a['count']*n,offset=v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(a['count'],n)
def soup(node):
    out=[]
    for p in g['meshes'][node['mesh']]['primitives']:
        m=g['materials'][p['material']]
        if m.get('alphaMode','OPAQUE')=='MASK': continue
        v=get(p['attributes']['POSITION']).astype(np.float64); out.append(v[get(p['indices']).reshape(-1,3).astype(int)])
    return np.concatenate(out)
def best_angle(xz):
    r=[]
    for a in np.arange(0,90,1.0):
        c,s=np.cos(np.radians(a)),np.sin(np.radians(a)); u=xz[:,0]*c+xz[:,1]*s; w=-xz[:,0]*s+xz[:,1]*c; r.append(((np.percentile(u,99)-np.percentile(u,1))*(np.percentile(w,99)-np.percentile(w,1)),a))
    return min(r)[1]
def rect(mask):         # largest rectangle of ones: (area, y0, y1, x0, x1)
    h=np.zeros(mask.shape[1],int); best=(0,0,0,0,0)
    for y in range(mask.shape[0]):
        h=np.where(mask[y],h+1,0); st=[]
        for x in range(len(h)+1):
            c=h[x] if x<len(h) else 0; s=x
            while st and st[-1][1]>=c:
                s,k=st.pop(); a=k*(x-s)
                if a>best[0]: best=(a,y-k+1,y+1,s,x)
            st.append((s,c))
    return best
out={}
for n in g['nodes']:
    if 'mesh' not in n or 'building' not in n['name'] or '_01_' in n['name'] or 'ivy' in n['name'] or n['name']=='paris_building_6': continue      # number 6 has a yard between its walls, and the box would lie right across it
    t=soup(n); ang=best_angle(t.reshape(-1,3)[:,[0,2]]); c,s=np.cos(np.radians(ang)),np.sin(np.radians(ang)); R=np.array([[c,0,s],[0,1,0],[-s,0,c]]); q=t@R.T     # turned so that its walls run along the axes
    e1=np.linalg.norm(q[:,1]-q[:,0],axis=1); e2=np.linalg.norm(q[:,2]-q[:,0],axis=1); k=np.clip(np.ceil(np.maximum(e1,e2)/(V*0.45)).astype(int),1,90); pts=[]
    for m in np.unique(k):      # points spread over every triangle, closer together than one cell
        w=q[k==m]; i,j=np.meshgrid(np.arange(m+1),np.arange(m+1),indexing='ij'); ok=i+j<=m; u=(i[ok]/m)[None,:,None]; v=(j[ok]/m)[None,:,None]; pts.append((w[:,None,0]+(w[:,None,1]-w[:,None,0])*u+(w[:,None,2]-w[:,None,0])*v).reshape(-1,3))
    pts=np.concatenate(pts); lo=pts.min(0)-V*2; dim=np.ceil((pts.max(0)-lo)/V).astype(int)+3; I=((pts-lo)/V).astype(int); wall=np.zeros(dim,bool); wall[I[:,0],I[:,1],I[:,2]]=True
    ground=max(int((0.0-lo[1])/V),0); up=np.maximum.accumulate(wall[:,::-1],1)[:,::-1]; e=np.maximum.accumulate(wall,0); w_=np.maximum.accumulate(wall[::-1],0)[::-1]; n_=np.maximum.accumulate(wall,2); s_=np.maximum.accumulate(wall[:,:,::-1],2)[:,:,::-1]
    inside=(up.astype(int)+e+w_+n_+s_)>=4; inside[:,:ground+1]=inside[:,ground+2:ground+3]          # walls on at least three sides and a roof; an arch has only two
    inside=ndimage.binary_erosion(inside,np.ones((3,1,3),bool),iterations=2)|False; inside[:,:-1]&=inside[:,1:]|True
    if inside.sum()<200: print(n['name'],'nothing solid'); continue
    b0=ground+1; col=np.zeros((dim[0],dim[2]),int); alive=np.ones_like(col,bool)
    for y in range(b0,dim[1]): alive&=inside[:,y,:]|((y<b0+3)&(col==0)&True); col=np.where(alive&inside[:,y,:],y+1,col)      # how high it is solid without a gap
    boxes=[]
    for _ in range(5):
        best=(0,)
        for H in np.unique(col[col>0]):
            if (H-b0)*V<2.5: continue
            a,y0,y1,x0,x1=rect(col>=H)
            if a*(H-b0)>best[0] and min(y1-y0,x1-x0)*V>=1.6: best=(a*(H-b0),y0,y1,x0,x1,H)
        if best[0]*V**3<25: break
        _,x0,x1,z0,z1,H=best; col[x0:x1,z0:z1]=0; a=lo+np.array([x0,b0,z0])*V+0.12; b=lo+np.array([x1,H,z1])*V-0.12; a[1]=-0.4; mid=(a+b)/2@R; boxes.append({"at":mid.round(3).tolist(),"size":(b-a).round(3).tolist(),"yaw":round(float(ang),1)})
    vol=sum(np.prod(b['size']) for b in boxes); full=np.prod(q.reshape(-1,3).max(0)-q.reshape(-1,3).min(0)); print(n['name'],'turned',ang,'boxes',len(boxes),'fill %.0f%%'%(100*vol/full),[b['size'] for b in boxes][:3])
    if boxes: out['town/'+n['name']]=boxes
json.dump(out,open(P+'data/occluders.json','w'),separators=(',',':')); print(len(out),'buildings',sum(len(v) for v in out.values()),'boxes')
