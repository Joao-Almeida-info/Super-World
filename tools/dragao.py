# dragão esculpido por volumes: cabeça, mandíbula, pata. z para a frente, y para cima. Só o lado x>=0 é descrito (espelha)
import numpy as np, json, fast_simplification as fs
from skimage.measure import marching_cubes
from scipy import ndimage as nd
def smin(a,b,k): h=np.clip(.5+.5*(b-a)/k,0,1); return b*(1-h)+a*h-k*h*(1-h)
def smax(a,b,k): return -smin(-a,-b,k)
class F:
    def __init__(s,lo,hi,h):
        s.h=h; s.lo=np.array(lo,float); n=[int((hi[i]-lo[i])/h)+1 for i in range(3)]
        s.x,s.y,s.z=np.meshgrid(*[lo[i]+np.arange(n[i])*h for i in range(3)],indexing='ij',sparse=True); s.x=s.x.astype(np.float32);s.y=s.y.astype(np.float32);s.z=s.z.astype(np.float32); s.ax=np.abs(s.x); s.d=None
    def ell(s,c,r,rx=0):
        X=s.ax if c[0]>0 or True else s.x; dx=X-c[0]; dy=s.y-c[1]; dz=s.z-c[2]
        if rx: a=np.radians(rx); dy,dz=dy*np.cos(a)+dz*np.sin(a),-dy*np.sin(a)+dz*np.cos(a)
        q=np.sqrt((dx/r[0])**2+(dy/r[1])**2+(dz/r[2])**2); q2=np.sqrt((dx/r[0]**2)**2+(dy/r[1]**2)**2+(dz/r[2]**2)**2); return (q*(q-1)/np.maximum(q2,1e-6)).astype(np.float32)
    def cap(s,a,b,ra,rb,flat=1.0):
        a=np.array(a,float);b=np.array(b,float);u=b-a;L=u@u; px=s.ax-a[0];py=(s.y-a[1]);pz=s.z-a[2]
        t=np.clip((px*u[0]+py*u[1]+pz*u[2])/L,0,1); return (np.sqrt((px-u[0]*t)**2+((py-u[1]*t)/flat)**2+(pz-u[2]*t)**2)-(ra+(rb-ra)*t)).astype(np.float32)
    def path(s,pts,k=.12,flat=1.0):
        d=None
        for (p,r),(q,t) in zip(pts,pts[1:]): e=s.cap(p,q,r,t,flat); d=e if d is None else smin(d,e,k)
        return d
    def add(s,e,k): s.d=e if s.d is None else smin(s.d,e,k)
    def cut(s,e,k): s.d=smax(s.d,-e,k)
def mesh(f,n,col,smooth=.6):
    d=nd.gaussian_filter(f.d,smooth); p,t,_,_=marching_cubes(d,0); p=p*f.h+f.lo
    P,T=fs.simplify(p.astype(np.float32),t.astype(np.int32),target_count=n,agg=5)
    g=np.gradient(d); q=((P-f.lo)/f.h).T; N=np.stack([nd.map_coordinates(c,q,order=1,mode='nearest') for c in g],1); N/=np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-9)
    # sombra de dobra: quanto de vazio há em volta
    ao=np.zeros(len(P))
    for r,w in((.10,.25),(.22,.3),(.45,.45)):
        s=nd.map_coordinates(d,((P+N*r-f.lo)/f.h).T,order=1,mode='nearest'); ao+=w*np.clip(s/r,0,1)
    fn=np.cross(P[T[:,1]]-P[T[:,0]],P[T[:,2]]-P[T[:,0]]); 
    if (fn*N[T[:,0]]).sum()>0: T=T[:,::-1]
    C=col(P,N); C=np.concatenate([C*(.42+.58*ao[:,None]),np.ones((len(P),1))],1) if C.shape[1]==3 else np.concatenate([C[:,:3]*(.42+.58*ao[:,None]),C[:,3:]],1)
    print(len(p),'->',len(P),len(T)); return dict(v=np.round(P,3).ravel().tolist(),n=np.round(N,3).ravel().tolist(),c=np.round(C,3).ravel().tolist(),i=T.ravel().tolist())
ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
# relevo pintado: crista clara, vinco escuro (é o que tira a cara de plástico)
def relevo(f,P,k=.9):
    L=nd.gaussian_filter(f.d,1.2)-nd.gaussian_filter(f.d,4.0); q=((P-f.lo)/f.h).T
    return np.clip(1-nd.map_coordinates(L,q,order=1,mode='nearest')*-9.0*k,.55,1.45)
def topo(f,x,z,sobe):      # y da pele nesse x,z: a primeira de cima para baixo (sobe=False) ou de baixo para cima
    i=int(round((x-f.lo[0])/f.h)); k=int(round((z-f.lo[2])/f.h)); c=f.d[i,:,k]; j=np.where(c<0)[0]
    return None if len(j)==0 else f.lo[1]+f.h*(j[0] if sobe else j[-1])
def dente(base,ponta,r,meio,n=7,m=5):      # presa curva: raiz enterrada na gengiva
    base,ponta,meio=map(lambda q:np.array(q,float),(base,ponta,meio)); V=[];N=[];I=[]
    for i in range(m+1):
        t=i/m; c=(1-t)**2*base+2*t*(1-t)*meio+t*t*ponta; d=2*(1-t)*(meio-base)+2*t*(ponta-meio); d/=np.linalg.norm(d); x=np.cross(d,[0,0,1.]); x/=np.linalg.norm(x); y=np.cross(d,x)
        for j in range(n):
            a=2*np.pi*j/n; o=x*np.cos(a)+y*np.sin(a); V.append(c+o*r*(1-t)**.65*(1.02 if i else 1)); N.append(o)
    for i in range(m):
        for j in range(n):
            q=i*n+j; w=i*n+(j+1)%n; I+=[[q,q+n,w+n],[q,w+n,w]]
    T=np.linspace(0,1,m+1).repeat(n); C=np.stack([.80+.18*T,.70+.25*T,.48+.38*T,0*T],1); return np.array(V),np.array(N),C,np.array(I)
def junta(o,partes):
    v=np.array(o['v']).reshape(-1,3);n=np.array(o['n']).reshape(-1,3);c=np.array(o['c']).reshape(-1,4);i=np.array(o['i']).reshape(-1,3)
    for V,N,C,I in partes: i=np.concatenate([i,I+len(v)]); v=np.concatenate([v,V]); n=np.concatenate([n,N]); c=np.concatenate([c,C])
    return dict(v=np.round(v,3).ravel().tolist(),n=np.round(n,3).ravel().tolist(),c=np.round(c,3).ravel().tolist(),i=i.astype(int).ravel().tolist())
# ---------------- cabeça: focinho curto e alto, venta larga, cenho pesado, beiço que arreganha por cima da presa
OLHO=(1.36,1.42,2.40); N_OLHO=np.array([.70,.10,.70]); N_OLHO/=np.linalg.norm(N_OLHO)
f=F((-3.1,-1.7,-2.6),(3.1,3.5,6.9),.05)
f.add(f.ell((0,.45,.1),(1.50,1.40,1.80)),.1)                       # crânio
f.add(f.cap((0,-.05,-2.6),(0,.15,-.6),1.32,1.34),.5)                # pescoço
f.add(f.ell((1.12,-.02,.75),(.74,.95,1.15)),.40)                    # músculo da mordida
f.add(f.ell((1.36,.80,1.60),(.48,.44,.85),12),.25)                  # maçã do rosto
f.add(f.path([((0,.95,1.8),1.16),((0,.86,3.1),.92),((0,.84,4.3),.80),((0,.94,5.3),.80)],.3,.92),.45)   # focinho
f.add(f.path([((0,1.62,1.3),.52),((0,1.78,2.4),.44),((0,1.62,3.4),.36),((0,1.66,4.4),.36),((0,1.78,5.1),.40)],.25,.8),.25)  # lombo do focinho
f.add(f.ell((0,1.52,5.62),(.62,.50,.56)),.22)                       # venta: bola larga
f.add(f.ell((.66,1.36,5.34),(.46,.42,.58),-14),.16)                 # aba da venta
f.add(f.path([((.86,1.56,5.0),.15),((1.02,1.26,4.75),.16),((.98,.96,4.9),.13),((.80,.88,5.3),.12)],.10),.10)   # rolo em volta da venta
for i,z in enumerate((3.05,3.42,3.80,4.18)):                         # o focinho franze: dobras em V
    f.add(f.path([((0,1.98-.05*i,z+.18),.11),((.34,1.86-.05*i,z+.02),.13),((.68,1.55-.06*i,z-.06),.12),((.92,1.16-.04*i,z+.06),.07)],.08),.10)
f.add(f.path([((.30,1.92,3.25),.26),((.80,1.98,3.00),.33),((1.36,2.20,2.42),.38),((1.82,2.52,1.55),.33),((2.14,2.94,.55),.21),((2.28,3.20,-.10),.05)],.16),.16)   # cenho: cai para dentro
f.add(f.path([((.72,2.18,2.7),.13),((1.24,2.50,2.2),.17),((1.68,2.88,1.5),.13),((1.90,3.18,.95),.03)],.10),.12)   # segunda crista do cenho
f.add(f.path([((1.00,1.02,3.10),.13),((1.46,.98,2.66),.17),((1.80,1.18,2.0),.15),((1.92,1.48,1.5),.07)],.10),.12)   # bolsa debaixo do olho
f.add(f.path([((1.00,.72,3.25),.11),((1.48,.66,2.55),.15),((1.80,.84,1.7),.11)],.10),.12)
beico=[((0,.40,6.02),.20),((.42,.52,5.92),.22),((.80,.72,5.35),.23),((.94,.52,4.70),.25),((.98,.10,4.05),.28),((1.04,.02,3.40),.26),((1.16,.18,2.75),.23),((1.36,.10,2.10),.22),((1.52,-.28,1.45),.20)]
f.add(f.path(beico,.14),.16)                                         # beiço de cima: sobe na presa, cai atrás dela
f.add(f.path([((.96,.98,4.55),.10),((1.12,.62,3.9),.13),((1.18,.52,3.2),.11),((1.38,.52,2.5),.06)],.08),.10)    # sulco do riso
for i in range(4): f.add(f.path([((1.40,.80-.44*i,.55-.05*i),.20),((1.95,.92-.55*i,-.25-.10*i),.16),((2.42,1.04-.68*i,-1.15-.16*i),.03)],.08),.14)     # espinhos da bochecha
f.add(f.path([((0,2.05,1.7),.22),((0,2.40,1.15),.14),((0,2.70,.45),.03)],.1),.16)
f.add(f.path([((.42,2.00,1.0),.18),((.50,2.32,.4),.10),((.54,2.55,-.2),.03)],.1),.14)
o=np.array(OLHO); f.cut(f.ell(tuple(o+N_OLHO*.10),(.47,.41,.50)),.07)   # órbita
f.cut(f.path([((.62,1.42,5.86),.13),((.86,1.30,5.62),.17),((.98,1.18,5.30),.12)],.08),.06)    # buraco da venta, em vírgula, virado para o lado
f.cut(f.ell((0,.12,4.0),(.70,.44,2.0)),.10)                         # céu da boca
f.cut(f.ell((0,-1.05,3.9),(1.9,1.02,4.0),0),.08)                    # abre a boca
n=np.sin(f.z*7+np.sin(f.ax*9)*1.3)*np.sin(f.y*8+f.z*2)*.012; f.d=f.d+n
def hc(P,N):
    ax=np.abs(P[:,0]); y,z=P[:,1],P[:,2]; C=np.ones((len(P),4)); r=relevo(f,P); C[:,:3]*=r[:,None]
    boca=(N[:,1]<-.15)&(y<.60)&(z>1.0)&(ax<1.02-.06*(z-3).clip(0)); C[boca]=[.42,.09,.11,0]
    lab=np.min([np.linalg.norm(np.stack([ax-q[0][0],y-q[0][1],(z-q[0][2])*.5],1),axis=1) for q in beico],0); w=ss(.42,.12,lab)*(~boca); C[:,:3]*=1-w[:,None]*np.array([.42,.50,.46])
    w=ss(1.9,2.6,y)*ss(.7,1.2,ax); C[:,:3]=C[:,:3]*(1-w[:,None]*.45)
    w=ss(1.55,2.2,ax)*ss(.6,-.6,z); C[:,:3]=C[:,:3]*(1-w[:,None])+w[:,None]*np.array([1.15,1.9,1.4])*C[:,:3]     # ponta clara nos espinhos
    od=np.linalg.norm(np.stack([ax-OLHO[0],y-OLHO[1],z-OLHO[2]],1),axis=1); C[:,:3]*=(1-.55*ss(.86,.45,od))[:,None]          # olheira
    v=np.min([np.linalg.norm(np.stack([ax-q[0],y-q[1],z-q[2]],1),axis=1) for q in ((.62,1.42,5.86),(.86,1.30,5.62),(.98,1.18,5.30))],0); C[:,:3]*=(1-.80*ss(.26,.13,v))[:,None]
    return C
cab=mesh(f,9800,hc)
def arco(t):      # linha dos dentes, da frente ao fundo
    q=np.array([(.20,5.62),(.52,5.42),(.72,4.95),(.76,4.4),(.80,3.8),(.88,3.2),(.98,2.6),(1.08,2.1)]); u=np.linspace(0,1,len(q)); return np.interp(t,u,q[:,0]),np.interp(t,u,q[:,1])
D=[]
for i,(t,h,r) in enumerate([(.02,.34,.10),(.10,.42,.11),(.215,1.28,.21),(.33,.46,.12),(.42,.38,.11),(.50,.62,.14),(.59,.40,.11),(.67,.46,.12),(.75,.36,.11),(.83,.38,.11),(.91,.30,.10),(.98,.24,.09)]):
    x,z=arco(t); y=topo(f,x,z,True)
    for sg in (1,-1): D.append(dente((sg*x,y+.22,z),(sg*(x+(.10 if h>1 else .02)),y+.06-h,z-(.22 if h>1 else .06)),r,(sg*(x+(.10 if h>1 else .03)),y-h*.35,z+(.16 if h>1 else .05))))
out={'cabeca':junta(cab,D)}
# ---------------- mandíbula: queixo pesado com esporas
f=F((-2.1,-3.6,-1.6),(2.1,.8,6.5),.05)
f.add(f.path([((.78,-.40,-.5),.78),((.74,-.70,.8),.60),((.62,-1.02,2.2),.46),((.44,-1.28,3.7),.42),((0,-1.42,4.9),.50)],.3,.88),.4)
f.add(f.path([((0,-.85,.2),.80),((0,-1.30,2.2),.48),((0,-1.60,3.9),.42),((0,-1.62,4.9),.46)],.3,.8),.4)
bl=[((1.40,-.38,1.35),.18),((1.20,-.52,2.1),.20),((1.02,-.66,2.9),.21),((.96,-.80,3.7),.21),((.84,-.84,4.4),.22),((.50,-.90,5.05),.22),((0,-.92,5.32),.22)]
f.add(f.path(bl,.12),.16)
f.add(f.ell((0,-1.92,4.85),(.44,.42,.50)),.22)
for i in range(4): f.add(f.path([((.86-.06*i,-1.05-.16*i,1.2+.95*i),.19),((1.10-.10*i,-1.45-.17*i,.85+.95*i),.13),((1.22-.13*i,-1.90-.17*i,.35+.95*i),.03)],.08),.12)    # esporas
f.cut(f.path([((0,-.20,.2),.72),((0,-.62,2.0),.64),((0,-.82,3.6),.56),((0,-.92,4.6),.36)],.2),.10)
def jc(P,N):
    ax=np.abs(P[:,0]); y,z=P[:,1],P[:,2]; C=np.ones((len(P),4)); C[:,:3]*=relevo(f,P)[:,None]
    linha=-.28-.125*z; labio=np.interp(z,[q[0][2] for q in bl],[q[0][0] for q in bl]); inn=(N[:,1]>.05)&(ax<labio-.14)&(z>.2)&(z<4.95)&(y<linha+.12)&(y>linha-.75)      # gengiva só do lado de dentro do beiço; C[inn]=[.42,.09,.11,0]
    lab=np.min([np.linalg.norm(np.stack([ax-q[0][0],y-q[0][1],(z-q[0][2])*.5],1),axis=1) for q in bl],0); w=ss(.42,.12,lab)*(~inn); C[:,:3]*=1-w[:,None]*np.array([.42,.50,.46])
    low=ss(-.35,-.75,N[:,1])*ss(.75,.35,ax); alvo=np.array([1.15,3.4,2.6]); C[:,:3]*=1+(alvo-1)*low[:,None]*.8
    return C
man=mesh(f,4200,jc)
def arco2(t):
    q=np.array([(.18,5.12),(.50,4.88),(.70,4.45),(.78,3.8),(.82,3.2),(.90,2.6),(1.02,2.0)]); u=np.linspace(0,1,len(q)); return np.interp(t,u,q[:,0]),np.interp(t,u,q[:,1])
D=[]
for t,h,r in [(.03,.34,.10),(.13,.40,.11),(.25,1.02,.19),(.38,.42,.12),(.48,.50,.12),(.58,.40,.11),(.68,.44,.12),(.78,.34,.11),(.88,.32,.10),(.97,.24,.09)]:
    x,z=arco2(t); y=topo(f,x,z,False)
    for sg in (1,-1): D.append(dente((sg*x,y-.24,z),(sg*(x+.03),y-.04+h,z-(.16 if h>1 else .05)),r,(sg*(x+.05),y+h*.4,z+(.14 if h>1 else .05))))
out['mandibula']=junta(man,D)
# língua
f=F((-1.0,-2.2,-.4),(1.0,1.0,6.6),.05)
f.add(f.path([((0,-.40,.2),.46),((0,-.62,1.7),.50),((0,-.80,3.0),.48),((0,-.72,4.1),.40),((0,-.42,4.9),.27),((0,-.06,5.35),.08)],.3,.42),.3)
f.cut(f.path([((0,-.16,1.0),.09),((0,-.36,2.9),.08),((0,-.32,4.0),.06)],.1),.10)
out['lingua']=mesh(f,700,lambda P,N:np.tile([.72,.17,.21,0.],(len(P),1)))
# ---------------- pata (lado direito +x); origem no ombro
f=F((-1.6,-4.4,-3.6),(3.9,1.6,2.9),.055); f.ax=f.x
f.add(f.ell((0,0,0),(.95,1.15,1.45)),.1)
f.add(f.path([((.2,-.1,-.1),.95),((1.1,-.55,-.9),.66),((1.95,-.95,-1.75),.46)],.3),.4)          # coxa
f.add(f.ell((1.05,-.25,-.7),(.55,.60,.95)),.35)
f.add(f.path([((1.95,-.95,-1.75),.46),((2.15,-1.5,-.8),.44),((2.35,-2.1,.2),.27),((2.45,-2.35,.6),.30)],.2),.22)   # canela
f.add(f.ell((2.12,-1.55,-1.05),(.36,.42,.72)),.25)
f.add(f.ell((2.50,-2.45,.95),(.52,.30,.55)),.18)                      # palma
cl=[]
for i,(a,l) in enumerate(((-.75,.95),(-.25,1.12),(.25,1.12),(.75,.95),(3.0,.75))):
    d=np.array([np.sin(a),0,np.cos(a)]); o=np.array([2.5,-2.42,.95]); k=[o+d*.30,o+d*(.30+l*.45)+[0,.22,0],o+d*(.30+l*.85)+[0,-.02,0]]
    f.add(f.path([(k[0],.24),(k[1],.21),(k[2],.18)],.1),.10); f.add(f.ell(tuple(k[1]),(.23,.22,.23)),.06)
    cl.append([k[2].tolist(),(k[2]+d*.42+[0,.10,0]).tolist(),(k[2]+d*.78+[0,-.10,0]).tolist(),(k[2]+d*.92+[0,-.46,0]).tolist()])
f.d=f.d+np.sin(f.z*8+f.x*3)*np.sin(f.y*9)*.010
out['pata']=mesh(f,2300,lambda P,N:np.concatenate([np.tile([1.,1,1],(len(P),1))*(1-.18*ss(-1.2,-2.4,P[:,1]))[:,None],np.ones((len(P),1))],1)); out['garras']=cl
json.dump(out,open('/home/claude/tmpw/drg/dragao.json','w'))
