# Sons das reações de anime, todos sintetizados aqui (nada baixado). Uso: python3 tools/sons_anime.py
import numpy as np, wave
SR=44100; rng=np.random.default_rng(3)
T=lambda d: np.arange(int(d*SR))/SR
def save(n,x,p=.8):
    x=x/np.abs(x).max()*p; k=int(.02*SR); x[-k:]*=np.linspace(1,0,k)
    w=wave.open('sounds/an_%s.wav'%n,'wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x*32767).astype('<i2').tobytes()); w.close()
def rev(x,d=1.2,mix=.3,lp=5000):
    n=int(d*SR); h=rng.standard_normal(n)*np.exp(-np.arange(n)/SR*5/d); f=np.fft.rfftfreq(n,1/SR); h=np.fft.irfft(np.fft.rfft(h)/(1+(f/lp)**2),n); h/=np.sqrt((h**2).sum())
    L=len(x)+n; y=np.fft.irfft(np.fft.rfft(x,L)*np.fft.rfft(h,L),L); o=np.zeros(L); o[:len(x)]=x; return o+y*mix
def put(o,x,t,g=1.):
    i=int(t*SR); m=min(len(x),len(o)-i); o[i:i+m]+=x[:m]*g
def piano(f,d,br=1.):
    t=T(d); y=np.zeros_like(t)
    for h in range(1,12):
        fh=f*h*np.sqrt(1+.0004*h*h)
        if fh<SR/2: y+=np.sin(6.2832*fh*t+h)*np.exp(-t*(1.1+.55*h))/h**(1.5/br)
    a=rng.standard_normal(len(t))*np.exp(-t*160)*.12; return (y+a)*np.minimum(1,t/.002)
def sino(f,d,k=5.):
    t=T(d); return sum(a*np.sin(6.2832*f*r*t)*np.exp(-t*k*q) for r,a,q in((1,1,1),(2.76,.45,1.7),(5.4,.22,2.8),(8.9,.10,4)))*np.minimum(1,t/.001)
# gaan: acorde torto e grave de piano
o=np.zeros(int(1.9*SR))
for f in(98,104,147,155.6,207.6,311): put(o,piano(f,1.9,1.35),rng.uniform(0,.012))
t=T(.5); put(o,np.sin(6.2832*(60*t+18*(1-np.exp(-t*20))))*np.exp(-t*7),0,1.6); save('susto',rev(o,1.6,.4,3500),.9)
# zuun: o chão some
t=T(1.7); f=150*np.exp(-t*1.1)+34; y=np.sin(6.2832*np.cumsum(f)/SR)*(1+.35*np.sin(6.2832*6*t))*np.exp(-t*1.5)*np.minimum(1,t/.04); y+=.35*np.sin(6.2832*np.cumsum(f*1.06)/SR)*np.exp(-t*1.8); save('pavor',rev(y,1.2,.3,900),.85)
# gota
t=T(.34); f=520+900*np.exp(-t*11); y=np.sin(6.2832*np.cumsum(f)/SR)*np.exp(-t*9)*np.minimum(1,t/.004); o=np.zeros(int(.6*SR)); put(o,y,0); t=T(.10); put(o,np.sin(6.2832*np.cumsum(700+2600*t/.1)/SR)*np.exp(-t*38),.24,.9); save('gota',rev(o,.5,.25),.6)
# veia: dois estalos esticados
o=np.zeros(int(.5*SR))
for a,g in((0,1),(.085,.85)):
    t=T(.075); y=np.sign(np.sin(6.2832*np.cumsum(420+5200*t)/SR))*np.exp(-t*30)*.6+rng.standard_normal(len(t))*np.exp(-t*110); put(o,y,a,g)
save('veia',rev(o,.35,.22),.7)
# kira: brilhos subindo
o=np.zeros(int(1.6*SR))
for i,s in enumerate((0,4,7,11,14,19,23,26)): put(o,sino(1318.5*2**(s/12),.9,6),.055*i,.55+.06*i)
save('brilho',rev(o,1.3,.45,9000),.55)
# shiin: silêncio constrangido, com o bloco de madeira no fim
t=T(1.7); y=(np.sin(6.2832*3140*t)+.6*np.sin(6.2832*3155*t))*np.sin(np.pi*np.minimum(t/1.5,1))**1.4*.10; o=np.zeros(int(2.1*SR)); put(o,y,0); t=T(.22); put(o,(np.sin(6.2832*np.cumsum(620-300*t/.22)/SR)+.4*np.sin(6.2832*1240*t))*np.exp(-t*28),1.42,.55); save('vacuo',rev(o,.7,.3),.55)
# don: tambor com prato
t=T(1.0); y=np.sin(6.2832*np.cumsum(52+130*np.exp(-t*26))/SR)*np.exp(-t*5); n=rng.standard_normal(int(1.3*SR)); F=np.fft.rfft(n); fr=np.fft.rfftfreq(len(n),1/SR); F*=(fr>2500)*np.minimum(1,9000/np.maximum(fr,1)); n=np.fft.irfft(F,len(n)); n/=np.abs(n).max(); n*=np.exp(-T(1.3)*4); o=np.zeros(int(1.4*SR)); put(o,y,0,1.5); put(o,n,0,.55); save('impacto',rev(o,.9,.25),.95)
# conta: ábaco de madeira
o=np.zeros(int(1.5*SR)); a=0
while a<1.35:
    f=rng.choice([1180,1390,1560,1870]); t=T(.05); put(o,(np.sin(6.2832*f*t)+.5*np.sin(6.2832*f*2.4*t))*np.exp(-t*95),a,rng.uniform(.5,1)); a+=rng.uniform(.045,.10)
save('conta',rev(o,.3,.15),.5)
# flor: glissando de harpa
o=np.zeros(int(1.9*SR)); sc=[0,2,4,7,9]
for i in range(16):
    f=392*2**((sc[i%5]+12*(i//5))/12); t=T(1.1); put(o,sum(np.sin(6.2832*f*h*t)*np.exp(-t*(3+1.6*h))/h**1.4 for h in range(1,7))*np.minimum(1,t/.002),.028*i,.5+.02*i)
save('flor',rev(o,1.3,.4,8000),.6)
# batida que vai parando, uma por arquivo: grave de verdade, para caixa de celular também
o=np.zeros(int(.75*SR))
for a,g,f0 in((0,1,58),(.19,.72,50)):
    t=T(.30); y=np.sin(6.2832*np.cumsum(f0+70*np.exp(-t*40))/SR)*np.exp(-t*13); y+=.35*np.sin(6.2832*f0*2.9*t)*np.exp(-t*24); put(o,y,a,g)
save('batida',rev(o,.4,.18,700),.95)
# zumbido no ouvido depois da explosão
t=T(5.5); y=(np.sin(6.2832*4180*t)+.4*np.sin(6.2832*4210*t))*np.exp(-t*.62)*np.minimum(1,t/.05); save('zumbido',y,.28)
