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
# ---------------- cabeça
f=F((-2.6,-1.6,-2.6),(2.6,2.7,7.7),.052)
f.add(f.ell((0,.35,.2),(1.42,1.30,1.75)),.1)                       # crânio
f.add(f.cap((0,-.05,-2.6),(0,.15,-.6),1.32,1.30),.5)                # pescoço
f.add(f.ell((.95,-.10,.9),(.62,.88,1.15)),.45)                      # bochecha
f.add(f.path([((0,.72,1.6),1.10),((0,.70,3.2),.86),((0,.66,4.8),.78),((0,.72,6.2),.74)],.3,.80),.5)   # focinho
f.add(f.path([((.30,1.25,2.6),.26),((.24,1.22,3.8),.24),((.28,1.22,5.0),.25),((.42,1.30,5.9),.28)],.2),.30)  # quina do focinho
f.add(f.ell((.50,1.18,6.25),(.44,.40,.52)),.18)                     # narina
f.add(f.ell((0,.92,6.75),(.55,.36,.42)),.22)
f.add(f.path([((.62,1.50,3.15),.20),((1.08,1.72,2.55),.30),((1.45,1.72,1.7),.32),((1.62,1.86,.8),.24),((1.72,2.10,.1),.12)],.12),.16)   # sobrancelha
f.add(f.path([((.80,.72,3.0),.15),((1.22,.62,2.3),.20),((1.48,.72,1.5),.16)],.12),.16)   # pálpebra de baixo
f.add(f.path([((.55,.30,6.9),.17),((.86,.34,6.1),.20),((.80,.18,5.2),.20),((.92,.20,4.3),.20),((.94,.02,3.4),.21),((1.12,.05,2.5),.22),((1.30,-.30,1.6),.20)],.12),.14)  # lábio com onda
f.add(f.path([((0,.18,6.95),.22),((.55,.30,6.9),.17)],.12),.14)
for z in (3.35,3.95,4.55,5.15):                                     # rugas do focinho
    f.add(f.path([((.35,1.18,z+.15),.07),((.66,.98,z),.085),((.86,.66,z-.22),.05)],.05),.07)
for i in range(3): f.add(f.path([((1.30,.35-.42*i,.9-.1*i),.10),((1.62,.30-.45*i,.1-.2*i),.12),((1.72,.34-.5*i,-.9-.2*i),.04)],.05),.10)  # nervuras atrás do queixo
f.cut(f.ell((1.20,1.14,2.36),(.40,.36,.52)),.10)                    # órbita
f.cut(f.ell((.62,1.32,6.68),(.17,.15,.26)),.07)                     # buraco da narina
f.cut(f.ell((0,-.05,4.6),(.62,.46,2.5)),.12)                        # céu da boca
f.cut(f.ell((0,-1.0,4.0),(1.7,.98,4.2),0),.10)                      # abre a boca
n=np.sin(f.z*7+np.sin(f.ax*9)*1.3)*np.sin(f.y*8+f.z*2)*.012; f.d=f.d+n
def hc(P,N):
    ax=np.abs(P[:,0]); y,z=P[:,1],P[:,2]
    hide=np.array([1.,1,1]); C=np.tile(np.append(hide,1.),(len(P),1))    # rgb é fator da cor da pele; alfa 1 = pele
    inn=(ax<.72)&(y<.42)&(z>1.2)&(N[:,1]<.2); C[inn]=[.62,.16,.17,.0]
    lip=(y<.42)&(ax>=.60)&(z>1.8); C[lip,:3]*=np.array([.86,.72,.66])
    b=ss(1.4,1.9,y)*ss(.4,.9,ax); C[:,:3]*=(1-.22*b)[:,None]
    C[:,:3]*=(1+.10*np.sin(z*5)*np.sin(ax*7))[:,None]
    nh=((ax-.62)**2+(y-1.32)**2+(z-6.62)**2)<.05; C[nh,:3]*=.35
    return C
out={'cabeca':mesh(f,8600,hc)}
# ---------------- mandíbula
f=F((-1.9,-3.2,-1.6),(1.9,.6,7.1),.05)
f.add(f.path([((.62,-.35,-.6),.70),((.60,-.72,.8),.52),((.46,-1.18,2.6),.40),((.34,-1.50,4.4),.36),((0,-1.62,5.9),.42)],.3,.85),.4)
f.add(f.path([((0,-.75,.2),.72),((0,-1.42,2.6),.42),((0,-1.72,4.6),.36),((0,-1.72,5.9),.40)],.3,.8),.4)
f.add(f.path([((1.20,-.35,1.2),.16),((1.00,-.62,2.4),.17),((.82,-.98,3.6),.17),((.74,-1.18,4.8),.17),((.50,-1.28,5.9),.18),((0,-1.32,6.32),.19)],.12),.16)
f.add(f.ell((0,-1.98,5.5),(.38,.34,.55)),.2)
f.cut(f.path([((0,-.10,.2),.62),((0,-.72,2.4),.52),((0,-1.18,4.4),.42),((0,-1.36,5.5),.26)],.2),.10)
def jc(P,N):
    ax=np.abs(P[:,0]); C=np.tile([1.,1,1,1],(len(P),1)); line=-.30-.23*P[:,2]
    inn=(N[:,1]>.0)&(ax<.86)&(P[:,2]>.0)&(P[:,1]<line+.50); C[inn]=[.62,.16,.17,0]
    low=(N[:,1]<-.25); C[low]=[.98,.84,.58,0.02]
    return C
out['mandibula']=mesh(f,3200,jc)
# língua
f=F((-.9,-2.4,-.4),(.9,.6,7.2),.05)
f.add(f.path([((0,-.35,.2),.42),((0,-.62,1.8),.44),((0,-.98,3.4),.42),((0,-1.02,4.8),.36),((0,-.72,5.9),.24),((0,-.42,6.5),.07)],.3,.42),.3)
f.cut(f.path([((0,-.10,1.0),.09),((0,-.62,3.2),.08),((0,-.72,4.8),.06)],.1),.10)
out['lingua']=mesh(f,600,lambda P,N:np.tile([.95,.36,.40,0.],(len(P),1)))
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
