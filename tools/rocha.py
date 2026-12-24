import numpy as np, cv2
from scipy.spatial import cKDTree
N=512; rs=np.random.RandomState(4)
def ruido(b):   # ruído que emenda
    f=np.fft.fftfreq(N)*N; k=np.sqrt(f[:,None]**2+f[None]**2); k[0,0]=1
    s=np.fft.fft2(rs.randn(N,N))*np.where(k<1.5,0,k**-b); r=np.real(np.fft.ifft2(s)); return (r-r.mean())/r.std()
yy,xx=np.mgrid[0:N,0:N].astype(float)
wx,wy=ruido(1.9),ruido(1.9)
def lascas(n,warp,an=1.0,inc=1.0):
    p=rs.rand(n,2)*N; P=np.concatenate([p+[i*N,j*N] for i in(-1,0,1) for j in(-1,0,1)]); P2=P*[1,an]
    t=cKDTree(P2); q=np.stack([yy+wy*warp,xx+wx*warp],-1); d,i=t.query((q*[1,an]).reshape(-1,2),k=2)
    r=N/np.sqrt(n); off=rs.randn(n); g=rs.randn(n,2)*inc; j=i[:,0]; k=j%n
    dv=(q.reshape(-1,2)-P[j])/r
    h=(off[k]*.8+(dv*g[k]).sum(1)).reshape(N,N); e=(d[:,1]-d[:,0]).reshape(N,N)/r
    return h,e
h=np.zeros((N,N))
for n,a,w in((26,1.0,14),(110,.55,8),(520,.26,4),(2400,.12,2)):
    q,e=lascas(n,w); h+=a*q-a*.9*np.exp(-(e/.045)**2)*(rs.rand()>.0)
h+=.22*ruido(1.1)+.35*ruido(2.0)
F=np.fft.fft2(h); f=np.fft.fftfreq(N)*N; K=np.sqrt(f[:,None]**2+f[None]**2); h=np.real(np.fft.ifft2(F*(1-.72*np.exp(-(K/3.2)**2))))
h=(h-h.mean())/h.std(); r=np.clip(.52+.21*h,0,1)
o=cv2.imread('/home/claude/super-world/texturas/chao.png',-1); print('media velha',o[...,0].mean()/255,o[...,0].std()/255,'nova',r.mean(),r.std())
r=np.clip((r-r.mean())/r.std()*o[...,0].std()+o[...,0].mean(),0,255)
o[...,0]=r.astype(np.uint8); cv2.imwrite('/tmp/chao.png',o); cv2.imwrite('/tmp/c.png',np.tile(o[...,0],(1,2)))
