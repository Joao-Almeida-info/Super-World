# Céu com nuvens fofas, gerado do zero (panorama 1024x512). Uso: python3 tools/nuvens.py
import numpy as np
from PIL import Image, ImageFilter
W,H=1536,768
rng=np.random.default_rng(7)
def noise(sx,sy):
    g=rng.random((sy+1,sx)); g=np.concatenate([g,g[:,:1]],1)
    y=np.linspace(0,sy-1e-4,H); x=np.linspace(0,sx-1e-4,W,endpoint=False)
    yi=y.astype(int); xi=x.astype(int); fy=(y-yi)[:,None]; fx=(x-xi)[None]
    fy=fy*fy*(3-2*fy); fx=fx*fx*(3-2*fx)
    a=g[yi][:,xi]; b=g[yi][:,xi+1]; c=g[yi+1][:,xi]; d=g[yi+1][:,xi+1]
    return (a*(1-fx)+b*fx)*(1-fy)+(c*(1-fx)+d*fx)*fy
fine=noise(96,48)*.55+noise(220,110)*.3+noise(420,210)*.15
yy,xx=np.mgrid[0:H,0:W].astype(float)
lum=np.zeros((H,W)); al=np.zeros((H,W))
def cloud(cx,base,w,h):
    global lum,al
    n=int(14+w/9); a=np.zeros((H,W)); l=np.zeros((H,W))
    ps=[]
    for i in range(n):
        t=rng.uniform(-1,1); top=(1-abs(t)**1.6)*h
        ps.append((cx+t*w, base-rng.uniform(.12,1)*top*.8, rng.uniform(.22,.5)*h*(1.1-.55*abs(t))+4))
    ps.sort(key=lambda p:p[1])
    for px,py,r in ps:
        dx=(xx-px+W/2)%W-W/2; dy=(yy-py)*1.12
        d=np.sqrt(dx*dx+dy*dy)/r+(fine-.5)*.75
        m=np.clip((1-d)/.14,0,1)
        shade=np.clip(.93-.32*(dy/r+.25)+.10*(-dx/r),.5,1.0)
        l=l*(1-m)+shade*m; a=np.maximum(a,m)
    cut=np.clip((base+(fine-.5)*16-yy)/16,0,1)
    a*=cut; l*=np.clip(.62+.38*(base-yy)/(h*.55+1),.62,1)
    lum=lum*(1-a)+l*a; al=np.maximum(al,a)
hor=H*.5
for i in range(13): cloud(rng.uniform(0,W),hor-rng.uniform(4,16),rng.uniform(40,120),rng.uniform(16,38))
for i in range(8): cloud(i*W/8+rng.uniform(-60,60),hor-rng.uniform(26,74),rng.uniform(75,170),rng.uniform(58,120))
for i in range(5): cloud(rng.uniform(0,W),hor-rng.uniform(150,240),rng.uniform(60,130),rng.uniform(26,50))
# fiapos altos
wis=np.clip((noise(9,34)*.6+noise(26,90)*.4-.6)*2.4,0,1)*np.clip((hor-60-yy)/120,0,1)*np.clip(yy/120,0,1)*.32
al2=np.maximum(al,wis); lum=np.where(al>wis,lum,.9)
al2*=np.clip((hor+2-yy)/6,0,1)
im=np.dstack([lum*.97,lum*.985,np.clip(lum*1.03,0,1),al2])
Image.fromarray((np.clip(im,0,1)*255).astype('uint8'),'RGBA').resize((1024,512),Image.LANCZOS).save('sky/nuvens.png')
