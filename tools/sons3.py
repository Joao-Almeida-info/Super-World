exec(open('/tmp/sons.py').read().split('# coração')[0])
def rd(n):
    w=wave.open('/tmp/sfx/w/'+n+'.wav'); x=np.frombuffer(w.readframes(w.getnframes()),'<i2').astype(float)/32768; return x/ (np.abs(x).max()+1e-9)
def own(n):
    w=wave.open(R+n+'.wav'); return np.frombuffer(w.readframes(w.getnframes()),'<i2').astype(float)/32768
def seg(x,a,b,fi=0.008,fo=0.06):
    y=x[int(a*sr):int(b*sr)].copy(); y/=np.abs(y).max()+1e-9; k=int(fi*sr); y[:k]*=np.linspace(0,1,k); k=int(fo*sr); y[-k:]*=np.linspace(1,0,k); return y
def pitch(x,r): n=int(len(x)/r); return np.interp(np.arange(n)*r,np.arange(len(x)),x)
def env(n,x):
    k=int(sr*0.05); e=np.sqrt((x[:len(x)//k*k].reshape(-1,k)**2).mean(1)); m=e.max(); print(n,''.join(' .:-=+*#%@'[min(9,int(v/m*9.99))] for v in e))
sick=rd('3-146873-A-24'); wet=rd('4-171396-A-24'); env('sick',sick); env('wet',wet); env('riso',rd('3-119459-A-26')); env('riso mulher',rd('1-72695-A-26')); env('riso mulher2',rd('3-118487-A-26')); env('ferve',rd('water_boiling'))
save('tosse',seg(sick,0.22,1.05))
save('tosse2',seg(wet,3.38,4.40,0.01,0.12))
save('risadinha',bp(seg(rd('3-119459-A-26'),0.17,0.98,0.02,0.1),90,6000),0.6)
o=np.zeros(int(sr*1.2)); put(o,thump(120,38,0.5,8),0,1.2); put(o,rd('stomp_01'),0,0.8); put(o,rd('bfh1_rock_breaking_02'),0.02,0.75); save('pisada',o,fade=0.2)
o=np.zeros(int(sr*2.0)); put(o,thump(85,27,1.3,4),0,1.9); put(o,rd('slam_07'),0,0.9); put(o,pitch(rd('bfh1_rock_falling_03'),0.7),0.02,1.0); put(o,rd('bfh1_rock_breaking_01'),0.10,0.7); save('pedrao',reverb(o,0.8,0.35,2500)[:int(sr*2.2)],fade=0.3)
a=own('porta_abre'); put(a,pitch(rd('bfh1_rock_breaking_01'),0.6),0.0,0.8); put(a,pitch(rd('bfh1_rock_falling_03'),0.65),0.5,0.6); save('porta_abre',a,fade=0.3)
o=np.zeros(int(sr*1.4)); put(o,thump(105,29,1.1,4.2),0,2.0); put(o,pitch(rd('slam_06'),0.62),0,1.4); put(o,pitch(rd('slam_04'),0.7),0.01,1.0); put(o,rd('sfx100v2_stones_02'),0.28,0.35); save('porta_fecha',reverb(o,2.6,0.5,1400)[:int(sr*3.3)],fade=0.8)
b=rd('water_boiling'); n=int(3.5*sr); k=int(0.4*sr); y=b[:n].copy(); y[:k]=y[:k]*np.sqrt(np.linspace(0,1,k))+b[n:n+k]*np.sqrt(np.linspace(1,0,k)); save('ferve',y,0.7,loop=True)
save('moeda',rd('item_coins_02'),0.6)
s=rd('slime_03'); save('splat',np.concatenate([own('splat')[:int(0.02*sr)]*0,s[:int(0.45*sr)]]),fade=0.05)
r=own('rasga'); p=rd('paper_02'); q=pitch(p,0.75); put(r,q[:len(r)],0,0.7); save('rasga',r)
save('risada_dela',bp(seg(rd('3-118487-A-26'),1.0,3.0,0.02,0.2),120,8000),0.8)
