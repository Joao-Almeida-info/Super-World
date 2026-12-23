import numpy as np, wave, os
from numpy.random import default_rng
R='/home/claude/super-world/sounds/'; sr=22050
rg=default_rng(7)
T=lambda s: np.arange(int(sr*s))/sr
def bp(x,lo,hi,soft=0.25):
    n=len(x); X=np.fft.rfft(x,2*n); f=np.fft.rfftfreq(2*n,1/sr)+1e-6
    g=1/(1+(lo/f)**(1/soft))/(1+(f/hi)**(1/soft)); return np.fft.irfft(X*g)[:n]
def noise(s): return rg.normal(0,1,int(sr*s))
def reverb(x,s,wet=0.4,dark=2500):
    ir=bp(noise(s),80,dark)*np.exp(-T(s)*6.5/s); ir/=np.sqrt((ir**2).sum())
    n=len(x)+len(ir); y=np.fft.irfft(np.fft.rfft(x,n)*np.fft.rfft(ir,n),n); y[:len(x)]+=x/wet*0.5; return y*wet
def put(o,x,at,g=1.0):
    i=int(at*sr); e=min(len(o),i+len(x)); o[i:e]+=x[:e-i]*g
def thump(f0,f1,s,k=9):
    t=T(s); f=f1+(f0-f1)*np.exp(-t*30); return np.sin(2*np.pi*np.cumsum(f)/sr)*np.exp(-t*k)*np.minimum(1,t*600)
def save(n,x,peak=0.92,fade=0.02,loop=False):
    x=np.asarray(x,float); x=np.tanh(x/np.abs(x).max()*1.25); 
    if not loop:
        k=int(fade*sr); x[-k:]*=np.linspace(1,0,k)
    x=x/np.abs(x).max()*peak
    w=wave.open(R+n+'.wav','wb'); w.setparams((1,2,sr,len(x),'NONE','')); w.writeframes((x*32767).astype('<i2').tobytes()); w.close()
    print(n, round(len(x)/sr,2),'s', os.path.getsize(R+n+'.wav')//1024,'KB')
# coração: tum-tum de dentro do peito
o=np.zeros(int(sr*0.75)); put(o,thump(95,46,0.32,13),0); put(o,bp(noise(0.05),60,260)*np.exp(-T(0.05)*60)*0.5,0); put(o,thump(110,56,0.26,17),0.21,0.72); save('coracao',bp(o,30,420))
# tosse: ar que explode, garganta que raspa, e o resto do ar
def cough(s,f0,wet):
    t=T(s); n=noise(s)
    burst=np.exp(-t*34)*np.minimum(1,t*500)
    body=np.exp(-((t-0.075)/0.055)**2)
    tail=np.where(t>0.11,np.exp(-(t-0.11)*15),0)*0.55
    ph=np.cumsum(f0*(1.15-0.9*t)*(1+0.09*bp(noise(s),5,60)/1.0))/sr
    glot=(np.mod(ph,1)<0.32).astype(float)-0.32
    src=n*(1.15*burst+0.55*body+0.6*tail)+glot*2.4*(0.9*body+0.35*tail)
    y=sum(bp(src,c/1.18,c*1.18,0.12)*g for c,g in [(560,1.0),(1150,0.85),(2500,0.42),(3700,0.22)])+0.12*bp(src,120,300)
    if wet:
        # borbulha na garganta
        am=np.clip(bp(noise(s),14,38)*9,0,1.6); y+=bp(noise(s),240,900)*am*(body+tail)*0.8
    return y
o=np.zeros(int(sr*1.05)); put(o,cough(0.42,150,True),0.0,1.0); put(o,cough(0.40,138,True),0.36,0.82)
t=T(0.35); put(o,bp(noise(0.35),500,2600)*np.sin(np.pi*t/0.35)**2*0.10,0.70)  # puxa o ar de volta
save('tosse',reverb(o,0.35,0.35,4000)[:int(sr*1.25)])
# camisa rasgando: milhares de fios estalando
t=T(0.62); d=np.clip(np.sin(np.pi*np.minimum(1,t/0.62))**0.6,0,1); clicks=(rg.random(len(t))<0.012+0.06*t/0.62)*rg.normal(0,1,len(t))*6
x=(bp(noise(0.62),900,7500)*(0.35+0.65*(bp(noise(0.62),18,70)>0))+bp(clicks,1500,9000)*1.6)*d; save('rasga',x)
# chão rachando sob o pé
def gravel(s,n,lo=500,hi=5000):
    o=np.zeros(int(sr*s))
    for i in range(n):
        a=rg.random()**1.8*s*0.85; l=rg.uniform(0.006,0.035); put(o,bp(noise(l+0.01),lo,rg.uniform(hi*0.4,hi))*np.exp(-T(l+0.01)*3/l),a,rg.uniform(0.2,1)*(1-a/s))
    return o
o=np.zeros(int(sr*0.95)); put(o,thump(120,38,0.5,8),0,1.5); put(o,bp(noise(0.09),200,3200)*np.exp(-T(0.09)*45),0,1.3); put(o,gravel(0.85,60),0.03,1.0); save('pisada',o)
# arquibancada inteira batendo o pé
o=np.zeros(int(sr*1.1))
for i in range(90): put(o,thump(rg.uniform(85,150),rg.uniform(38,60),0.22,rg.uniform(14,24)),abs(rg.normal(0,0.022)),rg.uniform(0.3,1)); put(o,bp(noise(0.05),200,2200)*np.exp(-T(0.05)*70),abs(rg.normal(0,0.028)),0.35)
save('torcida',reverb(o,1.5,0.5,1400)[:int(sr*2.0)],fade=0.3)
# porta: pedra arrastando e abrindo; depois fechando de vez
t=T(1.9); st=bp(noise(1.9),50,420)*(0.5+0.5*np.abs(bp(noise(1.9),7,24))*5)*np.minimum(1,t*9)*np.exp(-t*0.9)
gr=sum(np.sin(2*np.pi*np.cumsum(f*(1+0.05*np.sin(2*np.pi*1.7*t+i))+3*bp(noise(1.9),2,14))/sr)*a for i,(f,a) in enumerate([(92,0.5),(139,0.35),(211,0.2)]))*np.sin(np.pi*np.minimum(1,t/1.6))**1.5
o=st*1.6+gr*0.6; put(o,thump(90,30,1.0,4),0,2.4); save('porta_abre',reverb(o,1.2,0.4,1600)[:int(sr*2.4)],fade=0.4)
o=np.zeros(int(sr*1.2)); put(o,thump(105,29,1.1,4.2),0,2.2); put(o,bp(noise(0.12),120,2600)*np.exp(-T(0.12)*36),0,1.5); put(o,gravel(0.9,22,300,2600),0.10,0.4); save('porta_fecha',reverb(o,2.6,0.55,1100)[:int(sr*3.3)],fade=0.8)
# o que tem do outro lado puxando (laço sem emenda)
s=4.0; n=int(sr*s); X=np.zeros(n//2+1,complex); f=np.fft.rfftfreq(n,1/sr); mag=1/(1+(35/(f+1e-6))**3)/(1+(f/260)**1.5); X=mag*np.exp(2j*np.pi*rg.random(len(f))); x=np.fft.irfft(X,n)
m2=1/(1+(500/(f+1e-6))**4)/(1+(f/1500)**4); y=np.fft.irfft(m2*np.exp(2j*np.pi*rg.random(len(f))),n); t=np.arange(n)/sr
x=x/np.abs(x).max()+0.55*y/np.abs(y).max()*(0.55+0.45*np.sin(2*np.pi*t*0.5)); save('suga',x,0.8,loop=True)
# panela fervendo (laço): borbulha e tampa batendo
o=np.zeros(int(sr*3.0)); N=len(o)
def wrap(x,at,g):
    i=int(at*sr); idx=(np.arange(len(x))+i)%N; np.add.at(o,idx,x*g)
for i in range(75):
    l=rg.uniform(0.03,0.07); t=T(l); f0=rg.uniform(260,620); wrap(np.sin(2*np.pi*np.cumsum(f0*(1+2.2*t/l))/sr)*np.sin(np.pi*t/l),rg.random()*3,rg.uniform(0.1,0.5))
for i in range(16):
    t=T(0.09); wrap(sum(np.sin(2*np.pi*f*t)*a for f,a in [(1720,1),(2870,0.6),(4310,0.35)])*np.exp(-t*60),rg.random()*3,rg.uniform(0.05,0.16))
save('ferve',o,0.6,loop=True)
# pano pousando
t=T(0.55); save('pano',bp(noise(0.55),500,5200)*(np.exp(-((t-0.14)/0.09)**2)+0.55*np.exp(-((t-0.36)/0.06)**2)),0.55)
# cocô de passarinho
o=np.zeros(int(sr*0.28)); t=T(0.10); put(o,np.sin(2*np.pi*np.cumsum(1500*np.exp(-t*16)+240)/sr)*np.exp(-t*30),0,0.7); put(o,bp(noise(0.12),300,2300)*np.exp(-T(0.12)*32),0.02,1.4); put(o,cough(0.1,300,True)*0,0); save('splat',o)
# visor e máquinas perdendo força
t=T(1.3); f=520*np.exp(-t*2.6)+38; ph=2*np.pi*np.cumsum(f)/sr; save('desliga',(np.sin(ph)+0.45*np.sign(np.sin(ph*0.5))*0.6+0.3*np.sin(3*ph))*np.exp(-t*2.1)+0.05*noise(1.3)*np.exp(-t*9),0.7)
# raio comprido da transformação
t=T(0.7); g=(rg.random(len(t))<0.02).astype(float)*rg.normal(0,1,len(t)); buz=np.sign(np.sin(2*np.pi*100*t+1.5*np.sin(2*np.pi*37*t)))*(bp(noise(0.7),12,50)>0.0); save('raio',(bp(g*7,1200,9500)*1.4+bp(buz+noise(0.7)*0.5,900,6500)*0.55)*np.exp(-t*3.6))
# cabelo e corpo virando outra forma: sobe e estoura
t=T(1.15); f=70*np.exp(t*2.0); ph=2*np.pi*np.cumsum(f)/sr; sw=(np.sin(ph)+0.5*np.sin(2.01*ph)+0.35*np.sin(3.02*ph))*(t/1.15)**1.6+bp(noise(1.15),400,6000)*(t/1.15)**3*0.6
o=np.zeros(int(sr*2.4)); put(o,sw,0,0.8); put(o,thump(130,32,1.1,3.6),1.12,2.4); put(o,bp(noise(1.0),150,6500)*np.exp(-T(1.0)*6),1.12,1.1); save('vira',reverb(o,0.9,0.4,5000)[:int(sr*2.5)],fade=0.4)
# moeda; pedra enorme caindo; máquina soltando vapor; tapa na rajada
t=T(0.7); o=np.zeros(int(sr*0.9))
for a,g in [(0,1),(0.11,0.55),(0.19,0.35),(0.25,0.22)]: put(o,sum(np.sin(2*np.pi*f*t)*k*np.exp(-t*d) for f,k,d in [(3120,1,11),(4870,0.7,15),(7230,0.4,22)]),a,g)
save('moeda',o,0.55)
o=np.zeros(int(sr*1.6)); put(o,thump(85,27,1.3,4),0,2.4); put(o,bp(noise(0.15),80,1800)*np.exp(-T(0.15)*25),0,1.5); put(o,gravel(1.4,90,250,3000),0.05,0.9); save('pedrao',reverb(o,0.8,0.4,1800)[:int(sr*2.0)],fade=0.3)
t=T(0.9); save('vapor',bp(noise(0.9),1500,8500)*np.minimum(1,t*40)*np.exp(-t*4.2),0.6)
o=np.zeros(int(sr*0.7)); put(o,bp(noise(0.06),700,7000)*np.exp(-T(0.06)*80),0,1.7); put(o,thump(260,60,0.4,10),0,1.2); t=T(0.6); put(o,np.sin(2*np.pi*np.cumsum(900*np.exp(-t*4)+120)/sr)*np.exp(-t*7),0.02,0.5); save('tapa',o)
