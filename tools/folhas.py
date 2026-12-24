import cairocffi as C, numpy as np, random, math, cv2
S=1024; H=512
sf=C.ImageSurface(C.FORMAT_ARGB32,S,S); c=C.Context(sf)
R=random.Random(5)
def cor(l,h): c.set_source_rgb(max(0,min(1,l)),max(0,min(1,h)),0.5)   # R luz, G idade (0 verde .. 1 amarelo)
def folha(x,y,a,L,W,l,h,dobra=0.12):
    c.save(); c.translate(x,y); c.rotate(a)
    for lado,k in ((1,1.0),(-1,0.80)):
        c.move_to(0,0); c.curve_to(L*.25,W*lado,L*.7,W*.75*lado,L,L*dobra*.2); c.curve_to(L*.6,0,L*.3,0,0,0); cor(l*k,h); c.fill()
    c.move_to(0,0); c.line_to(L*.9,0); cor(l*1.12+.04,h); c.set_line_width(.7); c.stroke()
    c.restore()
def galho(p,w):
    c.move_to(*p[0]); 
    for q in p[1:]: c.line_to(*q)
    c.set_line_width(w); cor(.20,.85); c.stroke()
def clip(ox,oy): c.save(); c.rectangle(ox+3,oy+3,H-6,H-6); c.clip()
# ---- 0: ramo de folha larga
clip(0,0)
for camada in range(3):
    k=camada/2
    for b in range(14):
        a=2*math.pi*(b+R.random()*.7)/14+camada*.35; L=R.uniform(105,226)*(1-.22*k)
        x,y=256+R.uniform(-26,26),256+R.uniform(-26,26); pts=[(x,y)]; aa=a
        n=int(L/11)
        for i in range(n):
            aa+=R.uniform(-.16,.16); x+=math.cos(aa)*11; y+=math.sin(aa)*11; pts.append((x,y))
        galho(pts,2.4)
        for i,(px,py) in enumerate(pts):
            if i<2: continue
            t=i/len(pts)
            for s in (-1,1):
                if R.random()<.12: continue
                l=(.40+.36*k+.20*t)*R.uniform(.80,1.18); g=R.random()**3
                folha(px+R.uniform(-3,3),py+R.uniform(-3,3),aa+s*R.uniform(.5,1.15),R.uniform(27,40)*(1.05-.3*t),R.uniform(7.5,11),l,g)
        folha(x,y,aa,30,8,.62+.3*k,.1)
c.restore()
# ---- 1: agulhas em ramo (pinheiro)
clip(H,0)
for camada in range(3):
    k=camada/2
    for b in range(13):
        a=2*math.pi*(b+R.random()*.7)/13+camada*.4; L=R.uniform(125,215)*(1-.2*k)
        x,y=H+256+R.uniform(-22,22),256+R.uniform(-22,22); aa=a; n=int(L/5); pts=[(x,y)]
        for i in range(n):
            aa+=R.uniform(-.07,.07); x+=math.cos(aa)*5; y+=math.sin(aa)*5; pts.append((x,y))
        galho(pts,2.6)
        for i,(px,py) in enumerate(pts):
            t=i/len(pts)
            for s in (-1,1):
                for _ in range(2):
                    q=aa+s*R.uniform(.25,1.0); ln=R.uniform(30,46)*(1.1-.45*t); bend=R.uniform(-3,3)
                    c.move_to(px,py); ex,ey=px+math.cos(q)*ln,py+math.sin(q)*ln
                    c.curve_to(px+math.cos(q)*ln*.5+bend,py+math.sin(q)*ln*.5,ex,ey+1,ex,ey)
                    cor((.36+.36*k+.22*t)*R.uniform(.75,1.2),R.random()**4*.7); c.set_line_width(R.uniform(1.8,2.8)); c.stroke()
c.restore()
# ---- 2: touceira
clip(0,H)
base=S-4
N=150
for i in range(N):
    k=i/N; bx=256+R.gauss(0,1)*92; bx=max(40,min(472,bx)); h=R.uniform(170,430)*(1.12-.30*k)*(1-.35*abs(bx-256)/256)
    lean=(bx-256)*.55+R.gauss(0,46); w=R.uniform(3.2,6.2); seco=1.0 if R.random()<.13 else R.random()**2*.5
    tx,ty=bx+lean,base-h
    if abs(lean)>75: ty+=abs(lean)*.35
    m=.55
    mx,my=bx+lean*.18,base-h*.62
    for lado,q in ((-1,.86),(1,1.0)):
        c.move_to(bx,base+4); c.line_to(bx+w*lado,base+4); c.curve_to(bx+w*lado*.95+lean*.05,base-h*.35,mx+w*lado*.7,my,tx,ty); c.curve_to(mx,my,bx+lean*.05,base-h*.35,bx,base+4)
        g=C.LinearGradient(0,base,0,ty); l=(.40+.48*k)*R.uniform(.88,1.1)*q
        g.add_color_stop_rgb(0,l*.45,seco,.5); g.add_color_stop_rgb(.5,l*.85,seco,.5); g.add_color_stop_rgb(1,min(1,l*1.15),min(1,seco+.25),.5); c.set_source(g); c.fill()
# pendão de semente
for i in range(4):
    bx=256+R.gauss(0,70); h=R.uniform(380,470); lean=R.gauss(0,55); tx,ty=bx+lean,base-h
    c.move_to(bx,base); c.curve_to(bx,base-h*.5,tx-lean*.2,ty+70,tx,ty); cor(.72,.85); c.set_line_width(1.8); c.stroke()
    for j in range(26):
        t=j/26; px=tx-lean*.12*t*1.4; py=ty+t*74
        s=1 if j%2 else -1
        c.save(); c.translate(px+s*3.2*(.4+t),py); c.rotate(math.pi/2+s*.45-math.pi); c.scale(5.2,1.7); c.arc(0,0,1,0,6.3); c.restore(); cor(.78+.2*R.random(),.95); c.fill()
c.restore()
# ---- 3: florada
clip(H,H)
for camada in range(3):
    k=camada/2
    for b in range(14):
        a=2*math.pi*(b+R.random()*.7)/14+camada*.35; L=R.uniform(110,225)*(1-.2*k); x,y=H+256+R.uniform(-22,22),H+256+R.uniform(-22,22); aa=a; pts=[(x,y)]
        for i in range(int(L/11)):
            aa+=R.uniform(-.2,.2); x+=math.cos(aa)*11; y+=math.sin(aa)*11; pts.append((x,y))
        galho(pts,2.6)
        for i,(px,py) in enumerate(pts):
            if i<1: continue
            for _ in range(2):
                if R.random()<.14: continue
                fx,fy=px+R.gauss(0,9),py+R.gauss(0,9); r=R.uniform(9,14); l=(.55+.35*k)*R.uniform(.88,1.1); ro=R.random()*6.3; sq=R.uniform(.55,1); vr=R.random()*3.14
                c.save(); c.translate(fx,fy); c.rotate(vr); c.scale(1,sq); c.rotate(ro)
                for p in range(5):
                    c.save(); c.rotate(p*2*math.pi/5); c.move_to(0,0); c.curve_to(r*.5,-r*.62,r*.98,-r*.42,r*.96,-r*.10); c.line_to(r*.84,0); c.line_to(r*.96,r*.10); c.curve_to(r*.98,r*.42,r*.5,r*.62,0,0); cor(l*(.90+.10*(p%2)),R.random()*.3); c.fill(); c.restore()
                c.arc(0,0,r*.17,0,6.3); cor(l*.55,.9); c.fill(); c.restore()
c.restore()
b=np.frombuffer(sf.get_data(),np.uint8).reshape(S,S,4).astype(np.float32); al=b[...,3]; rgb=b[...,:3]/np.maximum(al,1)[...,None]*255
# a cor vaza para fora do recorte, para a borda não escurecer nos mipmaps
w=(al>40).astype(np.float32); acc=rgb*w[...,None]; 
for s in (2,4,8,16,32):
    q=cv2.GaussianBlur(acc,(0,0),s); ww=cv2.GaussianBlur(w,(0,0),s); f=q/np.maximum(ww,1e-4)[...,None]; m=(w<.5)&(ww>.02); rgb[m]=f[m]; w=np.where(m,1,w); acc=rgb*w[...,None]
m=w<.5; rgb[m]=(127,100,110)
o=np.dstack([np.clip(rgb,0,255),al]).astype(np.uint8); cv2.imwrite('/tmp/folhas.png',o)
v=o[...,2:3]*(al[...,None]/255)+ (1-al[...,None]/255)*np.array([[[140,60,90]]]); cv2.imwrite('/tmp/f.png',v.astype(np.uint8))
for i,(y,x) in enumerate(((0,0),(0,H),(H,0),(H,H))): print(i,(al[y:y+H,x:x+H]>110).mean())
old=cv2.imread('/home/claude/super-world/texturas/folhas.png',-1)
for i,(y,x) in enumerate(((0,0),(0,H),(H,0),(H,H))): t=old[y:y+H,x:x+H]; print('velho',i,(t[...,3]>110).mean(),t[...,2][t[...,3]>110].mean(), o[y:y+H,x:x+H,2][al[y:y+H,x:x+H]>110].mean())
