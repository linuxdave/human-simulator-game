"""The backs and sides of the town's buildings were made to be hidden. This finds their blank walls and gives them windows with shutters, sills and drainpipes.
Each building is looked at from its four sides; wherever a big enough piece of wall is flat and empty, in line with the floors, a window goes in. Adds meshes called <building>__back."""
import ctypes,json,os,subprocess,sys,tempfile
import numpy as np
P=(sys.argv[1] if len(sys.argv)>1 else './')+'assets/town/'; HERE=os.path.dirname(os.path.abspath(__file__))
so=os.path.join(tempfile.mkdtemp(),'r.so'); subprocess.run(['gcc','-O3','-shared','-fPIC','-o',so,os.path.join(HERE,'raster.c'),'-lm'],check=True); C=ctypes.CDLL(so)
g=json.load(open(P+'town.gltf')); blob=bytearray(open(P+'town.bin','rb').read()); T={5126:np.float32,5125:np.uint32,5123:np.uint16,5121:np.uint8}; N={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}
if any(n['name'].endswith('__back') for n in g['nodes']): sys.exit('already done')
MAT={m['name']:i for i,m in enumerate(g['materials'])}; FRAME,SILL,PIPE=MAT['wood_painted_grey_01_067'],MAT['concrete_plaster_grey_01_065'],MAT['wood_painted_grey_01_067']; SHUT=[MAT[x] for x in ('wood_painted_cian_01_074','wood_painted_green_01_012','wood_painted_red_bright_082','wood_painted_grey_01_067')]
if 'window_room' not in MAT: g['materials'].append({'name':'window_room','pbrMetallicRoughness':{'baseColorFactor':[0.05,0.07,0.08,1],'roughnessFactor':0.06,'metallicFactor':0}}); MAT['window_room']=len(g['materials'])-1
ROOM=MAT['window_room']
def get(i):
    a=g['accessors'][i]; v=g['bufferViews'][a['bufferView']]; t=T[a['componentType']]; n=N[a['type']]; o=v.get('byteOffset',0)+a.get('byteOffset',0); return np.frombuffer(bytes(blob[o:o+a['count']*n*np.dtype(t).itemsize]),t).reshape(a['count'],n)
def put(arr,kind,target,ctype,lim=False,norm=False):
    while len(blob)%4: blob.append(0)
    g['bufferViews'].append({'buffer':0,'byteOffset':len(blob),'byteLength':arr.nbytes,'target':target}); blob.extend(arr.tobytes()); a={'bufferView':len(g['bufferViews'])-1,'componentType':ctype,'count':len(arr),'type':kind}
    if lim: a['min']=[float(x) for x in arr.min(0)]; a['max']=[float(x) for x in arr.max(0)]
    if norm: a['normalized']=True
    g['accessors'].append(a); return len(g['accessors'])-1
def best_angle(xz):
    r=[]
    for a in np.arange(0,90,1.0):
        c,s=np.cos(np.radians(a)),np.sin(np.radians(a)); u=xz[:,0]*c+xz[:,1]*s; w=-xz[:,0]*s+xz[:,1]*c; r.append(((np.percentile(u,99)-np.percentile(u,1))*(np.percentile(w,99)-np.percentile(w,1)),a))
    return min(r)[1]
class Kit:
    def __init__(s): s.m={}
    def add(s,mat,p,n,uv,idx,uv2=None,col=None):
        e=s.m.setdefault(mat,[[],[],[],[],0,[],[]]); e[0].append(p); e[1].append(n); e[2].append(uv); e[3].append(np.asarray(idx)+e[4]); e[4]+=len(p); e[5].append(uv2 if uv2 is not None else np.zeros((len(p),2))); e[6].append(col if col is not None else np.zeros((len(p),4)))
    def box(s,mat,F,c,size,scale=0.6,back=False):        # F: the wall's own axes as columns (along, up, out) and its origin
        R,o=F; h=np.array(size)/2; c=np.array(c,float)
        for ax in range(3):
            for sg in (1,-1):
                if ax==2 and sg==-1 and not back: continue
                a,b=[(1,2),(2,0),(0,1)][ax]; q=[]
                for i,j in ((-1,-1),(1,-1),(1,1),(-1,1)): v=np.zeros(3); v[ax]=sg*h[ax]; v[a]=i*h[a]; v[b]=j*h[b]; q.append(v)
                q=np.array(q if sg>0 else q[::-1]); n=np.zeros(3); n[ax]=sg; w=c+q; s.add(mat,o+w@R.T,np.tile(R@n,(4,1)),np.stack([w[:,a],w[:,b]],1)*scale if ax!=0 else np.stack([w[:,2],w[:,1]],1)*scale,[0,1,2,0,2,3])
    def pane(s,F,c,w,h,rng):
        R,o=F; q=np.array([[-w/2,-h/2,0],[w/2,-h/2,0],[w/2,h/2,0],[-w/2,h/2,0]]); p=o+(np.array(c,float)+q)@R.T; n=R[:,2]; side=np.cross([0,1,0],n); mid=o+R@np.array(c,float); d=p-mid; col=np.tile([rng.integers(0,256),rng.integers(0,256),int(w/5*255),int(h/5*255)],(4,1)); s.add(ROOM,p,np.tile(n,(4,1)),np.zeros((4,2)),[0,1,2,0,2,3],np.stack([d@side,d[:,1]],1),col)
    def pipe(s,F,u,z,y0,y1,r=0.055):
        R,o=F; k=8; a=np.arange(k+1)/k*2*np.pi; p=[];n=[];t=[];i=[]
        for q in range(k+1):
            d=np.array([np.cos(a[q]),0,np.sin(a[q])])
            for y in (y0,y1): p.append(np.array([u,y,z])+d*r); n.append(d); t.append([q/k*0.4,y*0.6])
        for q in range(k): i+=[q*2,q*2+1,q*2+3,q*2,q*2+3,q*2+2]
        s.add(PIPE,o+np.array(p)@R.T,np.array(n)@R.T,np.array(t),i)
        for y in np.arange(y0+0.8,y1,2.4): s.box(PIPE,F,(u,y,z-0.03),(0.16,0.05,0.12))
CELL=0.1; total=0; report=[]
for node in list(g['nodes']):
    nm=node['name']
    if 'building' not in nm or '__' in nm or '_01_' in nm or 'ivy' in nm or nm.endswith('_7'): continue
    tri=[];mat=[]
    for p in g['meshes'][node['mesh']]['primitives']: v=get(p['attributes']['POSITION']).astype(float); t=v[get(p['indices']).reshape(-1,3).astype(int)]; tri.append(t); mat+= [p['material']]*len(t)
    tri=np.concatenate(tri); mat=np.array(mat,np.int32); cr=np.cross(tri[:,1]-tri[:,0],tri[:,2]-tri[:,0]); ar=np.linalg.norm(cr,axis=1)/2; up=np.abs(cr[:,1])/(ar*2+1e-9)<0.05; yaw=np.degrees(np.arctan2(cr[up,0],cr[up,2]))%360; hist=np.bincount((yaw+0.5).astype(int)%360,weights=ar[up],minlength=360); sides=[]       # which ways its walls face
    smooth=hist+np.roll(hist,1)+np.roll(hist,-1)
    while smooth.max()>18 and len(sides)<10: a=int(smooth.argmax()); near=[(a+d)%360 for d in range(-3,4)]; sel=[(d,hist[(a+d)%360]) for d in (-1,0,1)]; sides.append(a+sum(d*x for d,x in sel)/max(sum(x for _,x in sel),1e-6)); smooth[near]=0
    rng=np.random.default_rng(sum(map(ord,nm))); kit=Kit(); put_in=0; shut=SHUT[sum(map(ord,nm))%4]
    for a in sides:
        a=np.radians(a); out=np.array([np.sin(a),0,np.cos(a)]); along=np.cross([0,1,0],out); R=np.stack([along,[0,1,0],out],1); q=tri@R          # along the wall, up, outward
        lo=q.reshape(-1,3).min(0); hi=q.reshape(-1,3).max(0); w=int((hi[0]-lo[0])/CELL)+1; h=int(min(hi[1],26)/CELL)+1; depth=np.full(w*h,-1e9,np.float32); what=np.full(w*h,-1,np.int32); buf=np.ascontiguousarray(q.reshape(-1,9)); ids=np.arange(len(q),dtype=np.int32)
        C.raster(buf.ctypes.data_as(ctypes.c_void_p),ids.ctypes.data_as(ctypes.c_void_p),len(q),depth.ctypes.data_as(ctypes.c_void_p),what.ctypes.data_as(ctypes.c_void_p),w,h,ctypes.c_double(lo[0]),ctypes.c_double(0.0),ctypes.c_double(CELL)); D=depth.reshape(h,w)
        F=(R,np.zeros(3)); W,H=1.15,1.75; ru,rv0,rv1=1.05,1.25,1.35; good={}
        for st in range(7):
            v=2.25+st*3.35; j0,j1=int((v-rv0)/CELL),int((v+rv1)/CELL)
            if j1>=h: break
            for i in range(int(ru/CELL)+1,w-int(ru/CELL)-1):
                r=D[j0:j1,i-int(ru/CELL):i+int(ru/CELL)]; m=np.median(r)
                if m>-1e8 and np.abs(r-m).max()<0.035 : good.setdefault(i,[]).append((st,float(m)))
        if not good: continue
        cols=[]; keys=sorted(good,key=lambda i:(-len(good[i]),abs((i*CELL)%2.9-1.45)))
        while keys:
            i=keys.pop(0); cols.append(i); keys=[x for x in keys if abs(x-i)*CELL>=2.75]
        for i in cols:
            u=lo[0]+(i+0.5)*CELL
            for st,z in good[i]:
                if rng.random()<0.10: continue
                v=2.25+st*3.35; closed=rng.random()<0.22; put_in+=1; f=0.09
                kit.box(SILL,F,(u,v-H/2-0.06,z+0.07),(W+0.36,0.11,0.24)); kit.box(SILL,F,(u,v+H/2+0.10,z+0.035),(W+0.30,0.17,0.12))
                for sx in (-1,1): kit.box(FRAME,F,(u+sx*(W/2-f/2),v,z+0.02),(f,H,0.10))
                kit.box(FRAME,F,(u,v+H/2-f/2,z+0.02),(W-f*2,f,0.10)); kit.box(FRAME,F,(u,v-H/2+f/2,z+0.02),(W-f*2,f,0.10))
                if closed:
                    for sx in (-1,1): kit.box(shut,F,(u+sx*W*0.245,v,z+0.06),(W*0.475,H-0.10,0.045),0.9); [kit.box(shut,F,(u+sx*W*0.245,v+y,z+0.09),(W*0.40,0.035,0.02),0.9) for y in np.arange(-H/2+0.2,H/2-0.1,0.17)]
                else:
                    kit.box(FRAME,F,(u,v,z+0.012),(0.06,H-f*2,0.07)); kit.box(FRAME,F,(u,v+H*0.16,z+0.010),(W-f*2,0.045,0.06)); kit.pane(F,(u,v,z+0.008),W-f*1.6,H-f*1.6,rng)
                    for sx in (-1,1): kit.box(shut,F,(u+sx*(W/2+W*0.26),v,z+0.035),(W*0.49,H-0.04,0.045),0.9); [kit.box(shut,F,(u+sx*(W/2+W*0.26),v+y,z+0.065),(W*0.41,0.035,0.02),0.9) for y in np.arange(-H/2+0.16,H/2-0.1,0.17)]
        flat=[(i,m) for i in good for st,m in good[i] if st==0]
        if len(flat)>25:             # one drainpipe on a wide blank side, between two windows
            i0=min(x for x,_ in flat); i1=max(x for x,_ in flat); near=[abs(x-(i0+i1)//2) for x in range(i0,i1)]; best=[x for x in range(i0,i1) if all(abs(x-c)*CELL>1.05 for c in cols)]
            if best:
                i=min(best,key=lambda x:abs(x-(i0+i1)//2)); col=D[:,min(max(i,0),w-1)]; z=float(np.median(col[5:35])); top=0
                for j in range(h):
                    if abs(col[j]-z)>0.05 and j*CELL>1: break
                    top=j*CELL
                if top>3: kit.pipe(F,lo[0]+(i+0.5)*CELL,z+0.09,0.15,top-0.15)
    if not kit.m: report.append((nm,0)); continue
    prims=[]
    for mt,(p,n,uv,idx,c,uv2,col) in kit.m.items():
        p,n,uv,idx,uv2,col=[np.concatenate(x) for x in (p,n,uv,idx,uv2,col)]; at={'POSITION':put(p.astype(np.float32),'VEC3',34962,5126,True),'NORMAL':put(n.astype(np.float32),'VEC3',34962,5126),'TEXCOORD_0':put(uv.astype(np.float32),'VEC2',34962,5126)}
        if mt==ROOM: at['TEXCOORD_1']=put(uv2.astype(np.float32),'VEC2',34962,5126); at['COLOR_0']=put(col.astype(np.uint8),'VEC4',34962,5121,norm=True)
        prims.append({'attributes':at,'indices':put(idx.astype(np.uint32)[:,None],'SCALAR',34963,5125),'material':mt})
    g['meshes'].append({'name':nm+'__back','primitives':prims}); g['nodes'].append({'name':nm+'__back','mesh':len(g['meshes'])-1}); g['scenes'][0]['nodes'].append(len(g['nodes'])-1); total+=put_in; report.append((nm,put_in,sum(len(x[3]) and sum(map(len,x[3]))//3 for x in kit.m.values())))
g['buffers'][0]['byteLength']=len(blob); json.dump(g,open(P+'town.gltf','w'),separators=(',',':')); open(P+'town.bin','wb').write(blob); print(report); print(total,'new windows, town.bin',len(blob)//1024,'kB')
