# junta as chapas: cor com recorte, fundo que corre, e o mapa (R distancia, G vento, B agua)
import numpy as np, cv2, os
P='/home/claude/placas/'; O='/home/claude/super-world/filmes/'
le=lambda n,c: cv2.imread(P+n+'_'+c+'.png')[:,:,:3]
W=1600
def dist(n,c):
    im=le(n,c).astype(np.float32); reg=im[716,:,2]; v=np.interp(im[:,:,2],np.maximum.accumulate(reg)+np.arange(W)*1e-5,(np.arange(W)+.5)/W)     # a tira de baixo diz quanto vale cada tom
    v=np.round(v*255); f=np.interp(im[:,:,1],np.maximum.accumulate(reg)+np.arange(W)*1e-5,(np.arange(W)+.5)/W)
    z=2.0**((v+f)/255.0*16.0)/4.0; z[708:]=z[707]; return z
def salva(n,im,q): 
    cv2.imwrite('/tmp/x.webp',im,[cv2.IMWRITE_WEBP_QUALITY,q]); os.replace('/tmp/x.webp',O+n+'.foto'); print(n,im.shape,os.path.getsize(O+n+'.foto')//1024,'KB')
H,W=720,1600; T=np.tan(np.radians(31)); yy,xx=np.mgrid[0:H,0:W].astype(np.float32); vy=(0.5-(yy+.5)/H)*2*T; 
pitch={'lagoa':0.01313,'bambuzal':0.041681,'temploa':0.117096,'susuki':-0.023995,'nuvens':-0.082176}
alt={'lagoa':1.5,'bambuzal':1.8,'temploa':1.7,'susuki':1.5}
for n in ['lagoa','bambuzal','temploa','susuki','nuvens']:
    cor=le(n,'cor'); d=dist(n,'dist'); d2=dist(n,'dist2')
    if n=='nuvens':
        heroi=((d<9)&(d2>30)).astype(np.uint8)
        # o fundo sem ele, e ele com a borda macia
        fundo=le(n,'cor2'); dif=np.abs(cor.astype(int)-fundo).max(2)
        a=cv2.dilate(heroi,np.ones((5,5),np.uint8)); a=(a>0)&(dif>10)|(heroi>0); a=cv2.GaussianBlur(a.astype(np.float32),(0,0),0.8); a=np.clip((a-0.25)/0.6,0,1)
        # a capa e uma folha separada: o corpo vem da mesma foto sem ela, e nao mexe quando ela mexe
        sem=le('sem/'+n,'cor'); capa=(np.abs(cor.astype(int)-sem).max(2)>5).astype(np.uint8)
        ys,xs=np.where(capa>0); x0,x1,y0,y1=xs.min(),xs.max(),ys.min(),ys.max(); print('capa',x0,x1,y0,y1)
        baixo=(yy>y0+(y1-y0)*.22); ch=cv2.morphologyEx(capa,cv2.MORPH_CLOSE,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(41,41))); capa=np.where(baixo,ch,cv2.morphologyEx(capa,cv2.MORPH_CLOSE,np.ones((3,3),np.uint8))).astype(np.uint8)
        capa&=((np.abs(cor.astype(int)-fundo).max(2)>8)|(cv2.erode(capa,np.ones((7,7)))>0)).astype(np.uint8)
        pano=cor.copy(); r=pano[:,:,2].astype(int)-pano[:,:,1]; furo=((r<25)&(capa>0)&(yy>y0+(y1-y0)*.35)&(yy<y0+(y1-y0)*.60)&(xx>x0+(x1-x0)*.35)&(xx<x0+(x1-x0)*.65)).astype(np.uint8)*255
        pano=cv2.inpaint(pano,cv2.dilate(furo,np.ones((3,3),np.uint8)),4,cv2.INPAINT_TELEA)
        ca=np.clip((cv2.GaussianBlur(capa.astype(np.float32),(0,0),0.8)-0.25)/0.6,0,1)
        solo=cv2.dilate(capa,np.ones((9,9)))-capa; w=cv2.blur(capa.astype(np.float32),(9,9)); bl=np.stack([cv2.blur(pano[:,:,k]*capa.astype(np.float32),(9,9))/np.maximum(w,1e-3) for k in range(3)],2); pano[solo>0]=np.clip(bl[solo>0],0,255); pano[(ca<.02)&(solo==0)]=0
        salva(n+'_c',np.dstack([pano,(ca*255).astype(np.uint8)]),90)
        d_s=np.abs(sem.astype(int)-fundo).max(2); ds=dist('sem/'+n,'dist'); heroi=((ds<9)&(d2>30)).astype(np.uint8); cor=sem
        a=cv2.dilate(heroi,np.ones((5,5),np.uint8)); a=(a>0)&(d_s>10)|(heroi>0); a=cv2.GaussianBlur(a.astype(np.float32),(0,0),0.8); a=np.clip((a-0.25)/0.6,0,1)
        # G: quanto a capa voa, so pela altura; B: a ponta do cabelo, que mexe no corpo
        v=np.clip((yy-(y0+(y1-y0)*.10))/((y1-y0)*.90),0,1)**1.35
        hx,hy=x0+(x1-x0)*.40,y0+(y1-y0)*.045; cab=np.exp(-((xx-hx)/26)**2-((yy-hy)/24)**2)
        par=np.ones((H,W),np.float32); agua=cab.astype(np.float32)
    else:
        fundo=le(n,'ceu'); ceu=(d>9000)
        a=1-ceu.astype(np.float32); a=cv2.GaussianBlur(a,(0,0),0.7)
        planta=((d2>d*1.07)&~ceu).astype(np.float32)
        yw=d*(vy*np.cos(pitch[n])+np.sin(pitch[n]))+alt[n]      # altura acima do pe da camera, em metros
        perto=1/np.maximum(d,1.0)
        if n=='bambuzal': v=planta*np.clip((yw-0.6)/9,0,1)**1.2*np.clip(perto*9,0.10,1.0)
        elif n=='susuki': v=planta*np.clip((yw+0.4)/1.6,0.12,1)*np.clip(perto*4.5,0.05,1)
        elif n=='temploa': v=planta*np.clip((yw-0.3)/5,0.1,1)*np.clip(perto*7,0.05,1)
        else: v=planta*np.clip((yw-1.2)/7,0,1)*np.clip(perto*15,0.03,.8)
        if n=='bambuzal':     # o colmo inteiro vai junto: quem manda e a altura, nao cada folha
            pe=np.clip((0.66-(yy/H))/0.62,0,1)**1.4; v=0.55*pe*cv2.GaussianBlur(np.clip(cv2.dilate(planta,np.ones((25,25)))*np.clip(perto*9,0.25,1.0),0,1).astype(np.float32),(0,0),22)+0.30*cv2.GaussianBlur(v.astype(np.float32),(0,0),9)
        v=cv2.GaussianBlur(v.astype(np.float32),(0,0),{'lagoa':9,'temploa':13,'susuki':4}.get(n,8))
        near={'lagoa':3.0,'bambuzal':3.2,'temploa':2.6,'susuki':2.0}[n]
        par=np.clip(near/np.maximum(d,near),0,1); par=cv2.erode(par.astype(np.float32),np.ones((3,3))); par=cv2.GaussianBlur(cv2.dilate(par,np.ones((7,7))),(0,0),2.5)
        agua=np.zeros((H,W),np.float32)
        if n=='lagoa':
            dw=(1.5+0.62)/np.maximum(-(vy+np.sin(pitch[n])),1e-3)          # distancia do espelho d'agua, que nao aparece no mapa
            b=((yw<-0.60)&(yy>H*.52)&(dw<75)).astype(np.uint8); b=cv2.morphologyEx(b,cv2.MORPH_OPEN,np.ones((3,3))); b=cv2.morphologyEx(b,cv2.MORPH_CLOSE,np.ones((5,5))); agua=cv2.GaussianBlur(b.astype(np.float32),(0,0),1.2)
            par=np.where(b>0,np.clip(near/np.maximum(dw,near),0,1),par).astype(np.float32); par=cv2.GaussianBlur(par,(0,0),2)
    if n!='nuvens':       # distancia lisa: a camera anda sem rasgar folha por folha
        q=cv2.resize(par,(400,180),interpolation=cv2.INTER_AREA); sg={'lagoa':16,'bambuzal':46,'temploa':20,'susuki':26}[n]/4
        q=cv2.GaussianBlur(cv2.dilate(q,np.ones((int(sg)|1,int(sg)|1))),(0,0),sg); par=cv2.resize(q,(W,H),interpolation=cv2.INTER_CUBIC)
    # a cor do ceu nao pode sobrar na beirada recortada
    m=(a<0.98).astype(np.uint8); dura=(a>0.9)
    cc=cor.copy(); fora=cv2.dilate(dura.astype(np.uint8),np.ones((7,7)))&(1-dura.astype(np.uint8))
    w=cv2.blur(dura.astype(np.float32),(7,7)); bl=np.stack([cv2.blur(cor[:,:,k]*dura.astype(np.float32),(7,7))/np.maximum(w,1e-3) for k in range(3)],2)
    cc[fora>0]=np.clip(bl[fora>0],0,255); cc[(a<0.02)&(fora==0)]=0
    salva(n,np.dstack([cc,(np.clip(a,0,1)*255).astype(np.uint8)]),86)
    if n=='nuvens': salva(n+'_f',fundo,88)
    else: salva(n+'_f',cv2.resize(fundo[:int(H*.62)],(1024,int(1024*H*.62/W))),88)
    mp=np.dstack([agua,np.clip(v,0,1),np.clip(par,0,1)])*255; salva(n+'_m',cv2.resize(mp,(800,360),interpolation=cv2.INTER_AREA).astype(np.uint8),92)
    cv2.imwrite('/tmp/m_%s.png'%n,np.hstack([cv2.resize(mp,(800,360)),cv2.resize(cc,(800,360))]))
# ruido que emenda nas bordas, quatro tamanhos em um
rng=np.random.default_rng(7); N=256; f=np.fft.fftfreq(N)*N; r=np.hypot(*np.meshgrid(f,f)); ch=[]
for lo,hi in [(1.5,9),(5,26),(1,5)]:
    z=np.fft.ifft2(np.fft.fft2(rng.normal(size=(N,N)))*np.where((r>lo)&(r<hi),1/np.maximum(r,1)**1.1,0)).real; z=(z-z.min())/(z.max()-z.min()); ch.append(z)
salva('ruido',(np.dstack(ch)*255).astype(np.uint8),95)
