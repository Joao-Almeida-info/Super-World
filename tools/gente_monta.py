# corta os trechos gravados, fecha os que repetem e grava as rotações locais para tools/gente.gd
from alvo import *
from scipy.spatial.transform import Slerp
D='/home/claude/mocap/cmu/'
F=24
def pth(n):
    a,b=n.split('_'); return [x for x in glob.glob(D+'data/**/*.bvh',recursive=True) if os.path.basename(x)[:-4] in(n,'%03d_%s'%(int(a),b))][0]
def mix(q0,q1,k):
    d=(q0*q1).sum(1,keepdims=True); q1=np.where(d<0,-q1,q1); k=k[:,None]
    th=np.arccos(np.clip(np.abs(d),0,1)); s=np.sin(th); w0=np.where(s<1e-4,1-k,np.sin((1-k)*th)/np.maximum(s,1e-6)); w1=np.where(s<1e-4,k,np.sin(k*th)/np.maximum(s,1e-6))
    q=q0*w0+q1*w1; return q/np.linalg.norm(q,axis=1,keepdims=True)
def pega(n,a,b,loop=False,mirror=False,arms=13.):
    x=1.2 if loop else 0
    g,h,_=alvo(pth(n),a-x,b,fps=F,mirror=mirror,arms=arms)
    q={k:v.as_quat() for k,v in g.items()}
    for k in q:
        for i in range(1,len(q[k])):
            if (q[k][i]*q[k][i-1]).sum()<0: q[k][i]*=-1
    if loop:
        m=int(x*F); N=len(h)-m; w=np.arange(m)/m; w=w*w*(3-2*w)
        for k in q:
            t=q[k][m:].copy(); t[N-m:]=mix(t[N-m:],q[k][:m],w); q[k]=t
        t=h[m:].copy(); t[N-m:]=t[N-m:]*(1-w[:,None])+h[:m]*w[:,None]; h=t
    return q,h
LOW=['pelvis','thigh_l','calf_l','foot_l','ball_l','thigh_r','calf_r','foot_r','ball_r']
calm=pega('18_08',1.6,9.0,True)
CL=[
 ('calm','18_08',1.6,9.0,1,0,None),
 ('g_espera','40_10',23.0,31.0,1,0,None),
 ('g_velho','142_15',2.0,9.0,1,0,None),
 ('g_fala1','19_08',10.6,13.6,0,0,1),('g_fala2','19_08',13.4,17.2,0,0,1),('g_fala3','18_08',9.7,12.4,0,0,1),('g_fala4','80_48',1.3,4.9,0,0,1),
 ('g_fala5','19_08',2.6,5.4,0,1,1),('g_fala6','19_08',10.6,13.6,0,1,1),
 ('a_explica','19_08',3.4,6.6,0,0,1),('a_abre','18_08',9.9,12.6,0,0,1),('a_grita','80_48',5.0,8.7,0,0,1),
 ('a_ombros','141_21',.45,2.2,0,0,1),('a_ri','79_70',.4,6.0,0,0,None),('a_triste','79_72',1.2,7.2,0,0,None),
 ('a_oferece','79_06',1.4,4.3,0,0,1),('g_frio','79_68',1.8,8.8,1,0,None),('g_palmas','80_43',1.0,7.4,0,0,1),('g_aceno','111_37',.2,2.7,0,0,1)]
out={}
rest={b['n']:R.from_quat(b['q']) for b in B}
for nm,src,a,b,loop,mir,low in CL:
    q,h=pega(src,a,b,bool(loop),bool(mir))
    N=len(h)
    if low:
        ii=np.arange(N)%len(calm[1])
        for k in LOW: q[k]=calm[0][k][ii]
        h=calm[1][ii]
    loc={}
    for i,bn in enumerate(B):
        n=bn['n']
        if n not in q: continue
        pn=B[bn['p']]['n']; G=R.from_quat(q[n]); P=R.from_quat(q[pn]) if pn in q else rest[pn]
        l=(P.inv()*G).as_quat()
        for j in range(1,N):
            if (l[j]*l[j-1]).sum()<0: l[j]*=-1
        loc[n]=np.round(l,5).tolist()
    # quadril no espaço do osso-pai
    pr=rest['root'].inv().apply(h)
    out[nm]={'fps':F,'n':N,'loop':loop,'rot':loc,'pos':np.round(pr,5).tolist()}
    # vão do cotovelo e mão ao tronco, altura do pé: sanidade
    print(nm,N,'%.1fs'%(N/F),'quadril y %.2f..%.2f'%(h[:,1].min(),h[:,1].max()))
json.dump(out,open('gente.json','w')); print(os.path.getsize('gente.json')//1024,'KB')
