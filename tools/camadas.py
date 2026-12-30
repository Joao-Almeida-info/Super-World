# Sons em camadas dos golpes grandes: gravações CC0 que já estão no jogo + síntese. Cada camada tem hora, tom e volume.
# python3 tools/camadas.py  ->  sounds/gr_*.ogg. Confere volume (RMS), pico e a hora do ataque.
import numpy as np, subprocess, os
from scipy import signal
SR=44100; R=np.random.default_rng(3); D=os.path.join(os.path.dirname(__file__),'..','sounds')
def le(n):
    b=subprocess.run(['ffmpeg','-v','error','-i',f'{D}/{n}','-f','f32le','-ac','1','-ar',str(SR),'-'],capture_output=True).stdout
    return np.frombuffer(b,np.float32).astype(float)
def tom(x,k): return np.interp(np.arange(0,len(x)-1,k),np.arange(len(x)),x)      # k<1 grave e comprido
def fil(x,t,f): return signal.sosfilt(signal.butter(2,np.array(f)/(SR/2),t,output='sos'),x)
def env(n,a,d,s=1.0):
    t=np.arange(int(n*SR))/SR; return np.minimum(1,t/max(a,1e-4))*np.exp(-np.maximum(0,t-a)/d)**s
def seno(n,f0,f1,q,a=.004,d=.3):
    t=np.arange(int(n*SR))/SR; f=f1+(f0-f1)*np.exp(-t/q); return np.sin(2*np.pi*np.cumsum(f)/SR)*env(n,a,d)
def ruido(n,lo,hi,a,d): return fil(R.standard_normal(int(n*SR)),'bandpass',[lo,hi])*env(n,a,d)
def varre(n,f0,f1,a,d,larg=.5):
    # ar que muda de cor: bandas somadas, cada uma acende na sua hora
    t=np.arange(int(n*SR))/SR; o=np.zeros(len(t)); w=R.standard_normal(len(t))
    for i in range(14):
        c=f0*(f1/f0)**(i/13); g=np.exp(-((t/n-i/13)/.13)**2); o+=fil(w,'bandpass',[c*(1-larg/2),c*(1+larg/2)])*g
    return o*env(n,a,d)
def sat(x,k): return np.tanh(x*k)/np.tanh(k)
def soma(n,cam):
    o=np.zeros(int(n*SR))
    for t,db,x in cam:
        x=x/(np.abs(x).max()+1e-9)*10**(db/20); i=int(t*SR); m=min(len(x),len(o)-i); o[i:i+m]+=x[:m]
    return o
def sala(x,n=1.4,q=.22,db=-16,corte=3800):
    ir=fil(R.standard_normal(int(n*SR)),'lowpass',corte)*np.exp(-np.arange(int(n*SR))/SR/q)
    w=signal.fftconvolve(x,ir)[:len(x)]; return x+w/(np.abs(w).max()+1e-9)*10**(db/20)*np.abs(x).max()
def salva(nome,x,ataque=None,rms=-14.0):
    x=fil(x,'highpass',28); x=sat(x/np.abs(x).max(),1.6)
    f=int(.06*SR); x[-f:]*=np.linspace(1,0,f)
    # volume pelo trecho mais forte de 300 ms, sem passar do teto
    j=int(.3*SR); r=np.sqrt(np.convolve(x**2,np.ones(j)/j,'valid').max()); g=10**(rms/20)/r
    x=x*g; p=np.abs(x).max()
    if p>.89: x=sat(x/p,1.4)*.89
    r=np.sqrt(np.convolve(x**2,np.ones(j)/j,'valid').max())
    e=np.abs(x); bate=np.argmax(np.convolve(e,np.ones(220)/220,'same'))/SR
    subprocess.run(['ffmpeg','-v','error','-y','-f','f32le','-ar',str(SR),'-ac','1','-i','-','-c:a','libvorbis','-q:a','5',f'{D}/{nome}.ogg'],input=x.astype(np.float32).tobytes(),check=True)
    print(f'{nome:14s} {len(x)/SR:4.2f}s  forte {20*np.log10(r):6.1f} dB  pico {20*np.log10(np.abs(x).max()):5.1f} dB  auge em {bate:4.2f}s' + (f'  (era para ser {ataque})' if ataque is not None else ''))

boom=le('boom.wav'); crk=[le(f'crack_{i}.ogg') for i in (1,2,3)]; ped=[le(f'pedrao_{i}.ogg') for i in (1,2,3)]
pq=[le(f'pau_quebra_{i}.ogg') for i in (1,2)]; pau=[le(f'pau_{i}.ogg') for i in (1,2,3)]; ras=[le(f'rasga_{i}.ogg') for i in (1,2)]
tro=le('trovao_1.ogg'); imp=le('an_impacto.wav'); cor=[le(f'lam_corte_{i}.wav') for i in (1,2,3)]; toq=le('lam_toque_1.wav'); spl=le('splat_1.ogg'); mer=le('mergulho_1.ogg')

# NANQUIM: o corte. Aço saindo + fio agudo que fica no ar + sucção: depois dele, nada
c=soma(1.0,[(0,-3,tom(cor[0],.8)),(.01,-7,tom(cor[1],.55)),(0,-9,varre(.30,900,9000,.01,.10)),(.05,-14,seno(.9,3400,3120,.3,.01,.28)),(.05,-19,seno(.9,5150,4700,.3,.01,.22)),(.10,-13,varre(.8,2600,140,.35,.4)),(0,-8,seno(.35,190,60,.05,.002,.09))])
salva('gr_risco',sala(c,1.0,.18,-20),0.0,-17)
# NANQUIM: o mundo se abre. Vácuo curto, estalo, grave que afunda, rasgo, estilhaços, cauda
cam=[(0,-15,varre(.10,300,5000,.09,.05)),(.09,-2,seno(1.6,150,33,.09,.002,.42)),(.09,-5,sat(ruido(.5,60,900,.001,.09),3)),(.09,-6,tom(boom,.72)),(.09,-8,crk[0]),(.10,-9,tom(ras[0],.62)),(.13,-12,tom(ras[1],.8)),(.10,-13,ruido(.12,3000,12000,.001,.02)),(.10,-9,tom(imp,.8))]
for i in range(16): cam.append((.16+.62*(i/16)**1.4+R.random()*.03,-19-i*.55,tom(crk[i%3],1.3+R.random()*.9)[:int(.25*SR)]))
cam.append((.35,-17,tom(tro,.8)[int(.2*SR):int(2.6*SR)]))
salva('gr_abre',sala(soma(2.4,cam),1.6,.35,-15),.10,-11)
# MACHADO: o ar que ele empurra (0,24 s antes) e depois madeira, terra e chão
c=varre(.42,70,520,.24,.10)*1.0
salva('gr_vento',soma(.6,[(0,-2,c),(.04,-9,varre(.36,500,2400,.22,.06)),(.0,-8,seno(.5,38,74,-1.0 if False else .3,.2,.12))]),.24,-14)
cam=[(0,-2,seno(1.8,120,30,.11,.002,.5)),(0,-4,tom(ped[0],.55)),(.004,-6,tom(pq[0],.60)),(.02,-9,tom(pq[1],.8)),(0,-6,sat(ruido(.4,80,1500,.001,.06),3)),(.03,-10,tom(boom,.62)),(.0,-12,ruido(.05,2500,9000,.0005,.012))]
for i in range(12): cam.append((.22+R.random()*1.0,-20-R.random()*7,tom(ped[i%3],1.5+R.random())[:int(.4*SR)]))
for i in range(4): cam.append((.30+i*.17+R.random()*.05,-19-i*2,tom(pau[i%3],.7+.1*i)))
salva('gr_machado',sala(soma(2.2,cam),1.5,.30,-14),0.0,-11)
# TINTA: a gota no fundo de um poço, e a mancha que cresce até tomar tudo (1,43 s até o preto)
n=1.75; t=np.arange(int(n*SR))/SR; cres=(t/1.43).clip(0,1)**2.2*np.where(t>1.43,np.exp(-(t-1.43)/.07),1)
liq=fil(R.standard_normal(len(t)),'bandpass',[60,420])*cres*(1+.5*np.sin(2*np.pi*(7+9*t)*t)); fio=fil(R.standard_normal(len(t)),'bandpass',[1200,5200])*cres**2
cam=[(0,-5,seno(.5,900,240,.03,.002,.10)),(.0,-6,seno(1.2,95,42,.12,.004,.4)),(0,-14,tom(spl,.7)),(.05,-3,liq),(.05,-16,fio),(.05,-4,np.sin(2*np.pi*np.cumsum(34+30*(t/n)**2)/SR)*cres)]
for i in range(14): cam.append((.2+1.2*(i/14)**.7,-26+i*.8,tom(mer,1.3+R.random()*.8)[:int(.3*SR)]))
salva('gr_tinta',sala(soma(1.9,cam),1.6,.4,-15),1.43,-14)
# PAPEL: folha enorme rasgando de ponta a ponta, em estalos cada vez mais juntos
cam=[(0,-6,seno(.5,110,40,.08,.002,.15)),(0,-3,tom(ras[0],.5)),(.10,-5,tom(ras[1],.58)),(.30,-7,tom(ras[0],.72)),(.02,-9,varre(.9,700,5200,.05,.45))]
for i in range(60):
    q=.02+.80*(i/60)**.8; cam.append((q+R.random()*.008,-15-R.random()*8,ruido(.03,1500+R.random()*1500,7500,.0008,.006)))
cam.append((.55,-13,varre(.6,2200,220,.10,.22)))
salva('gr_papel',sala(soma(1.35,cam),.7,.12,-22),0.0,-13)
