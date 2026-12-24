import numpy as np, json, glob, os, sys
from scipy.spatial.transform import Rotation as R
B=json.load(open(os.path.dirname(os.path.abspath(__file__))+'/ossos.json')); IX={b['n']:i for i,b in enumerate(B)}
MAP={'pelvis':'Hips','spine_01':'LowerBack','spine_02':'Spine','spine_03':'Spine1','neck_01':'Neck','Head':'Head'}
for s,S in (('l','Left'),('r','Right')):
    MAP.update({'clavicle_'+s:S+'Shoulder','upperarm_'+s:S+'Arm','lowerarm_'+s:S+'ForeArm','hand_'+s:S+'Hand','thigh_'+s:S+'UpLeg','calf_'+s:S+'Leg','foot_'+s:S+'Foot','ball_'+s:S+'ToeBase'})
ORD=[b['n'] for b in B if b['n'] in MAP]
def bvh(path):
    L=open(path).read().split('\n'); names=[];par=[];off=[];ch=[];st=[];i=0;end=False
    while True:
        w=L[i].split(); i+=1
        if not w: continue
        if w[0] in('ROOT','JOINT'): names.append(w[1]);par.append(st[-1] if st else -1);off.append(None);ch.append(0);cur=len(names)-1;end=False
        elif w[0]=='End': end=True
        elif w[0]=='{': st.append(cur if not end else -9)
        elif w[0]=='}': st.pop()
        elif w[0]=='OFFSET' and not end: off[cur]=[float(x) for x in w[1:4]]
        elif w[0]=='CHANNELS': ch[cur]=int(w[1])
        elif w[0]=='MOTION': break
    n=int(L[i].split()[1]); ft=float(L[i+1].split()[-1])
    D=np.array([[float(x) for x in l.split()] for l in L[i+2:i+2+n] if l.strip()])
    return names,par,np.array(off),ch,D,ft
def load(path):
    names,par,off,ch,D,ft=bvh(path); G=[];P=[];c=0
    for j in range(len(names)):
        if ch[j]==6: pos=D[:,c:c+3];c+=3
        r=R.from_euler('ZYX',D[:,c:c+3],degrees=True);c+=3
        if par[j]<0: G.append(r);P.append(pos)
        else: G.append(G[par[j]]*r);P.append(P[par[j]]+G[par[j]].apply(off[j]))
    I={n:i for i,n in enumerate(names)}
    return I,G,P,round(1/ft)
def ease(x,lo,w): # máximo suave
    return lo+w*np.log1p(np.exp((x-lo)/w))
def alvo(path,a,b,fps=20,mirror=False,arms=13.0,still=1.0,turn=True):
    I,G,P,F=load(path); step=F/fps
    t=np.arange(max(1,a*F),min(len(P[0])-1,b*F),step); k=t.astype(int)
    d={n:G[I[m]][k]*G[I[m]][0].inv() for n,m in MAP.items()}
    # frente média vira +Z
    fw=d['spine_03'].apply([0,0,1]).mean(0); yaw=np.arctan2(fw[0],fw[2]); Y=R.from_euler('y',-yaw)
    d={n:Y*r for n,r in d.items()}
    leg=np.linalg.norm(P[I['LeftUpLeg']][0]-P[I['LeftFoot']][0]); sc=0.884/leg
    hip=Y.apply((P[I['Hips']][k])*sc); fe=Y.apply(((P[I['LeftFoot']][k]+P[I['RightFoot']][k])/2)*sc)
    f0=np.minimum(P[I['LeftFoot']][k][:,1],P[I['RightFoot']][k][:,1]).min()*sc
    hip[:,1]-=f0-0.087; base=fe[:,[0,2]]
    hip[:,0]-=base[:,0]; hip[:,2]-=base[:,1]
    if mirror:
        def mq(r):
            q=r.as_quat(); return R.from_quat(q*np.array([1,-1,-1,1]))
        sw=lambda n: n[:-2]+('_r' if n.endswith('_l') else '_l') if n[-2:] in('_l','_r') else n
        d={n:mq(d[sw(n)]) for n in d}; hip[:,0]*=-1
    rest={b['n']:R.from_quat(b['q']) for b in B}
    # braço de gente forte não entra no tronco: abre um pouco quando está caído
    for s,sg in(('l',1),('r',-1)):
        ch=d['spine_03']; v=ch.inv().apply(d['upperarm_'+s].apply([sg,0,0])); out=np.degrees(np.arcsin(np.clip(v[:,0]*sg,-1,1))); down=np.clip(-v[:,1],0,1)
        want=ease(out,arms,4.0); add=(want-out)*down
        fwd=ch.apply([0,0,1]); fix=R.from_rotvec(np.radians(add)[:,None]*fwd*sg)
        for n in('upperarm_','lowerarm_','hand_'): d[n+s]=fix*d[n+s]
    glob={n:d[n]*rest[n] for n in ORD}
    return glob,hip,fps
def fk(glob,hip):
    n=len(hip); pos={}; rest=[R.from_quat(b['q']) for b in B]; O=np.array([b['o'] for b in B]); gg={}
    for i,b in enumerate(B):
        nm=b['n']
        if nm=='root': gg[i]=R.from_quat(np.tile(b['q'],(n,1)));pos[i]=np.zeros((n,3));continue
        p=b['p']
        if nm=='pelvis': pos[i]=hip.copy()
        else: pos[i]=pos[p]+gg[p].apply(rest[p].inv().apply(O[i]-O[p]))
        gg[i]=glob[nm] if nm in glob else gg[p]*(rest[p].inv()*rest[i])
    return pos,gg
