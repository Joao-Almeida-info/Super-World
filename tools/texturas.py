# texturas que emendam, uma por canal. Tudo gerado aqui, nada de foto de ninguém.
import numpy as np, cv2, sys
from scipy import ndimage as nd
N=512; R=np.random.default_rng(8); OUT='/home/claude/super-world/texturas/'
def noise(p,s=0,n=N,py=None):
    q=np.random.default_rng(s); py=py or p; g=q.random((py,p)).astype(np.float32); g=np.pad(g,3,mode='wrap'); sx=n/p; sy=n/py
    M=np.float32([[sx,0,-3*sx+sx/2-.5],[0,sy,-3*sy+sy/2-.5]]); return cv2.warpAffine(g,M,(n,n),flags=cv2.INTER_CUBIC)
def fbm(p,o=5,s=0,py=None,k=.5):
    a=1;t=0;r=0
    for i in range(o): r=r+a*noise(p*2**i,s+i*7,py=(py*2**i if py else None)); t+=a; a*=k
    return r/t
def nrm(a,lo=2,hi=98): l,h=np.percentile(a,[lo,hi]); return np.clip((a-l)/(h-l),0,1)
def wor(p,s,jit=1.,py=None,warp=0):
    py=py or p; q=np.random.default_rng(s); P=.5+(q.random((py,p,2))-.5)*jit; I=q.random((py,p)); y,x=np.mgrid[0:N,0:N]/N; 
    if warp: x=x+(fbm(6,4,s+50)-.5)*warp; y=y+(fbm(6,4,s+90)-.5)*warp
    x=x*p; y=y*py; X=np.floor(x).astype(int);Y=np.floor(y).astype(int); a=np.full((N,N),9.);b=a.copy();c=np.zeros((N,N))
    for i in(-1,0,1):
        for j in(-1,0,1):
            yy=(Y+j)%py;xx=(X+i)%p; d=np.hypot(X+i+P[yy,xx,0]-x,Y+j+P[yy,xx,1]-y); m=d<a; b=np.where(m,a,np.minimum(b,d)); c=np.where(m,I[yy,xx],c); a=np.minimum(a,d)
    return a,b,c
def wrapline(img,p,q,c,w):
    for ox in(-N,0,N):
        for oy in(-N,0,N):
            a=(int((p[0]+ox)*8),int((p[1]+oy)*8)); b=(int((q[0]+ox)*8),int((q[1]+oy)*8))
            if max(a[0],b[0])<0 or min(a[0],b[0])>N*8 or max(a[1],b[1])<0 or min(a[1],b[1])>N*8: continue
            cv2.line(img,a,b,c,w,cv2.LINE_AA,3)
# --- grama vista de cima: milhares de folhas, as de cima mais claras
g=np.full((N,N),.20,np.float32); clump=fbm(7,4,3)
for L in range(5200):
    x,y=R.random(2)*N; t=L/5200; a=R.random()*6.283; l=R.uniform(9,26); d=np.array([np.cos(a),np.sin(a)])*l; v=.16+.62*t*R.uniform(.6,1.2)*(0.55+.9*clump[int(y),int(x)])
    m=np.array([x,y])+d*.55+R.normal(0,2,2); wrapline(g,(x,y),m,float(v*.72),2 if L%3 else 3); wrapline(g,m,np.array([x,y])+d,float(v*1.1),1 if L%2 else 2)
grass=nrm(g*.85+.15*nd.gaussian_filter(g,6,mode="wrap"))
# --- terra e areia
a,b,c=wor(26,4); peb=np.clip((.30-a)*6,0,1)*(c>.72)
dirt=nrm(fbm(8,6,11)*.8+fbm(40,3,12)*.35); dirt=np.clip(dirt*.75+peb*(.35+.5*c)*.6,0,1)
# --- rocha
r1=np.abs(fbm(5,6,21)-.5)*2; a,b,c=wor(7,22,warp=.16); cr=np.clip((b-a)*5,0,1)
a2,b2,_=wor(17,23,warp=.10); cr2=np.clip((b2-a2)*4,0,1)
rock=nrm(fbm(7,6,24)*.55+(1-r1)*.35+.18*c); rock=np.clip(rock*(.45+.55*cr)*(.75+.25*cr2),0,1)
macro=nrm(fbm(4,4,31))
def save(n,ch):
    im=np.dstack([np.clip(c,0,1)*255 for c in ch]).astype(np.uint8)
    cv2.imwrite(OUT+n,cv2.cvtColor(im,cv2.COLOR_RGBA2BGRA) if im.shape[2]==4 else im[...,::-1])
# --- reboco: massa espalhada, mancha de chuva, trinca fina
tr=fbm(5,5,41); st=fbm(9,4,42,py=3); a,b,_=wor(4,43,warp=.30); crk=np.clip((b-a)*26,0,1)
pl=.72+.30*(tr-.5)+.22*(fbm(48,3,44)-.5)+.20*(st-.5); pl=pl*(1-.35*(1-crk)*(fbm(5,3,45)>.55))
# --- tábua: 5 tábuas em pé, veio, nó, fresta e prego
u=np.tile(np.arange(N)/N*5,(N,1)); k=np.floor(u).astype(int); f=u-k; wd=np.zeros((N,N),np.float32); yy=np.mgrid[0:N,0:N][0]/N
for i in range(5):
    v=fbm(16,4,60+i,py=2); w=fbm(5,4,70+i,py=3); gr=.5+.5*np.sin((f*9+w*7+v*2)*6.283*.55); q=.42+.30*v+.24*gr+.20*(R.random()-.5)
    ky=R.random(); kx=.3+.4*R.random(); dd=np.hypot((f-kx)*1.0,(((yy-ky+.5)%1)-.5)*5.5); q=q*(1-.55*np.exp(-(dd/.13)**2)); wd=np.where(k==i,q,wd)
gap=np.minimum(f,1-f); wd=wd*np.clip(gap*22,.12,1); 
for i in range(5):
    for y0 in(.06,.56): d=np.hypot((u-i-.5),(yy-y0)*5); wd=np.where(d<.05,.18,wd)
# --- telha: fileiras de canal, cada uma cobre a de baixo
rows,cols=6,8; V=np.mgrid[0:N,0:N][0]/N*rows; ro=np.floor(V).astype(int); fv=V-ro; U=np.mgrid[0:N,0:N][1]/N*cols+.5*(ro%2); co=np.floor(U).astype(int)%cols; fu=U-np.floor(U)
I=R.random((rows,cols)); cur=np.sin(fu*np.pi)**.7; lip=np.clip((1-fv)*9,0,1); edge=np.clip(fv*5,0,1)
end=np.clip((fv-(.80+.14*cur))*14,0,1); tl=(.30+.52*cur)*(.70+.42*I[ro,co])*(.62+.38*edge)+.10*(fbm(20,4,81)-.5); tl=tl*(1-.72*end)*np.clip(np.minimum(fu,1-fu)*11,.25,1)
# --- pedra assentada
a,b,c=wor(7,91,jit=.62,warp=.05); mo=np.clip((b-a-.05)*7,0,1); dome=np.clip(1-a*.75,0,1); sn=(.50+.42*c)*(.55+.55*dome)*(.80+.40*(fbm(14,5,92)-.3)); sn=sn*mo+(1-mo)*(.20+.10*fbm(40,3,93))
import os; os.makedirs(OUT,exist_ok=True)
save('chao.png',[grass,dirt,rock,macro]); save('obra.png',[np.clip(pl,0,1),np.clip(wd,0,1),np.clip(tl,0,1),np.clip(sn,0,1)])
# ---------------- folhas com recorte: 4 quadros de 512 -> 1024
A=np.zeros((1024,1024,4),np.float32)
def leaf(img,al,c,ang,l,w,v,vein=True):
    t=np.linspace(0,1,9); x=t*l; y=w*np.sin(np.pi*t**.8)*(1-t*.15); P=np.concatenate([np.stack([x,y],1),np.stack([x,-y],1)[::-1]]); ca,sa=np.cos(ang),np.sin(ang); M=np.array([[ca,-sa],[sa,ca]]); Q=(P@M.T+c); q=(Q*16).astype(np.int32)
    cv2.fillPoly(al,[q],1.0,cv2.LINE_AA,4); cv2.fillPoly(img,[q],float(v),cv2.LINE_AA,4)
    H=(np.concatenate([np.stack([x,y],1),np.stack([x[::-1],0*x],1)])@M.T+c); cv2.fillPoly(img,[(H*16).astype(np.int32)],float(v*1.16),cv2.LINE_AA,4)
    if vein: cv2.line(img,tuple((np.array(c)*16).astype(int).tolist()),tuple(((np.array([l*.92,0])@M.T+c)*16).astype(int).tolist()),float(v*.70),1,cv2.LINE_AA,4)
def quad(i): return np.zeros((512,512),np.float32),np.zeros((512,512),np.float32)
def put(i,img,al): y,x=(i//2)*512,(i%2)*512; A[y:y+512,x:x+512,0]=img; A[y:y+512,x:x+512,3]=al
# 0 galho de folha larga
img,al=quad(0); tw=[]
for b in range(15):
    a=R.random()*6.283; r0=R.uniform(0,50); L=R.uniform(110,215); p0=np.array([256,256])+r0*np.array([np.cos(a),np.sin(a)]); tw.append((p0,a,L))
for d in range(3):
    for p0,a,L in tw:
        for s in np.linspace(.12,1,13):
            for sd in(-1,1):
                c=p0+np.array([np.cos(a),np.sin(a)])*L*s+R.normal(0,7,2); leaf(img,al,c,a+sd*R.uniform(.5,1.15),R.uniform(26,42),R.uniform(7,11),np.clip(.34+.17*d+.20*R.random()+.12*s,0,1))
put(0,img,al)
# 1 agulhas de pinheiro
img,al=quad(1)
for d in range(3):
    for b in range(34):
        a=R.random()*6.283; r=R.random()**.6*170; c=np.array([256,256])+r*np.array([np.cos(a),np.sin(a)])
        for q in range(26):
            an=R.random()*6.283; l=R.uniform(26,56); e=c+l*np.array([np.cos(an),np.sin(an)]); v=.30+.20*d+.22*R.random()
            cv2.line(al,tuple((c*16).astype(int).tolist()),tuple((e*16).astype(int).tolist()),1.0,2,cv2.LINE_AA,4); cv2.line(img,tuple((c*16).astype(int).tolist()),tuple((e*16).astype(int).tolist()),float(v),2,cv2.LINE_AA,4)
put(1,img,al)
# 2 touceira de capim, raiz embaixo
img,al=quad(2)
for q in range(150):
    t=q/150; x=256+R.normal(0,78); h=R.uniform(210,470)*(1-.35*abs(x-256)/200); bend=R.normal(0,70)+(x-256)*.45; w=R.uniform(4.5,8.5); s=np.linspace(0,1,12); X=x+bend*s**2; Y=511-h*s*(1-.10*s*abs(bend)/90); W=w*(1-s**1.7)
    P=np.concatenate([np.stack([X-W,Y],1),np.stack([X+W,Y],1)[::-1]]); v=.28+.50*t+.16*R.random(); cv2.fillPoly(al,[(P*16).astype(np.int32)],1.,cv2.LINE_AA,4); cv2.fillPoly(img,[(P*16).astype(np.int32)],float(v),cv2.LINE_AA,4)
    H=np.concatenate([np.stack([X,Y],1),np.stack([X+W,Y],1)[::-1]]); cv2.fillPoly(img,[(H*16).astype(np.int32)],float(v*.80),cv2.LINE_AA,4)
img*=np.linspace(1.12,.42,512)[:,None]; put(2,img,al)
# 3 flor de cerejeira
img,al=quad(3)
for d in range(3):
    for b in range(100):
        a=R.random()*6.283; r=R.random()**.55*205; c=np.array([256,256])+r*np.array([np.cos(a),np.sin(a)]); o=R.random()*6.283; z=R.uniform(15,25); v=.60+.12*d+.18*R.random()
        for p in range(5): leaf(img,al,c,o+p*1.2566,z,z*.36,v,False)
        cv2.circle(img,tuple(c.astype(int).tolist()),3,.45,-1,cv2.LINE_AA)
put(3,img,al)
# cor sangra para fora do recorte
c=A[...,0]*A[...,3]; o=A[...,0].copy(); m=A[...,3]>.02
for s in(2,6,18,50):
    f=cv2.GaussianBlur(c,(0,0),s)/np.maximum(cv2.GaussianBlur(A[...,3],(0,0),s),1e-4); o=np.where(m,o,f); m=m|(cv2.GaussianBlur(A[...,3],(0,0),s)>.02)
x=(np.clip(o,0,1)*255).astype(np.uint8); cv2.imwrite(OUT+'folhas.png',np.dstack([x,x,x,(A[...,3]*255).astype(np.uint8)]))
v=lambda q:(np.clip(q,0,1)*255).astype(np.uint8)
cv2.imwrite('ver.jpg',np.vstack([np.hstack([v(q) for q in(grass,dirt,rock,macro)]),np.hstack([v(q) for q in(pl,wd,tl,sn)]),np.hstack([v(A[j*512:j*512+512,i*512:i*512+512,0]*A[j*512:j*512+512,i*512:i*512+512,3]+.1) for j in(0,1) for i in(0,1)])]))
