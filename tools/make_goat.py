"""A stand-in goat: smooth blobs melted together and tied to a small skeleton, with a coat colour painted on. Not final art.   python3 make_goat.py <project folder>"""
import os,sys
HERE=os.path.dirname(os.path.abspath(__file__)); src=open(os.path.join(HERE,'make_characters.py')).read().split("# ---- the Human's bones")[0].replace("'assets/characters'","'assets/goat'"); exec(src)
BONES=[('body',-1,(0,.57,0)),('chest',0,(0,.61,.17)),('neck',1,(0,.70,.28)),('head',2,(0,.945,.405)),('jaw',3,(0,.915,.455)),('earL',3,(.070,.985,.385)),('earR',3,(-.070,.985,.385)),('tail',0,(0,.70,-.36))]
for f,z,par in (('F',.205,1),('B',-.225,0)):
    for s,x in (('L',1),('R',-1)): k=len(BONES); BONES+=[('leg'+f+s,par,(x*.112,.50,z)),('shin'+f+s,k,(x*.115,.275,z+(.012 if f=='F' else -.030))),('hoof'+f+s,k+1,(x*.115,.055,z+(.0 if f=='F' else -.005)))]
IDX={b[0]:i for i,b in enumerate(BONES)}; J=np.array([b[2] for b in BONES],float); sm=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
def flat(p,a,b,ra,rb,n,thin):       # a round-ended cone squashed along n
    n=np.asarray(n,float)/np.linalg.norm(n); q=lambda v:v+np.outer((v-a)@n,n)*(1/thin-1); d,t=cone(q(p),a,b,ra,rb); return d*(.55+.45*thin),t
def parts(p):
    o={'torso':(melt(cone(p,A3(0,.585,-.205),A3(0,.605,.185),.182,.168)[0],ball(p,A3(0,.520,-.02),A3(.172,.135,.215)),.06),None),'neck':cone(p,A3(0,.665,.235),A3(0,.910,.385),.125,.084),'head':cone(p,A3(0,.955,.400),A3(0,.868,.600),.092,.058),'brow':(ball(p,A3(0,.985,.415),A3(.082,.062,.085)),None),'beard':cone(p,A3(0,.815,.565),A3(0,.720,.530),.026,.006),'tail':cone(p,A3(0,.690,-.355),A3(0,.800,-.440),.040,.016)}
    for s,x in (('L',1),('R',-1)):
        o['ear'+s]=flat(p,A3(x*.070,.985,.385),A3(x*.205,.935,.335),.030,.022,A3(x*.15,.45,.9),.40)
        for f in 'FB':
            a,b,c=J[IDX['leg'+f+s]],J[IDX['shin'+f+s]],J[IDX['hoof'+f+s]]; d1,t1=cone(p,a+(A3(0,.02,0)),b,.082 if f=='F' else .098,.044); d2,t2=cone(p,b,c,.043,.034); d2=np.maximum(d2,.050-p[:,1]); o['leg'+f+s]=(melt(d1,d2,.02),np.where(d1<d2,t1*.5,.5+t2*.5))
    return o
def goat(p):
    q=parts(p); d=melt(q['torso'][0],q['neck'][0],.075); d=melt(d,melt(q['head'][0],q['brow'][0],.03),.045); d=melt(d,q['tail'][0],.03)
    for s in 'LR': d=melt(d,q['ear'+s][0],.016); [d:=melt(d,q['leg'+f+s][0],.045) for f in 'FB']
    d=melt(d,q['beard'][0],.014); eye=np.minimum(ball(p,A3(.076,.985,.462),.024),ball(p,A3(-.076,.985,.462),.024)); d=carve(d,eye,.008)
    nos=np.minimum(ball(p,A3(.021,.876,.655),A3(.010,.007,.016)),ball(p,A3(-.021,.876,.655),A3(.010,.007,.016))); return carve(d,nos,.004)
def weights(p,sharp=.018):
    q=parts(p); W=np.zeros((len(p),len(BONES))); tot=np.zeros(len(p))
    def add(d,rows): w=np.exp(-np.maximum(d,-.03)/sharp); tot[:]+=w; [W.__setitem__((slice(None),IDX[b]),W[:,IDX[b]]+w*v) for b,v in rows]
    z=p[:,2]; c=sm(-.05,.20,z); add(q['torso'][0],[('body',1-c),('chest',c)]); t=q['neck'][1]; a,b=sm(-.05,.35,t),sm(.65,1.02,t); add(q['neck'][0],[('chest',1-a),('neck',a*(1-b)),('head',a*b)])
    j=sm(.0,.05,z-.505)*sm(.012,-.010,p[:,1]-(.905-.36*(z-.47))); h=np.minimum(q['head'][0],q['brow'][0]); add(h,[('head',1-j),('jaw',j)]); add(q['beard'][0],[('jaw',np.ones(len(p)))]); k=sm(-.02,.25,q['tail'][1]); add(q['tail'][0],[('body',1-k),('tail',k)])
    for s in 'LR':
        k=sm(.0,.3,q['ear'+s][1]); add(q['ear'+s][0],[('head',1-k),('ear'+s,k)])
        for f,par in (('F','chest'),('B','body')): d,t=q['leg'+f+s]; r=sm(-.02,.16,t); e=sm(.36,.62,t); g=sm(.90,1.0,t); add(d,[(par,(1-r)*.6),('leg'+f+s,(1-e)*(1-(1-r)*.6)),('shin'+f+s,e*(1-g)),('hoof'+f+s,e*g)])
    return W/tot[:,None]
def noise(p,f,seed):
    r=np.random.default_rng(seed); s=np.zeros(len(p))
    for k in range(5): d=r.normal(size=3); d/=np.linalg.norm(d); s+=np.sin(p@d*f*(1+.35*k)+r.uniform(0,6.28))
    return s/5
def paint(p,n):         # red: patch (0 pale, 1 dark); green: skin showing (nose, inner ear); blue: how long the coat is here
    q=parts(p); patch=sm(.02,.16,noise(p*A3(1,1,1),8.5,5)+.25*noise(p,21,6)-.05); face=q['head'][0]<q['neck'][0]; blaze=sm(.030,.016,np.abs(p[:,0]))*face*(p[:,1]>.86); patch=np.where(face,np.maximum(patch,sm(.02,.05,np.abs(p[:,0]))*.9),patch)*(1-blaze); sock=sm(.30,.20,p[:,1]); patch=patch*(1-sock)+sock*.15
    ear=np.minimum(q['earL'][0],q['earR'][0])<.008; inner=ear&(n[:,2]>.35); nose=sm(.028,.012,np.linalg.norm((p-A3(0,.880,.655))*A3(1,1.2,1),axis=1)); skin=np.maximum(inner*.8,nose)
    long=np.full(len(p),.62); long=np.where(q['beard'][0]<.012,1.0,long); long=np.where(face,.22,long); long=np.where(ear,.18,long); long=long*np.where(p[:,1]<.42,sm(.10,.42,p[:,1])*.85+.15,1); long=np.where((q['torso'][0]<.03)&(p[:,1]<.56),np.maximum(long,.95),long); long=np.where(q['tail'][0]<.015,.95,long); long*=1-np.clip(skin,0,1); e=np.minimum(np.linalg.norm(p-A3(.076,.985,.462),axis=1),np.linalg.norm(p-A3(-.076,.985,.462),axis=1)); long*=sm(.026,.045,e); long*=sm(.052,.085,p[:,1])
    return np.stack([patch,skin,long,np.ones(len(p))],1)
P=Pack(OUT,'Functional stand-in made for The Human Simulator; not final art'); inv=np.tile(np.eye(4),(len(BONES),1,1)); inv[:,:3,3]=-J
m=lambda n,c,r=.6:P.material(n,lambda:{'name':n,'pbrMetallicRoughness':{'baseColorFactor':[*c,1],'metallicFactor':0,'roughnessFactor':r}})
def horn(p):
    d=np.full(len(p),9.)
    for x in (1,-1):
        c=[A3(x*.034,1.020,.405),A3(x*.044,1.105,.385),A3(x*.062,1.172,.330),A3(x*.086,1.198,.255),A3(x*.108,1.180,.190)]; r=[.0265,.0225,.0180,.0125,.0050]; s=np.zeros(len(p))
        for i in range(4): q,t=cone(p,c[i],c[i+1],r[i],r[i+1]); near=q<d; d=np.where(near,q,d); s=np.where(near,i+t,s)
        d=d+.0016*np.sin(s*22)*(d<.03)
    return d
hoof=lambda p:np.min([np.maximum(cone(p,A3(x*.115,.012,z+.012),A3(x*.115,.060,z-.002),.044,.036)[0],np.maximum(-p[:,1],.0045-np.hypot(np.abs(p[:,0]-x*.115),np.maximum(z+.02-p[:,2],0)))) for x in (1,-1) for z in (.205,-.230)],0)
eyes=lambda p:np.minimum(ball(p,A3(.074,.985,.461),.0225),ball(p,A3(-.074,.985,.461),.0225))
todo=[('coat',goat,(-.25,.0,-.50),(.25,1.08,.70),.0078,9000,None),('fur',goat,(-.25,.0,-.50),(.25,1.08,.70),.011,3600,None),('horns',horn,(-.14,.98,.15),(.14,1.24,.45),.0048,2400,'head'),('hooves',hoof,(-.19,-.01,-.32),(.19,.11,.30),.0045,1600,'hoof'),('eyes',eyes,(-.11,.95,.42),(.11,1.02,.50),.0035,900,'head')]
for name,f,lo,hi,step,tris,rigid in todo:
    v,n,t=surface(f,np.array(lo),np.array(hi),step,tris); w=weights(v) if rigid is None else np.eye(len(BONES))[[IDX['head']]*len(v)] if rigid=='head' else np.eye(len(BONES))[[IDX['hoof'+('F' if q[2]>0 else 'B')+('L' if q[0]>0 else 'R')] for q in v]]
    j=np.argsort(-w,1)[:,:4]; ww=np.take_along_axis(w,j,1); ww/=ww.sum(1,keepdims=True); c=paint(v,n) if name in('coat','fur') else np.ones((len(v),4)); uv=v[:,:2]; uv2=np.c_[v[:,2],np.zeros(len(v))]          # the fur needs to know where each point is when the goat stands still
    if name=='eyes': x=np.sign(v[:,0]); uv=np.c_[(v[:,2]-.461)/.0225,(v[:,1]-.985)/.0225]
    t=np.asarray(t).reshape(-1); prim={'attributes':{'POSITION':P.acc(v.astype('<f4'),'VEC3',34962,box=True),'NORMAL':P.acc(n.astype('<f4'),'VEC3',34962),'TEXCOORD_0':P.acc(uv.astype('<f4'),'VEC2',34962),'TEXCOORD_1':P.acc(uv2.astype('<f4'),'VEC2',34962),'COLOR_0':P.acc(c.astype('<f4'),'VEC4',34962),'JOINTS_0':P.acc(j.astype('<u2'),'VEC4',34962,comp=5123),'WEIGHTS_0':P.acc(ww.astype('<f4'),'VEC4',34962)},'indices':P.acc(t.astype('<u2') if len(v)<65536 else t.astype('<u4'),'SCALAR',34963,comp=5123 if len(v)<65536 else 5125),'material':m('goat_'+name,(.8,.75,.68))}
    P.nodes.append({'name':'m_'+name,'mesh':len(P.meshes),'skin':0}); P.meshes.append({'name':'m_'+name,'primitives':[prim]}); P.info[name]={'tris':len(t)//3}; print(name,len(v),'points',len(t)//3,'tris')
base=len(P.nodes); first=list(range(base))
for i,(n,par,pos) in enumerate(BONES): kids=[base+k for k,b in enumerate(BONES) if b[1]==i]; P.nodes.append({'name':n,'translation':(J[i]-(J[par] if par>=0 else 0)).tolist(),**({'children':kids} if kids else {})})
P.accs.append({'bufferView':P.view(inv.transpose(0,2,1).astype('<f4').reshape(-1,16)),'componentType':5126,'count':len(BONES),'type':'MAT4'}); ibm=len(P.accs)-1; P.nodes.append({'name':'goat','children':first+[base]})
P.save('goat'); f=os.path.join(OUT,'goat.gltf'); d=json.load(open(f)); d['skins']=[{'inverseBindMatrices':ibm,'skeleton':base,'joints':[base+i for i in range(len(BONES))]}]; d['scenes']=[{'nodes':[len(P.nodes)-1]}]; json.dump(d,open(f,'w')); print('goat.bin',os.path.getsize(os.path.join(OUT,'goat.bin'))//1024,'kB')
# a pair of horns for the Human's own head, in the Human's own space
OUT=OUT.replace('assets/goat','assets/goat_things'); P=Pack(OUT,'Functional stand-in made for The Human Simulator; not final art')
def big(p):
    d=np.full(len(p),9.)
    for x in (1,-1):
        c=[A3(x*.105,1.690,.055),A3(x*.140,1.800,.035),A3(x*.185,1.895,-.045),A3(x*.225,1.915,-.150),A3(x*.250,1.870,-.235)]; r=[.043,.036,.028,.019,.008]; s=np.zeros(len(p))
        for i in range(4): q,t=cone(p,c[i],c[i+1],r[i],r[i+1]); near=q<d; d=np.where(near,q,d); s=np.where(near,i+t,s)
        d=d+.0030*np.sin(s*20)*(d<.04)
    return d
v,n,t=surface(big,np.array((-.32,1.60,-.30)),np.array((.32,1.98,.14)),.006,3600); P.mesh('horns_hat',[(v,n,v[:,:2],np.asarray(t).reshape(-1),P.material('horn',lambda:{'name':'horn','pbrMetallicRoughness':{'baseColorFactor':[.36,.30,.23,1],'metallicFactor':0,'roughnessFactor':.5}}))]); P.save('goat_things'); print('horns',len(t))
