# A batida da abertura, nossa: tambor e corda feitos por conta, com alguns golpes CC0 da pasta sounds/. 110 por minuto, 92 batidas.
# As marcas são as mesmas de scripts/abertura.gd: 16 some, 21 o clique, 28 o mapa, 56 o exército, 69 o corte, 76 o clique, 90 a última.
import numpy as np, subprocess, sys, os
S=44100; T=60/110; N=int(S*(92*T+3)); R=os.path.join(os.path.dirname(__file__),'..','..')
L=np.zeros(N); D=np.zeros(N); rng=np.random.default_rng(7)
def le(n):
    b=subprocess.run(['ffmpeg','-v','error','-i',f'{R}/sounds/{n}','-f','f32le','-ac','1','-ar',str(S),'-'],capture_output=True).stdout
    return np.frombuffer(b,'<f4').astype(float)
def tom(x,k): return np.interp(np.arange(0,len(x),k),np.arange(len(x)),x)
def poe(x,b,v=1.0,pan=0.0):
    i=int(b*T*S); 
    if i>=N or i<0: return
    x=x[:N-i]; L[i:i+len(x)]+=x*v*(1-max(pan,0)); D[i:i+len(x)]+=x*v*(1+min(pan,0))
def taiko(f=62,d=0.9,at=1.0):
    t=np.arange(int(S*d))/S; fq=f*(1+1.3*np.exp(-t*38)); ph=2*np.pi*np.cumsum(fq)/S
    pele=rng.normal(size=len(t))*np.exp(-t*70)*0.5; pele=np.convolve(pele,np.ones(9)/9,'same')*2
    return np.tanh((np.sin(ph)*np.exp(-t*5.2)+0.35*np.sin(ph*1.59)*np.exp(-t*11)+pele)*1.7*at)
def corda(f,d=1.2,br=0.5,abaf=0.996,sujo=0.0):
    n=int(S*d); p=int(round(S/f)); b=rng.uniform(-1,1,p); 
    for _ in range(int((1-br)*5)): b=(b+np.roll(b,1))/2
    y=np.zeros(n); y[:p]=b
    for i in range(p,n,p):      # um período por vez
        a=y[i-p:i]; c=np.concatenate([[y[i-p-1] if i-p-1>=0 else 0],a[:-1]]); m=min(p,n-i); y[i:i+m]=(abaf*0.5*(a+c))[:m]
    y*=np.minimum(1,np.linspace(8,0,n))
    if sujo>0:
        y=np.tanh(y*(1+sujo*9)); k=np.hanning(13); y=np.convolve(y,k/k.sum(),'same')
    return y
G=lambda m:440*2**((m-69)/12)
TK,TM,TA=taiko(56,1.1),taiko(84,0.6),taiko(128,0.35)
pau=tom(le('pau_1.ogg'),1.1); pau2=tom(le('pau_2.ogg'),0.8); ped=tom(le('pedrao_1.ogg'),0.75)
def ferro(d=1.6):
    t=np.arange(int(S*d))/S; return sum(np.sin(2*np.pi*f*t+f)*np.exp(-t*q) for f,q in [(1730,3.0),(2611,4.0),(3903,6.0),(5177,9.0)])*0.25
def chiado(d=0.07):
    x=rng.normal(size=int(S*d)); x=np.diff(x,prepend=0); return x*np.exp(-np.linspace(0,7,len(x)))*0.35
def prato(d=2.2):
    x=rng.normal(size=int(S*d)); x=np.diff(x,prepend=0); return x*np.exp(-np.linspace(0,6,len(x)))*0.30
def sobe(d):
    n=int(S*d); x=np.convolve(rng.normal(size=n),np.ones(24)/24,'same')*3; return x*np.linspace(0,1,n)**2.5
def forca(m,b,d,v=0.30):      # acorde de força, sujo, dobrado nos dois lados
    for k,pn in [(0,-0.55),(1,0.55)]:
        y=sum(corda(G(m+q)*(1+0.0016*(k*2-1)),d*T+0.05,0.7,0.9985,1.0) for q in (0,7,12)); y=np.tanh(y*1.3); y[-900:]*=np.linspace(1,0,900); poe(y,b,v,pn)
def viola(m,b,v=0.30,d=1.1,pn=0.2):
    poe(corda(G(m),d,1.0,0.997)+0.6*corda(G(m+12)*1.002,d,1.0,0.996),b,v,pn)
ESC=[57,60,62,64,67,69,72,74,76]
# 0 a 21: quase nada, e cada vez mais perto
for b in range(0,15,2): poe(TK,b,0.45+0.03*b); 
for b in [3.5,7.5,10.5,11.5,13.5,14.0,14.5]: poe(TM,b,0.35)
for b,m in [(1,57),(3,64),(5,57),(7,62),(9,57),(11,60),(13,57)]: viola(m,b,0.22,2.0)
n=np.arange(int(S*15*T))/S; poe(np.sin(2*np.pi*55*n)*np.linspace(0,1,len(n))**1.5*0.22,0)
poe(sobe(3*T),13,0.5)
# 16 some: silêncio; só um fio de corda
viola(69,18,0.16,2.5); 
def grosso(b0,b1,acordes,cheio=True):
    for b in np.arange(b0,b1,1.0):
        q=int(b-b0)
        poe(TK,b,0.85 if q%2==0 else 0.62); poe(chiado(),b+0.5,0.5,0.3); poe(chiado(),b,0.3,-0.3)
        if q%2==1: poe(pau2,b,0.55,0.15); poe(TM,b,0.5)
        if cheio:
            poe(TM,b+0.75,0.38,-0.2)
            if q%4==3: poe(TA,b+0.25,0.5,0.3); poe(TA,b+0.5,0.55,0.0); poe(TM,b+0.75,0.6,-0.3)
        m=acordes[(q//2)%len(acordes)]
        if q%2==0: forca(m,b,1.45); forca(m,b+1.5,0.45,0.24)
# 21 o clique: entra tudo
poe(ferro(2.5),21,0.5); poe(ped,21,0.9); poe(prato(),21,0.8)
grosso(21,28,[45,41,43,40])
# 28 o mapa: a passada é o tambor; a viola conta a viagem
MEL=[69,72,74,76, 74,72,69,67, 69,72,76,79, 76,74,72,74]
for b in range(28,56):
    q=b-28; poe(TK,b,0.55 if q%2==0 else 0.40); poe(pau,b+0.5,0.20,0.35 if q%2 else -0.35)
    if q%8>=6: poe(TA,b+0.5,0.28,0.3); poe(TA,b+0.75,0.32,-0.3)
    base=[45,41,48,43][(q//4)%4]
    for j,p in enumerate([0,7,12,7]): viola(base+12+p,b+j*0.25,0.13 if j else 0.18,0.7,-0.25)
    if q>=4: viola(MEL[(q-4)%16]+(12 if q>=20 else 0) *0,b,0.27,1.4,0.25)
    if q>=12 and q%4==0: forca(base,b,3.8,0.10+0.006*(q-12))
poe(sobe(4*T),52,0.6)
# 56 o exército: mais pesado e mais rápido
poe(ped,56,0.9); poe(prato(),56,0.6)
for b in np.arange(56,69,0.5):
    k=(b-56)/13; poe(TK,b,0.45+0.35*k if b%1==0 else 0.25+0.35*k)
    if k>0.45: poe(TM,b+0.25,0.20+0.40*k,0.25)
for b in range(56,68,2): forca([45,45,46,45,48,46][(b-56)//2],b,1.9,0.20+0.012*(b-56))
poe(sobe(3*T),66,0.9)
# 69 o corte: um risco, e silêncio até a bainha fechar
poe(ferro(3.5),69,0.35)
# 76: tudo se abre
poe(ferro(2.5),76,0.5); poe(ped,76,1.1); poe(prato(3.0),76,1.0); poe(TK,76,1.1)
grosso(76,88,[45,41,48,43])
for j,m in enumerate([81,79,76,79,81,84,83,79,76,79,81,86]): viola(m,76+j,0.30,1.6,0.3)
for b in np.arange(88,90,0.25): poe(TM,b,0.35+0.25*(b-88),0.3*(-1)**int(b*4))
poe(TK,90,1.2); poe(ped,90,1.1); poe(prato(3.5),90,1.0); forca(45,90,3.0,0.40); viola(69,90,0.35,3.0)
# sala: um eco curto
def sala(x):
    y=x.copy()
    for d,g in [(0.031,0.22),(0.047,0.18),(0.083,0.13),(0.131,0.09),(0.211,0.06)]:
        k=int(d*S); y[k:]+=x[:-k]*g
    return y
E_=np.stack([sala(L),sala(D)],1); E_=np.tanh(E_*0.95/np.percentile(np.abs(E_),99.7)*0.9)
E_[-S:]*=np.linspace(1,0,S)[:,None]
p=subprocess.run(['ffmpeg','-v','error','-y','-f','f32le','-ar',str(S),'-ac','2','-i','-','-c:a','libvorbis','-q:a','5',f'{R}/music/abertura2.ogg'],input=(E_*0.89).astype('<f4').tobytes())
print(len(E_)/S, np.abs(E_).max(), [round(float(np.sqrt((E_[int(b*T*S):int((b+4)*T*S)]**2).mean())),3) for b in range(0,92,4)])
