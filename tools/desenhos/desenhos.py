# 64 desenhos originais do jogo (tatuagem, emblema, cicatriz), num atlas de distância: fica nítido em qualquer tamanho
import cairocffi as cr, numpy as np, cv2, math, random
R=512
def nova():
    s=cr.ImageSurface(cr.FORMAT_A8,R,R); c=cr.Context(s); c.scale(R/2.0,R/2.0); c.translate(1,1); c.set_line_cap(1); c.set_line_join(1); return s,c
def P(c,pts,fecha=True,fill=True,w=.08):
    c.move_to(*pts[0]); [c.line_to(*p) for p in pts[1:]]
    if fecha: c.close_path()
    if fill: c.fill()
    else: c.set_line_width(w); c.stroke()
def O(c,x,y,r,fill=True,w=.08):
    c.new_sub_path(); c.arc(x,y,r,0,7); 
    if fill: c.fill()
    else: c.set_line_width(w); c.stroke()
def corta(c,f): c.set_operator(cr.OPERATOR_CLEAR); f(); c.set_operator(cr.OPERATOR_OVER)
def fita(c,pts,larg):      # traço de largura variável por pontos suaves
    t=np.linspace(0,1,len(pts)); T=np.linspace(0,1,160)
    from numpy import interp
    p=np.array(pts,float)
    def cat(P,u):
        n=len(P)-1; i=min(int(u*n),n-1); f=u*n-i; a=P[max(i-1,0)];b=P[i];d=P[i+1];e=P[min(i+2,n)]
        return .5*((2*b)+(-a+d)*f+(2*a-5*b+4*d-e)*f*f+(-a+3*b-3*d+e)*f**3)
    q=np.array([cat(p,u) for u in T]); g=np.gradient(q,axis=0); g/=np.maximum(np.hypot(g[:,0],g[:,1]),1e-6)[:,None]; n=np.stack([-g[:,1],g[:,0]],1)
    w=np.array([larg(u) if callable(larg) else larg for u in T])[:,None]/2
    P(c,[tuple(x) for x in np.vstack([q+n*w,(q-n*w)[::-1]])]); return q
def estrela(c,n,a,b,rot=-math.pi/2,x=0,y=0): P(c,[(x+math.cos(rot+i*math.pi/n)*(a if i%2==0 else b),y+math.sin(rot+i*math.pi/n)*(a if i%2==0 else b)) for i in range(2*n)])
def gira(c,ang,f): c.save(); c.rotate(ang); f(); c.restore()
def esp(c,f): f(); c.save(); c.scale(-1,1); f(); c.restore()
def folha(c,x,y,a,l,w):
    c.save(); c.translate(x,y); c.rotate(a); c.move_to(0,0); c.curve_to(w,-l*.3,w*.8,-l*.75,0,-l); c.curve_to(-w*.8,-l*.75,-w,-l*.3,0,0); c.fill(); c.restore()
pt=lambda u:max(.004,math.sin(math.pi*min(max(u,0),1)))
D=[]
def d(nome):
    def w(f): D.append((nome,f)); return f
    return w
d("Círculo")(lambda c:O(c,0,0,.8)); d("Anel")(lambda c:O(c,0,0,.68,False,.2)); d("Quadrado")(lambda c:P(c,[(-.7,-.7),(.7,-.7),(.7,.7),(-.7,.7)])); d("Losango")(lambda c:P(c,[(0,-.88),(.62,0),(0,.88),(-.62,0)]))
d("Triângulo")(lambda c:P(c,[(0,-.8),(.8,.62),(-.8,.62)]))
@d("Escudo")
def _(c): c.move_to(0,-.85); c.curve_to(.3,-.7,.55,-.66,.72,-.66); c.curve_to(.74,.1,.5,.6,0,.88); c.curve_to(-.5,.6,-.74,.1,-.72,-.66); c.curve_to(-.55,-.66,-.3,-.7,0,-.85); c.fill()
d("Estrela")(lambda c:estrela(c,5,.88,.36)); d("Estrela do norte")(lambda c:(estrela(c,4,.92,.2),estrela(c,4,.5,.16,-math.pi/4)))
@d("Sol")
def _(c):
    O(c,0,0,.4)
    for i in range(12): gira(c,i*math.pi/6,lambda:P(c,[(-.09,-.5),(.09,-.5),(0,-.9 if i%2==0 else -.72)]))
@d("Lua")
def _(c): O(c,-.05,0,.8); corta(c,lambda:O(c,.3,-.12,.68))
d("Raio")(lambda c:P(c,[(.18,-.9),(-.5,.12),(-.06,.1),(-.24,.9),(.5,-.2),(.06,-.16)]))
@d("Chama")
def _(c):
    c.move_to(0,.88); c.curve_to(-.7,.8,-.7,.1,-.36,-.16); c.curve_to(-.34,.06,-.24,.12,-.16,.1); c.curve_to(-.3,-.4,.04,-.7,.1,-.92); c.curve_to(.16,-.5,.6,-.2,.6,.3); c.curve_to(.6,.7,.3,.88,0,.88); c.fill()
    corta(c,lambda:(c.move_to(0,.74),c.curve_to(-.3,.7,-.28,.36,.02,.06),c.curve_to(.06,.3,.3,.4,.24,.6),c.curve_to(.2,.7,.1,.74,0,.74),c.fill()))
@d("Gota")
def _(c): c.move_to(0,-.9); c.curve_to(.14,-.4,.6,0,.56,.36); c.curve_to(.5,1.05,-.5,1.05,-.56,.36); c.curve_to(-.6,0,-.14,-.4,0,-.9); c.fill()
@d("Onda")
def _(c):
    for k,y in enumerate([.1,.42,.7]): fita(c,[(-.9,y+.1),(-.6,y-.12),(-.3,y+.1),(0,y-.12),(.3,y+.1),(.6,y-.12),(.9,y+.1)],lambda u:.1*pt(u*.9+.05)+.02)
    fita(c,[(-.86,.02),(-.6,-.5),(-.05,-.78),(.42,-.52),(.44,-.16),(.16,-.08),(.08,-.3),(.24,-.36)],lambda u:.2*(1-u)+.02)
@d("Montanha")
def _(c): P(c,[(-.92,.6),(-.3,-.62),(.02,-.06),(.26,-.36),(.92,.6)]); corta(c,lambda:P(c,[(-.3,-.44),(-.13,-.12),(-.22,-.18),(-.3,-.04),(-.38,-.18),(-.47,-.1)]))
@d("Nuvem")
def _(c):
    for x,y,r in [(-.45,.14,.32),(-.08,-.14,.42),(.38,.06,.36),(.1,.24,.24)]: O(c,x,y,r)
    P(c,[(-.45,.14),(.4,.1),(.4,.42),(-.45,.46)])
@d("Cerejeira")
def _(c):
    for i in range(5):
        def pe(): c.move_to(0,-.1); c.curve_to(-.42,-.36,-.34,-.8,-.1,-.88); c.line_to(0,-.74); c.line_to(.1,-.88); c.curve_to(.34,-.8,.42,-.36,0,-.1); c.fill()
        gira(c,i*2*math.pi/5,pe)
    def f():
        O(c,0,0,.1)
        for i in range(5): gira(c,i*2*math.pi/5,lambda:(P(c,[(0,-.1),(0,-.38)],False,False,.035),O(c,0,-.42,.045)))
    corta(c,f)
@d("Folha")
def _(c): folha(c,-.5,.74,.6,1.75,.62); corta(c,lambda:(fita(c,[(-.5,.74),(-.1,.1),(.42,-.62)],lambda u:.07*(1-u)+.01),[P(c,[(-.36+.2*i,.5-.27*i),(-.36+.2*i+s*.24,.5-.27*i-.18+s*.04)],False,False,.03) for i in range(4) for s in (-1,1)]))
@d("Bambu")
def _(c):
    for x,k in [(-.32,0),(.22,.24)]:
        for i in range(4): y=.9-i*.46-k; P(c,[(x-.09,y),(x+.09,y),(x+.075,y-.41),(x-.075,y-.41)])
    for x,y,a in [(-.2,-.5,1.2),(-.2,-.5,2.0),(.34,-.3,1.0),(.34,-.3,1.9),(-.42,0,-1.2),(-.42,0,-2.0)]: folha(c,x,y,a,.52,.12)
@d("Lótus")
def _(c):
    for a,l in [(-1.25,.8),(1.25,.8),(-.8,.98),(.8,.98)]: folha(c,0,.5,a,l,.2)
    corta(c,lambda:[folha(c,0,.5,a,1.12,.3) for a in(-.38,.38)]); [folha(c,0,.5,a,1.05,.23) for a in(-.38,.38)]
    corta(c,lambda:folha(c,0,.5,0,1.3,.34)); folha(c,0,.5,0,1.2,.26); fita(c,[(-.7,.72),(0,.64),(.7,.72)],lambda u:.08*pt(u)+.01)
def asa(c):
    for i in range(6): a=.5+i*.2; l=1.5-i*.17; folha(c,-.62,.5-.02*i,a,l,.15)
    fita(c,[(-.7,.6),(-.62,.1),(-.3,-.36),(.2,-.62)],lambda u:.2*(1-u)+.05)
d("Asa")(asa)
@d("Asas")
def _(c):
    def m(): c.save(); c.translate(.46,0); c.scale(.62,.8); asa(c); c.restore()
    esp(c,m)
@d("Pena")
def _(c):
    folha(c,-.4,.6,.5,1.6,.36); corta(c,lambda:(fita(c,[(-.4,.6),(0,-.1),(.34,-.76)],lambda u:.05),P(c,[(.12,.1),(.6,.0),(.56,.14)]),P(c,[(-.38,.1),(-.1,.06),(-.42,-.04)]))); fita(c,[(-.62,.9),(-.4,.6),(0,-.1)],lambda u:.05)
@d("Garra")
def _(c):
    for k in (-1,0,1): fita(c,[(-.1+k*.46,-.84+abs(k)*.1),(.02+k*.42,0),(-.16+k*.42,.84-abs(k)*.1)],lambda u:.24*pt(u*.85+.08))
@d("Olho")
def _(c):
    c.move_to(-.92,0); c.curve_to(-.4,-.68,.4,-.68,.92,0); c.curve_to(.4,.68,-.4,.68,-.92,0); c.fill(); corta(c,lambda:(c.move_to(-.7,0),c.curve_to(-.3,-.48,.3,-.48,.7,0),c.curve_to(.3,.48,-.3,.48,-.7,0),c.fill())); O(c,0,0,.32); corta(c,lambda:P(c,[(0,-.26),(.08,0),(0,.26),(-.08,0)]))
@d("Caveira")
def _(c):
    O(c,0,-.2,.62); P(c,[(-.36,.2),(.36,.2),(.3,.78),(-.3,.78)])
    corta(c,lambda:(O(c,-.25,-.1,.18),O(c,.25,-.1,.18),P(c,[(0,.1),(.09,.3),(-.09,.3)]),[P(c,[(x,.5),(x,.86)],False,False,.05) for x in(-.15,0,.15)]))
def espada(c): P(c,[(-.075,.36),(-.075,-.72),(0,-.92),(.075,-.72),(.075,.36)]); P(c,[(-.32,.34),(.32,.34),(.26,.46),(-.26,.46)]); P(c,[(-.05,.46),(.05,.46),(.05,.78),(-.05,.78)]); O(c,0,.84,.08)
d("Espada")(espada)
@d("Espadas")
def _(c): gira(c,.72,lambda:espada(c)); corta(c,lambda:gira(c,-.72,lambda:P(c,[(-.13,.3),(-.13,-.9),(.13,-.9),(.13,.3)]))); gira(c,-.72,lambda:espada(c))
@d("Tridente")
def _(c): P(c,[(-.05,.9),(-.05,-.7),(0,-.92),(.05,-.7),(.05,.9)]); esp(c,lambda:(fita(c,[(.02,.02),(.4,-.1),(.42,-.66)],.09),P(c,[(.3,-.6),(.43,-.92),(.56,-.6)]))); P(c,[(-.14,-.66),(0,-.94),(.14,-.66)]); P(c,[(-.2,.5),(.2,.5),(.2,.58),(-.2,.58)])
@d("Âncora")
def _(c): O(c,0,-.7,.15,False,.08); P(c,[(-.06,-.55),(.06,-.55),(.06,.8),(-.06,.8)]); P(c,[(-.36,-.36),(.36,-.36),(.36,-.25),(-.36,-.25)]); fita(c,[(-.68,.22),(-.46,.66),(0,.82),(.46,.66),(.68,.22)],lambda u:.06+.1*math.sin(math.pi*u)); esp(c,lambda:P(c,[(.68,.04),(.84,.42),(.5,.34)]))
@d("Coroa")
def _(c): P(c,[(-.74,.5),(-.86,-.4),(-.42,.02),(0,-.66),(.42,.02),(.86,-.4),(.74,.5)]); [O(c,x,y,.09) for x,y in[(-.86,-.48),(0,-.76),(.86,-.48)]]; P(c,[(-.74,.58),(.74,.58),(.74,.72),(-.74,.72)])
@d("Chave")
def _(c): O(c,0,-.54,.28,False,.13); P(c,[(-.065,-.28),(.065,-.28),(.065,.88),(-.065,.88)]); P(c,[(.0,.46),(.34,.46),(.34,.58),(.0,.58)]); P(c,[(.0,.7),(.26,.7),(.26,.82),(.0,.82)])
@d("Dragão")
def _(c):
    q=fita(c,[(.72,.84),(.2,.9),(-.3,.66),(-.06,.34),(.46,.2),(.52,-.16),(.02,-.26),(-.42,-.36),(-.36,-.72)],lambda u:.05+.24*math.sin(math.pi*(u*.8+.12))**1)
    for i in range(14,146,11): g=q[i+1]-q[i]; g=g/np.hypot(*g); n=np.array([-g[1],g[0]]); b=q[i]+n*.12; P(c,[tuple(b-g*.07),tuple(b+n*.12-g*.05),tuple(b+g*.07)])
    P(c,[(-.5,-.56),(-.72,-.62),(-.82,-.8),(-.5,-.86),(-.3,-.96),(-.16,-.74),(-.24,-.52)]); P(c,[(-.3,-.9),(.08,-.98),(-.18,-.78)]); P(c,[(-.26,-.76),(.1,-.78),(-.2,-.64)])
    corta(c,lambda:(O(c,-.46,-.74,.05),P(c,[(-.84,-.66),(-.52,-.66)],False,False,.03))); fita(c,[(-.74,-.8),(-.9,-.94),(-.72,-.98)],lambda u:.03)
    for x,y,a in[(.44,.18,2.4),(-.16,-.28,2.7),(-.2,.56,-2.2)]: fita(c,[(x,y),(x+.22*math.sin(a),y-.22*math.cos(a)),(x+.34*math.sin(a+.6),y-.34*math.cos(a+.6))],lambda u:.1*(1-u)+.02)
@d("Serpente")
def _(c):
    fita(c,[(.2,.92),(-.36,.72),(.0,.44),(.4,.2),(.0,-.04),(-.4,-.28),(.02,-.52),(.3,-.66)],lambda u:.03+.17*min(1,u*2.4)); O(c,.34,-.7,.15); P(c,[(.28,-.84),(.62,-.76),(.36,-.56)]); corta(c,lambda:O(c,.4,-.74,.035)); P(c,[(.6,-.75),(.8,-.8)],False,False,.03); P(c,[(.76,-.79),(.9,-.88)],False,False,.025); P(c,[(.76,-.79),(.92,-.74)],False,False,.025)
@d("Lobo")
def _(c):
    esp(c,lambda:P(c,[(0,-.36),(.2,-.46),(.5,-.92),(.62,-.3),(.8,.1),(.5,.24),(.36,.5),(.16,.62),(.1,.86),(0,.9)])); corta(c,lambda:esp(c,lambda:(P(c,[(.18,-.06),(.46,-.2),(.4,.02),(.24,.06)]),P(c,[(.44,-.68),(.5,-.38),(.36,-.44)]),P(c,[(.0,.66),(.1,.62),(.05,.76),(0,.78)]),P(c,[(.14,.16),(.3,.4),(.1,.5)]))))
@d("Raposa")
def _(c):
    esp(c,lambda:P(c,[(0,-.2),(.3,-.36),(.74,-.9),(.78,-.16),(.6,.24),(0,.86)])); corta(c,lambda:esp(c,lambda:(P(c,[(.6,-.6),(.64,-.24),(.42,-.34)]),fita(c,[(.18,.12),(.32,.02),(.5,.04)],lambda u:.08*pt(u)+.01),P(c,[(.56,.18),(.24,.34),(.08,.7),(.0,.72),(.0,.5),(.14,.26)])))); O(c,0,.78,.08)
@d("Gato")
def _(c):
    O(c,0,.12,.58); esp(c,lambda:P(c,[(.14,-.36),(.56,-.84),(.58,.08)])); corta(c,lambda:(esp(c,lambda:(folha(c,.24,.2,.15,.3,.1),[P(c,[(.3,.3+i*.1),(.86,.2+i*.16)],False,False,.03) for i in range(3)])),P(c,[(-.07,.26),(.07,.26),(0,.34)]),esp(c,lambda:fita(c,[(0,.34),(.08,.44),(.18,.4)],.035))))
@d("Garça")
def _(c):
    fita(c,[(-.84,.3),(-.36,.2),(.1,.1),(.3,-.1),(.2,-.36),(.36,-.56)],lambda u:.03+.26*math.sin(math.pi*min(1,u*1.25))**2*(u<.8)+.07); P(c,[(.32,-.62),(.86,-.5),(.36,-.48)])
    for i in range(5): folha(c,.02-.1*i,.12,-.5-.24*i+.9,1.0-.1*i,.12)
    for i in range(4): folha(c,-.1-.1*i,.14,-1.0-.16*i,.8-.06*i,.1)
    P(c,[(-.06,.2),(-.2,.9)],False,False,.035); P(c,[(.04,.2),(-.02,.9)],False,False,.035)
@d("Carpa")
def _(c):
    c.move_to(-.1,-.9); c.curve_to(.5,-.7,.5,.1,.06,.44); c.curve_to(-.34,.1,-.5,-.6,-.1,-.9); c.fill(); P(c,[(.06,.36),(.5,.72),(.3,.96),(.04,.66),(-.3,.92),(-.36,.62)]); folha(c,.3,-.4,1.9,.5,.16); folha(c,-.34,-.34,-1.9,.46,.16)
    corta(c,lambda:([c.new_sub_path() or c.arc(.0+.02*i+x,-.44+.2*i,.1,.2,2.9) or c.set_line_width(.03) or c.stroke() for i in range(4) for x in(-.13,.08)],O(c,.06,-.7,.045)))
@d("Borboleta")
def _(c):
    esp(c,lambda:(c.move_to(.04,-.1),c.curve_to(.2,-.9,.95,-.9,.88,-.4),c.curve_to(.84,-.04,.4,.06,.04,.04),c.fill(),c.move_to(.04,.08),c.curve_to(.5,.06,.76,.3,.6,.62),c.curve_to(.44,.9,.12,.6,.04,.2),c.fill())); corta(c,lambda:esp(c,lambda:(O(c,.58,-.42,.13),O(c,.38,.42,.09),fita(c,[(.1,-.06),(.3,-.3),(.4,-.6)],.03)))); fita(c,[(0,-.4),(0,.1),(0,.56)],lambda u:.11*pt(u)+.02); esp(c,lambda:fita(c,[(.02,-.36),(.1,-.66),(.24,-.78)],.03))
@d("Tribal")
def _(c):
    fita(c,[(-.1,.92),(-.36,.5),(.1,.2),(.34,-.1),(-.04,-.4),(.06,-.92)],lambda u:.24*pt(u)); fita(c,[(-.3,.5),(-.72,.2),(-.6,-.24)],lambda u:.2*(1-u)+.004); fita(c,[(.3,.02),(.74,-.2),(.6,-.62)],lambda u:.2*(1-u)+.004); fita(c,[(.06,.24),(.5,.42),(.52,.76)],lambda u:.18*(1-u)+.004); fita(c,[(-.02,-.36),(-.44,-.5),(-.42,-.84)],lambda u:.18*(1-u)+.004)
@d("Tribal largo")
def _(c): esp(c,lambda:(fita(c,[(.0,.34),(.36,.06),(.64,-.16),(.94,-.5)],lambda u:.26*(1-u)+.004),fita(c,[(.1,.24),(.5,.34),(.86,.1)],lambda u:.2*(1-u)+.004),fita(c,[(.04,.1),(.2,-.3),(.5,-.56)],lambda u:.2*(1-u)+.004),fita(c,[(.02,.36),(.24,.6),(.1,.9)],lambda u:.17*(1-u)+.004)))
@d("Tribal de sol")
def _(c):
    for i in range(8): gira(c,i*math.pi/4,lambda:fita(c,[(0,-.3),(.2,-.52),(.02,-.92)],lambda u:.26*(1-u)+.004))
    O(c,0,0,.2,False,.09)
@d("Espiral")
def _(c): fita(c,[(math.cos(a)*(.05+.125*a),math.sin(a)*(.05+.125*a)) for a in np.linspace(0,6.6,26)],lambda u:.05+.13*u*(1-u)*4*.6+.02)
@d("Selo")
def _(c): O(c,0,0,.84,False,.07); O(c,0,0,.68,False,.03); [gira(c,r,lambda:P(c,[(-.46,-.46),(.46,-.46),(.46,.46),(-.46,.46)],True,False,.05)) for r in(0,math.pi/4)]; O(c,0,0,.2,False,.06); O(c,0,0,.07)
@d("Circuito")
def _(c):
    for x,ys in[(-.6,(.8,.1,-.3)),(-.3,(.8,.4,-.7)),(0,(.8,-.2,-.86)),(.3,(.8,.2,-.6)),(.6,(.8,.5,-.2))]:
        P(c,[(x,ys[0]),(x,ys[1]),(x*.7,ys[1]-.2),(x*.7,ys[2])],False,False,.06); O(c,x*.7,ys[2],.09); O(c,x,ys[0],.06)
@d("Teia")
def _(c):
    for i in range(8): gira(c,i*math.pi/4,lambda:P(c,[(0,0),(0,-.92)],False,False,.035))
    for r in(.28,.54,.82):
        for i in range(8): a=i*math.pi/4;b=a+math.pi/4;m=a+math.pi/8; fita(c,[(math.sin(a)*r,-math.cos(a)*r),(math.sin(m)*r*.82,-math.cos(m)*r*.82),(math.sin(b)*r,-math.cos(b)*r)],.035)
@d("Rosa dos ventos")
def _(c):
    O(c,0,0,.62,False,.04)
    for i in range(4): gira(c,i*math.pi/2,lambda:(P(c,[(0,0),(0,-.94),(.15,-.15)]),P(c,[(0,-.94),(-.15,-.15),(0,0)],True,False,.03))); gira(c,i*math.pi/2+math.pi/4,lambda:P(c,[(-.09,-.18),(0,-.58),(.09,-.18)]))
d("Faixa")(lambda c:P(c,[(-1.1,-.3),(1.1,-.3),(1.1,.3),(-1.1,.3)])); d("Faixas finas")(lambda c:[P(c,[(-1.1,y-.08),(1.1,y-.08),(1.1,y+.08),(-1.1,y+.08)]) for y in(-.5,-.17,.17,.5)])
d("Zigue-zague")(lambda c:[P(c,[(-1.25+i*.25,y+(.2 if i%2 else -.2)) for i in range(11)],False,False,.12) for y in(-.34,.34)])
@d("Corrente")
def _(c):
    for i in range(-2,3):
        c.save(); c.translate(i*.5,0); c.scale(.36,.24 if i%2==0 else .1); c.new_sub_path(); c.arc(0,0,1,0,7); c.restore(); c.set_line_width(.1); c.stroke()
@d("Pontos")
def _(c): [O(c,x+(.0 if j%2 else .2),y,.1) for j,y in enumerate((-.66,-.33,0,.33,.66)) for x in(-1.0,-.6,-.2,.2,.6,1.0)]
@d("Escamas")
def _(c): [(c.new_sub_path(),c.arc(x+(.25 if j%2 else 0),y,.25,0,math.pi),c.set_line_width(.06),c.stroke()) for j,y in enumerate((-.9,-.65,-.4,-.15,.1,.35,.6)) for x in(-1.0,-.5,0,.5,1.0)]
@d("Espinhos")
def _(c): fita(c,[(-1.1,.1),(-.55,-.1),(0,.1),(.55,-.1),(1.1,.1)],.1); [P(c,[(x-.1,s*.02),(x+.04,s*.5),(x+.1,s*.02)]) for x,s in[(-.8,-1),(-.55,1),(-.25,-1),(0,1),(.25,-1),(.55,1),(.8,-1)]]
@d("Trança")
def _(c):
    A=[(x,.26*math.sin(x*5.7)) for x in np.linspace(-1.1,1.1,30)]; B=[(x,-y) for x,y in A]; fita(c,A,.13); corta(c,lambda:[P(c,[(x-.14,-.12),(x+.14,-.12),(x+.14,.12),(x-.14,.12)]) for x in(-.55,.55)]); fita(c,B,.13); [P(c,[(-1.1,y-.03),(1.1,y-.03),(1.1,y+.03),(-1.1,y+.03)]) for y in(-.5,.5)]
def cic(c,a,b,w=.13): fita(c,[a,((a[0]+b[0])/2+.05,(a[1]+b[1])/2-.04),b],lambda u:w*pt(u*.9+.05))
d("Cicatriz")(lambda c:cic(c,(.42,-.84),(-.4,.84))); d("Cicatriz em X")(lambda c:(cic(c,(.62,-.7),(-.6,.7),.15),cic(c,(-.62,-.7),(.6,.7),.15))); d("Marca de garra")(lambda c:[cic(c,(.3+k,-.76),(-.3+k,.76),.12) for k in(-.42,0,.42)])
@d("Costura")
def _(c): cic(c,(.0,-.86),(.04,.86),.08); [P(c,[(-.17,y+.04),(.2,y-.05)],False,False,.05) for y in np.linspace(-.66,.66,8)]
@d("Queimadura")
def _(c):
    random.seed(5); N=26; P(c,[(math.cos(i*2*math.pi/N)*(.62+random.uniform(-.14,.2)),math.sin(i*2*math.pi/N)*(.56+random.uniform(-.14,.2))) for i in range(N)]); corta(c,lambda:[O(c,random.uniform(-.5,.5),random.uniform(-.45,.45),random.uniform(.05,.14)) for _ in range(13)])
@d("Furo de bala")
def _(c): O(c,0,0,.2); [gira(c,i*.9+.2*(i%2),lambda:P(c,[(-.05,-.24),(.05,-.24),(.02,-.46-.12*(i%3))])) for i in range(7)]
def ramo(c,x,y,a,l,w,n,s):
    if n==0 or l<.08: return
    x2=x+math.sin(a)*l; y2=y-math.cos(a)*l; fita(c,[(x,y),((x+x2)/2+s.uniform(-.05,.05),(y+y2)/2+s.uniform(-.05,.05)),(x2,y2)],lambda u:w*(1-.4*u)); ramo(c,x2,y2,a+s.uniform(-.5,.3),l*.8,w*.7,n-1,s)
    if s.random()<.8: ramo(c,x2,y2,a+s.uniform(.4,1.0),l*.62,w*.55,n-1,s)
    if s.random()<.6: ramo(c,x2,y2,a-s.uniform(.4,1.0),l*.62,w*.55,n-1,s)
@d("Rachadura")
def _(c): s=random.Random(3); [ramo(c,0,0,a,.34,.09,3,s) for a in(.2,1.5,2.7,3.9,5.2)]
@d("Raio na pele")
def _(c): s=random.Random(11); ramo(c,0,.92,0,.42,.1,6,s); ramo(c,0,.5,.7,.3,.06,4,s); ramo(c,0,.5,-.7,.3,.06,4,s)
assert len(D)==64,len(D)
C=128; A=np.zeros((C*8,C*8),'uint8')
for i,(n,f) in enumerate(D):
    s,c=nova(); f(c); s.flush(); st=s.get_stride(); m=np.frombuffer(bytes(s.get_data()),'uint8').reshape(R,st)[:,:R]; b=(m>127).astype('uint8')
    di=cv2.distanceTransform(b,cv2.DIST_L2,5)-cv2.distanceTransform(1-b,cv2.DIST_L2,5)
    di=cv2.resize(di.astype('f4'),(C,C),interpolation=cv2.INTER_AREA); A[i//8*C:i//8*C+C,i%8*C:i%8*C+C]=np.clip(127.5+di*127.5/28,0,255)
import sys,os
cv2.imwrite('/home/claude/super-world/texturas/tinta.png',A)
print('const DESENHOS := ["'+'", "'.join(n for n,_ in D)+'"]')
v=cv2.resize(A,(1536,1536),interpolation=cv2.INTER_LINEAR); v=np.clip((v.astype('f4')-122)*24,0,255).astype('uint8'); cv2.imwrite('/tmp/des.png',255-v)
