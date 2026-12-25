# andar e correr gravados de gente de verdade (CMU): acha um ciclo, tira o deslocamento, fecha o laço e grava para tools/passo.gd
import sys; sys.path.insert(0,'/home/claude/tmpw/passo')
from ciclo import *
from scipy.interpolate import CubicSpline
def mq(r): return R.from_quat(r.as_quat()*np.array([1,-1,-1,1]))
SW=lambda n: n[:-2]+('_r' if n.endswith('_l') else '_l') if n[-2:] in('_l','_r') else n
def limpa(n,lado,arms):
    I,G,P,F=load(pth(n)); s=0.884/np.linalg.norm(P[I['LeftUpLeg']][0]-P[I['LeftFoot']][0]); k=np.arange(1,len(P[0]))
    d={a:G[I[m]][k]*G[I[m]][0].inv() for a,m in MAP.items()}
    hip=P[I['Hips']][k]*s; u=hip[-1]-hip[0]; Y=R.from_euler('y',-np.arctan2(u[0],u[2]))
    d={a:Y*r for a,r in d.items()}; hip=Y.apply(hip); fl=Y.apply(P[I['LeftFoot']][k]*s); fr=Y.apply(P[I['RightFoot']][k]*s)
    hip[:,1]-=min(np.percentile(fl[:,1],2),np.percentile(fr[:,1],2))-0.087
    rel=(fl-fr)[:,2]
    if lado=='r':
        d={a:mq(d[SW(a)]) for a in d}; hip[:,0]*=-1; rel=-(fr-fl)[:,2]*-1; rel=(fr-fl)[:,2]
    for sd,sg in(('l',1),('r',-1)):
        ch=d['spine_03']; v=ch.inv().apply(d['upperarm_'+sd].apply([sg,0,0])); out=np.degrees(np.arcsin(np.clip(v[:,0]*sg,-1,1))); down=np.clip(-v[:,1],0,1)
        fix=R.from_rotvec(np.radians((ease(out,arms,4.)-out)*down)[:,None]*ch.apply([0,0,1])*sg)
        for a in('upperarm_','lowerarm_','hand_'): d[a+sd]=fix*d[a+sd]
    pk,_=find_peaks(rel,height=.15,distance=int(F*.4))
    return d,hip,rel,pk,F
def amostra(r,t):
    q=r.as_quat().copy()
    for i in range(1,len(q)):
        if q[i]@q[i-1]<0: q[i]*=-1
    i=np.clip(t.astype(int),0,len(q)-2); f=(t-i)[:,None]; x=q[i]*(1-f)+q[i+1]*f
    return x/np.linalg.norm(x,axis=1,keepdims=True)
def nl(a,b,w):
    b=np.where((a*b).sum(1,keepdims=True)<0,-b,b); x=a*(1-w)+b*w; return x/np.linalg.norm(x,axis=1,keepdims=True)
def ciclo1(n,lado,arms,N,fase,sua=0.0):
    d,hip,rel,pk,F=limpa(n,lado,arms); a,b=pk[0],pk[1]; L=b-a; tr=len(hip)
    vel=(hip[b]-hip[a])*F/L
    f=(np.arange(N)/N-fase)%1.0         # fase 0 deles = pé esquerdo mais à frente
    t0=a+f*L
    # o fecho do laço mora no trecho em que há gravação dos dois lados
    W=min(0.30,a/L,1.0) if a/L>0.12 else 0.0; Wd=min(0.30,(tr-2-b)/L)
    q={}; usa='antes' if W>=Wd else 'depois'; w_=max(W,Wd)
    def fecha(func,lin=None):
        x=func(t0)
        if usa=='antes':     # fim do ciclo escorrega para o que veio antes do começo
            y=func(np.maximum(t0-L,0)); k=np.clip((f-(1-w_))/w_,0,1)
        else:                # começo do ciclo vem do que há depois do fim
            y=func(np.minimum(t0+L,tr-2)); k=np.clip(1-f/w_,0,1)
        return x,y,(k*k*(3-2*k))[:,None]
    for o in ORD:
        x,y,k=fecha(lambda t:amostra(d[o],t)); q[o]=nl(x,y,k)
    rede=hip-np.outer(np.arange(tr)-a,vel/F); rede[:,1]=hip[:,1]
    x,y,k=fecha(lambda t:np.stack([np.interp(t,np.arange(tr),rede[:,j]) for j in range(3)],1)); h=x*(1-k)+y*k
    h[:,0]-=h[:,0].mean(); h[:,2]-=h[:,2].mean()
    # sobra de emenda
    print(n,'ciclo %.2fs vel %.2f emenda %s %.2f'%(L/F,np.hypot(vel[0],vel[2]),usa,w_))
    return q,h,L/F,float(np.hypot(vel[0],vel[2]))
def suave(q,h,n=1):
    for _ in range(n):
        for o in q:
            Q=q[o]; al=lambda x:np.where((x*Q).sum(1,keepdims=True)<0,-x,x); x=al(np.roll(Q,1,0))*.25+Q*.5+al(np.roll(Q,-1,0))*.25; q[o]=x/np.linalg.norm(x,axis=1,keepdims=True)
        h=np.roll(h,1,0)*.25+h*.5+np.roll(h,-1,0)*.25
    return q,h
if __name__=='__main__':
    CL=json.load(open('/home/claude/tmpw/passo/escolha.json')); out={}
    rest={b['n']:R.from_quat(b['q']) for b in B}
    for nm,(src,lado,arms,N,fase) in CL.items():
        q,h,T,v=ciclo1(src,lado,arms,N,fase); q,h=suave(q,h)
        g={o:R.from_quat(q[o])*rest[o] for o in q}; pos,gg=fk(g,h)
        # pé de apoio: velocidade dele para trás = velocidade natural do clipe
        chao=B[IX['ball_l']]['o'][1]; h[:,1]+=chao-np.stack([pos[IX['ball_l']],pos[IX['ball_r']]])[:,:,1].min(); pos,gg=fk(g,h)
        fl=np.stack([pos[IX['ball_l']],pos[IX['ball_r']]]); lo=fl[:,:,1].min(); vz=(np.roll(fl,-1,1)-np.roll(fl,1,1))[:,:,2]/(2*T/N); ap=fl[:,:,1]<lo+.025
        loc={}
        for i,bn in enumerate(B):
            o=bn['n']
            if o not in g: continue
            pn=B[bn['p']]['n']; l=((g[pn] if pn in g else rest[pn]).inv()*g[o]).as_quat()
            l=np.vstack([l,l[:1]])
            for j in range(1,N+1):
                if l[j]@l[j-1]<0: l[j]*=-1
            loc[o]=np.round(l,5).tolist()
        pr=rest['root'].inv().apply(np.vstack([h,h[:1]]))
        out[nm]={'dur':T,'n':N,'rot':loc,'pos':np.round(pr,5).tolist()}
        print('  ',nm,'quadril %.2f..%.2f'%(h[:,1].min(),h[:,1].max()),'dedo min %.3f'%lo,'pe apoio %.2f'%-np.median(vz[ap]),'espalha %.2f'%vz[ap].std())
    json.dump(out,open('/home/claude/tmpw/passo/passos.json','w'))
