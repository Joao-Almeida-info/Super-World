# desenho da água que cai: R tufos (cabeça densa embaixo, cauda desfiada em cima), G fios finos, B vapor, A luz no relevo. Emenda nos quatro lados.
import numpy as np, cv2
rng=np.random.default_rng(7); W,H=256,512
def ruido(sx,sy,s):
    r=np.random.default_rng(s).standard_normal((H,W)).astype(np.float32)
    fy=np.fft.fftfreq(H)[:,None]; fx=np.fft.fftfreq(W)[None]
    g=np.exp(-2*np.pi**2*((fx*sx)**2+(fy*sy)**2)); q=np.real(np.fft.ifft2(np.fft.fft2(r)*g)); return ((q-q.mean())/q.std()).astype(np.float32)
fibra=ruido(1.0,26,1)*.6+ruido(2.4,40,2)*.6
D=np.zeros((H,W),np.float32)
yy,xx=np.mgrid[0:H,0:W].astype(np.float32)
wx=ruido(12,26,3)*3.2+ruido(4,9,4)*1.1; wy=ruido(9,14,5)*7
for i in range(120):
    w=rng.uniform(5,17); l=w*rng.uniform(5,10); cx,cy=rng.uniform(0,W),rng.uniform(0,H)
    dx=(xx+wx-cx+W/2)%W-W/2; dy=(yy+wy-cy+H*.75)%H-H*.75      # negativo = acima da cabeça
    u=np.clip(-dy/l,0,1); larg=w*(0.55+.75*u)                       # abre na cauda
    cab=np.where(dy>0,np.exp(-(dy/(w*.42))**2),(1-u)**1.25)
    lado=np.exp(-(dx/larg)**2*1.5)
    q=cab*lado*(1+fibra*(.12+.55*u))
    D=np.maximum(D,q*rng.uniform(.6,1.0))*1.0
D=np.clip(D,0,None); D=D+.30*np.clip(ruido(2.2,16,8)*.5+.2,0,1)+.07*ruido(1.0,2.2,9)
D=(D-np.percentile(D,2))/(np.percentile(D,98)-np.percentile(D,2)); D=np.clip(D,0,1)
rk=np.argsort(np.argsort(D.ravel())).reshape(H,W)/(W*H); D=.55*D+.45*rk
f=ruido(.8,9,11)+.7*ruido(1.6,22,12)+.5*ruido(.7,1.6,13); G=np.argsort(np.argsort(f.ravel())).reshape(H,W)/(W*H)
b=ruido(26,30,14)+.6*ruido(11,13,15)+.35*ruido(5,6,16)+.18*ruido(2,2.4,17); B=np.argsort(np.argsort(b.ravel())).reshape(H,W)/(W*H)
P=np.tile(D.astype(np.float32),(3,3)); h=cv2.GaussianBlur(P,(0,0),2.2)*.7+cv2.GaussianBlur(P,(0,0),6)*1.6
gx=cv2.Sobel(h,cv2.CV_32F,1,0)[H:2*H,W:2*W]; gy=cv2.Sobel(h,cv2.CV_32F,0,1)[H:2*H,W:2*W]
A=gx*1.0+gy*1.7; A=np.clip(.5+A/A.std()*.20,0,1)
im=np.stack([D,G,B,A],-1); np.save('/tmp/agua.npy',(im*255).astype(np.uint8)); (im*255).astype(np.uint8).tofile('/tmp/agua.raw')
cv2.imwrite('/tmp/dg/tex.jpg',np.hstack([(np.tile(im[...,i],(1,2))*255).astype(np.uint8) for i in range(4)]))
