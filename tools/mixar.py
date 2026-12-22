# Monta os efeitos do jogo em camadas, a partir de gravações CC0.
# Uso: python3 tools/mixar.py <pasta com as gravações>. Fontes em sounds/CREDITOS.txt
import sys,subprocess,wave,os
import numpy as np
SR=32000; RAW=sys.argv[1]; OUT='sounds/'
rng=np.random.default_rng(3); C={}
def ld(n):
    if n not in C:
        p=subprocess.run(['ffmpeg','-v','error','-i',f'{RAW}/{n}','-ac','1','-ar',str(SR),'-f','f32le','-'],capture_output=True).stdout
        x=np.frombuffer(p,np.float32).astype(float); i=np.where(abs(x)>.012*max(abs(x).max(),1e-6))[0]
        x=x[i[0]:i[-1]+1] if len(i) else x; C[n]=x/max(abs(x).max(),1e-6)
    return C[n]
def pitch(x,p):
    if np.isscalar(p): return np.interp(np.arange(0,len(x)-1,p),np.arange(len(x)),x)
    pos=np.cumsum(np.interp(np.linspace(0,1,int(len(x)/np.mean(p))),np.linspace(0,1,len(p)),p)); pos=pos[pos<len(x)-1]
    return np.interp(pos,np.arange(len(x)),x)
def filt(x,lo=0,hi=1e9):
    F=np.fft.rfft(x,len(x)+SR//4); f=np.fft.rfftfreq(len(x)+SR//4,1/SR)
    return np.fft.irfft(F/(1+(lo/np.maximum(f,1))**4)**.5/(1+(f/hi)**4)**.5)[:len(x)]
def env(x,a=.002,d=None,end=.04):
    n=len(x); t=np.arange(n)/SR; e=np.minimum(1,t/max(a,1e-4))
    if d: e=e*np.exp(-t/d)
    return x*e*np.minimum(1,(n-np.arange(n))/(end*SR))
def mix(L,dur):
    y=np.zeros(int(dur*SR))
    for x,g,t in L:
        i=int(t*SR); m=min(len(x),len(y)-i)
        if m>0: y[i:i+m]+=x[:m]*g
    return y
def verb(x,amt=.18,t=.5):
    n=int(t*SR); ir=rng.normal(size=n)*np.exp(-np.arange(n)/SR/(t/5)); ir=filt(ir,250,4200); ir/=np.sqrt((ir**2).sum())
    N=len(x)+n; w=np.fft.irfft(np.fft.rfft(x,N)*np.fft.rfft(ir,N),N)
    return np.pad(x,(0,n))*1.0+w*amt
def tone(f0,f1,d,dec):
    t=np.arange(int(d*SR))/SR; f=f1+(f0-f1)*np.exp(-t*18); return np.sin(2*np.pi*np.cumsum(f)/SR)*np.exp(-t/dec)
def save(n,x,drive=1.6,peak=.95,end=.03):
    x=np.tanh(x/max(abs(x).max(),1e-6)*drive); x=x/abs(x).max()*peak
    k=int(end*SR); x[-k:]*=np.linspace(1,0,k)
    w=wave.open(OUT+n+'.wav','wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x*32767).astype('<i2').tobytes()); w.close()
    r=np.sqrt((x**2).mean()); print(f'{n:12s}{len(x)/SR:5.2f}s rms {20*np.log10(r):6.1f} dB')
def loop(x,d,cf=.35):
    n=int(d*SR); c=int(cf*SR); x=np.resize(x,n+c); f=np.linspace(0,1,c); y=x[:n].copy(); y[:c]=x[:c]*np.sqrt(f)+x[n:n+c]*np.sqrt(1-f); return y
def saveloop(n,x,drive=1.2,peak=.8):
    x=np.tanh(x/abs(x).max()*drive); x=x/abs(x).max()*peak
    w=wave.open(OUT+n+'.wav','wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x*32767).astype('<i2').tobytes()); w.close(); print(n,'loop',len(x)/SR)
P='impactPunch_'
# socos: estalo seco no ataque, carne no meio, grave embaixo
def punch(a,b,p,low,crunch): return mix([(env(filt(ld('swish-hard.wav'),900),d=.05),.35,0),(pitch(ld(a),p),1.0,.018),(pitch(ld(b),p*1.25),.6,.02),(env(filt(pitch(ld('explosionCrunch_000.ogg'),1.5),700),d=.06),crunch,.018),(tone(190,low,.22,.06),.8,.018)],.42)
save('hit',verb(punch(P+'medium_001.ogg',P+'heavy_002.ogg',1.1,75,.45),.1,.25),2.6)
save('hit2',verb(punch(P+'medium_003.ogg',P+'heavy_004.ogg',.98,68,.5),.1,.25),2.6)
save('heavy',verb(mix([(punch(P+'heavy_000.ogg',P+'heavy_004.ogg',.82,48,.8),1,0),(env(ld('cinematic-slam-big.wav'),d=.35),.75,.015),(env(filt(ld('bfh1_rock_breaking_02.ogg'),500),d=.2),.35,.03),(tone(120,38,.6,.2),.8,.015)],1.0),.22,.6),2.8)
save('whoosh',mix([(ld('whoosh-fast-hard.wav'),1,0),(pitch(ld('swish-medium.wav'),.9),.6,.03)],.3),1.4,.75)
save('dodge',mix([(ld('zip-in-hard.wav'),.7,0),(ld('whoosh-fast-hard.wav'),1,.05)],.4),1.4,.8)
save('teleport',mix([(pitch(ld('zip-out-hard.wav'),1.35),1,0),(pitch(ld('teleport_01.ogg'),1.7),.5,.01),(env(filt(ld('electrobolt_strong.ogg'),1500),d=.09),.5,.02),(ld('swish-hard.wav'),.7,.09)],.42),1.8,.85)
save('block',verb(mix([(ld(P+'medium_003.ogg'),1,0),(pitch(ld('impactMetal_heavy_004.ogg'),.7),.5,0),(tone(160,90,.2,.05),.6,0)],.35),.12,.25),2.2,.85)
save('boom',verb(mix([(ld('rocket_strong_explosion.ogg'),.9,0),(ld('boom-hit-strong.wav'),1,0),(ld('lowFrequency_explosion_000.ogg'),.8,0),(filt(ld('cinematic-thunder-big.wav'),60,3000),.5,.05),(ld('bfh1_rock_falling_03.ogg'),.25,.35)],2.3),.2,.9),2.8)
save('crack',mix([(ld('bfh1_rock_breaking_01.ogg'),1,0),(pitch(ld('bfh1_rock_breaking_02.ogg'),.75),.9,.04),(env(ld('lowFrequency_explosion_001.ogg'),d=.25),.7,0),(ld('bfh1_rock_falling_03.ogg'),.5,.3)],1.3),2.2)
save('blast',mix([(ld('plasmagun_strong1.ogg'),.8,0),(pitch(ld('electrobolt_strong.ogg'),1.2),.45,0),(ld('whoosh-fast-hard.wav'),.8,.02),(tone(420,70,.35,.09),.9,0)],.6),2.2,.9)
save('zap',mix([(env(ld('electrobolt_strong.ogg'),d=.16),1,0),(env(filt(ld('sfx100v2_thunder_01.ogg'),900),d=.1),.6,0)],.45),2.2,.85)
save('sonic',verb(mix([(ld('boom-hit-strong.wav'),1,.03),(ld('whoosh-slow-hard.wav'),.8,0),(env(ld('cinematic-thunder-big.wav'),d=.5),.7,.03)],1.6),.25,.9),2.6)
save('warn',mix([(pitch(ld('forceField_001.ogg'),2.0),.7,0),(tone(1500,1250,.22,.07),.4,0)],.28),1.4,.7)
save('beamcharge',mix([(pitch(ld('riser-2s-strong.wav'),2.2),.9,0),(pitch(ld('laser_strong_hum.ogg'),np.linspace(.8,1.7,20)),.6,0),(ld('forceField_001.ogg'),.4,.1)],1.0),1.8,.85)
# estouro da aura: pancada, vento que abre e trovão
save('kistart',verb(mix([(ld('reverse-whoosh-short-strong.wav'),.35,0),(ld('boom-drop-strong.wav')[:SR*2],1,.12),(ld('whoosh-slow-hard.wav'),.9,.1),(env(filt(ld('sfx100v2_thunder_01.ogg'),250),d=.45),.7,.12),(pitch(ld('thrusterFire_003.ogg'),1.3)[:SR],.5,.15)],1.9),.2,.8),2.6)
# aura contínua: fogo de turbina que pulsa, com grave e estalos elétricos
n=int(3.4*SR); t=np.arange(n)/SR
flut=.72+.28*np.sin(2*np.pi*9*t)*(.7+.3*np.sin(2*np.pi*1.0*t))
a=np.resize(pitch(ld('thrusterFire_003.ogg'),1.15),n)*flut+.55*np.resize(ld('spaceEngineLow_001.ogg'),n)+.4*np.resize(filt(ld('wind-loop-3.ogg'),400),n)*flut[::-1]
h=np.resize(filt(ld('electrobolt_hum.ogg'),500),n)
for s in rng.uniform(.4,2.9,7):
    i=int(s*SR); z=env(filt(ld('electrobolt_strong.ogg'),1400),d=.05)[:3000]; a[i:i+3000]+=z*rng.uniform(.25,.6)
saveloop('charge',loop(a+.22*h,3.0),1.7,.85)
w=np.resize(ld('wind-loop-1.ogg'),n)+.8*np.resize(pitch(ld('wind-loop-3.ogg'),1.4),n)+.25*np.resize(filt(ld('thrusterFire_000.ogg'),0,500),n)
saveloop('wind',loop(w,3.0),1.3,.8)
b=np.resize(pitch(ld('laser_strong_hum.ogg'),.8),n)*.7+np.resize(ld('thrusterFire_000.ogg'),n)*.8+np.resize(pitch(ld('spaceEngineLow_001.ogg'),1.6),n)*.6
b*=.8+.2*np.sin(2*np.pi*14*t); saveloop('beam',loop(b,2.5),2.2,.9)
saveloop('fire',loop(np.resize(ld('fire_loop.ogg'),n),2.6),1.1,.7)
# vozes: garganta de gente, dobrada e com sala
def vox(L,dur,dr=2.0,rv=.16): return verb(mix(L,dur),rv,.45),dr
def shout(n,f,p,dur,extra=[]):
    x=ld(f); y,d=vox([(pitch(x,p),1,0),(pitch(x,np.asarray(p)*.97 if not np.isscalar(p) else p*.97),.45,.012)]+extra,dur); save(n,filt(y,110,9000),d,.92)
shout('voz_golpe1','jump_1.ogg',1.0,.4)
shout('voz_golpe2','wj_1.ogg',1.0,.5)
shout('voz_golpe3','dash_2.ogg',.98,.65)
shout('voz_dor1','pain50.ogg',1.0,.6)
shout('voz_dor2','pain75.ogg',1.0,.6)
f=ld('falldeath.ogg'); f=f[:int(1.7*SR)]
def longo(n,p,dur,g=.0):
    y=mix([(pitch(f,p),1,0),(pitch(f,np.asarray(p)*.965),.55,.018),(pitch(f,np.asarray(p)*1.012),.35,.03),(env(ld('sfx100v2_thunder_01.ogg'),d=.8),g,.05)],dur)
    save(n,filt(verb(y,.24,.8),120,9000),2.6,.93,.25)
longo('voz_ki',[.86,.9,.98,1.08,1.2],1.9,.12)
longo('voz_impeto',[.8,.84,.95,1.12,1.32],2.1,.35)
longo('voz_onda',[1.0,1.05,1.12,1.2],1.5,.1)
