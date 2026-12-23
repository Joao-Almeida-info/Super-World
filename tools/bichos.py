# bichos e tempo: recortes de gravações CC0 (Freesound, via ESC-50) em /tmp/bichos
import wave, numpy as np
R='/home/claude/super-world/sounds/'
def rd(f):
    w=wave.open('/tmp/bichos/'+f+'.wav'); x=np.frombuffer(w.readframes(w.getnframes()),'<i2').astype(float)/32768; return x-x.mean()
def half(x):   # 44,1 -> 22,05 kHz com filtro simples
    k=np.hanning(9); k/=k.sum(); return np.convolve(x,k,'same')[::2]
def save(n,x,g=0.8,fi=0.005,fo=0.05,loop=0.0):
    x=half(x); sr=22050
    if loop:
        k=int(loop*sr); y=x[:-k].copy(); r=np.linspace(0,1,k); y[:k]=y[:k]*np.sqrt(r)+x[-k:]*np.sqrt(1-r); x=y
    else:
        a=int(fi*sr); x=x.copy(); x[:a]*=np.linspace(0,1,a); b=int(fo*sr); x[-b:]*=np.linspace(1,0,b)
    x=x/np.abs(x).max()*g
    w=wave.open(R+n+'.wav','wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(sr); w.writeframes((x*32767).astype('<i2').tobytes()); w.close(); print(n,len(x)/sr)
def cut(f,a,b): return rd(f)[int(a*44100):int(b*44100)]
save('latido',cut('1-100032-A-0',2.18,2.52))
save('latido2',cut('3-170015-A-0',1.28,1.62))
save('ganido',cut('5-208030-A-0',0.02,0.42))
save('galo',cut('3-107219-A-1',0.0,1.65),0.7)
save('galinha',cut('4-200330-A-6',0.45,1.05),0.6)
save('passaro',cut('3-181132-A-14',0.36,1.0),0.5)
save('passaro2',cut('4-182795-A-14',2.30,2.75),0.5)
save('trovao',cut('4-156993-A-19',0.7,3.6),0.95,fo=0.8)
save('chuva',rd('1-26222-A-10'),0.6,loop=0.8)
save('grilos',rd('3-155766-A-13'),0.5,loop=0.8)
