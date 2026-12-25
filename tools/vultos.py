# junta as fotos das árvores numa tira, com a cor vazando para fora do recorte
import cv2, numpy as np, sys
T=sys.argv[1]; L=[]
for k in range(5):
    i=cv2.imread(f'{T}/vulto{k}.png',-1).astype(np.float32); a=i[...,3:]/255; p=i[...,:3]*a
    for _ in range(3): a=cv2.resize(a,None,fx=.5,fy=.5,interpolation=cv2.INTER_AREA)[...,None]; p=cv2.resize(p,None,fx=.5,fy=.5,interpolation=cv2.INTER_AREA)
    c=p.copy(); w=a[...,0].copy(); rgb=np.where(a>.02,p/np.maximum(a,1e-3),0); ok=w>.3
    for s in (1.5,3,6,12,30):
        q=cv2.GaussianBlur(p*(a>.3),(0,0),s); ww=cv2.GaussianBlur(w*(w>.3),(0,0),s); f=q/np.maximum(ww,1e-5)[...,None]; m=(~ok)&(ww>.01); rgb[m]=f[m]; ok|=m
    al=np.clip(a[...,0]*1.25,0,1)*255; al[:2]=0; al[:,:2]=0; al[:,-2:]=0
    L.append(np.dstack([np.clip(rgb,0,255),al]))
o=np.hstack(L).astype(np.uint8); cv2.imwrite(sys.argv[2],o); print(o.shape)
b=o[...,3:]/255; cv2.imwrite(T+'/vs.png',cv2.resize((o[...,:3]*b+(1-b)*np.array([150,80,60])).astype(np.uint8),None,fx=2.4,fy=2.4))
