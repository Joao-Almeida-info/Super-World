# O GRITO DE CARREGAR KI E DE SE TRANSFORMAR (grito 5, escolhido pelo João). python3 tools/grito_ki.py
# Começa quando a BOCA abre e acaba quando ela fecha: os tempos daqui são os de formas.gd (BOCA) e a hora de romper é a de formas_poses.gd (ROMPE). Mudou um, mude o outro.
import os
exec(open(os.path.join(os.path.dirname(__file__),'camadas.py')).read().split("# NANQUIM: o corte.")[0])
F=os.path.join(os.path.dirname(__file__),'fontes','grito_5.mp3')
g=np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i',F,'-f','f32le','-ac','1','-ar',str(SR),'-'],capture_output=True).stdout,np.float32).astype(float)
g=g[np.argmax(np.abs(g)>.025):]; g/=np.abs(g).max()
# REGRAS QUE O JOÃO ENSINOU: nada de corte seco e nada de pedaço colado. É um fôlego só. Sobe até romper, a nota vai DESCENDO,
# a garganta fecha no grave, e só o fim entra na catedral (a mesma da Presença).
import pyworld as pw
r300=lambda x:np.sqrt(np.convolve(x**2,np.ones(int(.3*SR))/int(.3*SR),'same'))
_f,_t=pw.harvest(g,SR,f0_floor=150,f0_ceil=520,frame_period=10); _ok=(_f>0)&(_t>.3)&(_t<4.8)
_p=np.polyfit(_t[_ok],np.log(_f[_ok]),3); tend=lambda t:np.exp(np.polyval(_p,np.clip(t,.3,4.8)))
CASA=390.0      # a nota dele quando abre a garganta
def voz(dura,nota,forca,de=.02):
    """um fôlego. nota: [(tempo, semitons em relação à CASA)], forca: [(tempo, dB)]. Só a TENDÊNCIA muda: tremor e rouquidão ficam como ele fez"""
    x=g[int(de*SR):int((de+dura)*SR)].copy(); T=np.arange(len(x))/SR
    tt=np.arange(0,dura,.01); alvo=CASA*2**(np.interp(tt,*zip(*nota))/12); st=12*np.log2(alvo/tend(tt+de))
    import soundfile as sf; sf.write('/tmp/gk_i.wav',x,SR); open('/tmp/gk_m.txt','w').write('\n'.join(f'{int(a*SR)} {b:.4f}' for a,b in zip(tt,st)))
    subprocess.run(['rubberband','-3','-F','-q','-t','1','--pitchmap','/tmp/gk_m.txt','/tmp/gk_i.wav','/tmp/gk_o.wav'],check=True)
    y=sf.read('/tmp/gk_o.wav')[0]; y=y[:len(x)] if len(y)>=len(x) else np.pad(y,(0,len(x)-len(y)))
    e=r300(y); y*=np.clip(.30/np.maximum(e,.04),.5,3.0); y*=10**(np.interp(T,*zip(*forca))/20)
    k=int(.02*SR); y[:k]*=np.sin(np.linspace(0,np.pi/2,k)); k=int(.12*SR); y[-k:]*=np.cos(np.linspace(0,np.pi/2,k)); return y
def catedral():
    rr=np.random.default_rng(11); ni=int(5.5*SR); ti=np.arange(ni)/SR; w=rr.standard_normal(ni)
    ir=sum(fil(w,'bandpass',[a,b])*np.exp(-6.9*ti/rt)*q for a,b,rt,q in ((75,140,2.6,.7),(140,500,5.2,1.0),(500,1500,4.6,1.1),(1500,3500,3.2,1.0),(3500,8000,1.7,.8)))
    ir*=np.minimum(1,ti/.055)**1.5
    for d,q in ((.031,9),(.047,7),(.071,6),(.098,5),(.139,3.5)): ir[int(d*SR)]+=q*rr.choice([-1,1])
    return np.concatenate([np.zeros(int(.028*SR)),ir])
IR=catedral()
def nave(seco,cai,fim,db):
    # quase nada enquanto ele grita; a igreja responde quando a nota cai
    T=np.arange(len(seco))/SR; c=fil(signal.fftconvolve(seco*np.interp(T,[0,cai,fim],[.05,.18,1.0]),IR)[:len(seco)],'highpass',170)
    a,b=int((fim+.05)*SR),int((fim+.5)*SR); return c*10**(db/20)*.30/np.sqrt((c[a:b]**2).mean())
def grava(nome,x):
    k=int(.5*SR); x[-k:]*=np.linspace(1,0,k)**2; x=x*.90/np.percentile(np.abs(x),99.95); x=np.clip(x,-.97,.97)
    subprocess.run(['ffmpeg','-v','error','-y','-f','f32le','-ar',str(SR),'-ac','1','-i','-','-c:a','libvorbis','-q:a','5',f'{D}/{nome}.ogg'],input=x.astype(np.float32).tobytes(),check=True)
    print('%-14s %.2f s '%(nome,len(x)/SR),' '.join('%.0f'%(20*np.log10(np.sqrt((x[i:i+SR//4]**2).mean())+1e-5)) for i in range(0,len(x)-SR//8,SR//4)))
def junta(antes,v,cauda,cai,db,bate=None,peso=0):
    s=np.concatenate([np.zeros(int(antes*SR)),v,np.zeros(int(cauda*SR))]); f=antes+len(v)/SR; o=s+nave(s,antes+cai,f,db)
    if bate is not None:
        # a pancada de pedra que o jogo toca seca responde na MESMA igreja que a voz: um lugar só
        b=np.zeros(len(s)); q=tom(le('boom.wav'),.8); q=q/np.abs(q).max(); c=le('crack_1.ogg'); c=c/np.abs(c).max()
        i=int(bate*SR); m=min(len(q),len(b)-i); b[i:i+m]+=q[:m]; m=min(len(c),len(b)-i); b[i:i+m]+=.5*c[:m]
        w=fil(signal.fftconvolve(b,IR)[:len(s)],'highpass',90); k=int(.5*SR); o+=w*10**(peso/20)*.30/np.sqrt((w[i:i+k]**2).mean())
    return o
# por grau: [a boca abre, hora de romper, a voz acaba, cauda da catedral, volume da catedral]. O tempo fica lento ao romper: o som conta tempo de verdade
FORMA={1:(.60,.85,2.45,1.7,-11),2:(1.02,1.90,3.05,1.8,-11),3:(1.90,3.10,4.60,2.4,-8),4:(2.05,4.30,6.15,3.2,-6)}
if __name__=='__main__':
    for k,(a,r,f,cauda,db) in FORMA.items():
        d=f-a; p=r-a; h=p+.10+.07*k
        v=voz(d,[(0,-2.5),(p*.5,-1.2),(p,1.2+.5*k),(h,1.0+.5*k),(h+(d-h)*.5,-3.0),(d,-9.5)],[(0,-7),(p*.85,-2.5),(p,1.0),(h,.5),(h+(d-h)*.55,-4),(d,-17)])
        if k==1:      # curto não dá tempo de subir: já abre na nota, segura firme e desce devagar
            v=voz(d,[(0,-.6),(.25,.5),(.80,.3),(1.30,-2.0),(d,-6.5)],[(0,-2),(.22,1),(.80,0),(1.35,-5),(d,-17)]); h=.85
        grava(f'grito_forma_{k}',junta(a,v,cauda,h,db,r,-17+2*k))
    # segurando o botão: abre, sobe devagar e segura; se ele nunca soltar, a nota cai sozinha
    grava('grito_ki',junta(0,voz(5.4,[(0,-3),(.5,-1.5),(3.6,1.0),(4.2,.6),(5.4,-9)],[(0,-4),(.4,-1),(3.6,0),(4.3,-2),(5.4,-17)]),1.6,4.0,-12))
    # soltou: a MESMA voz dá o último tranco para cima e vem descendo até a igreja
    for i,(de,t) in enumerate(((.30,1.55),(1.10,1.40),(2.10,1.70))):
        v=voz(t,[(0,0),(.16,2.6),(.42,2.2),(.42+(t-.42)*.5,-2.6),(t,-10)],[(0,-1),(.15,1.5),(.45,.5),(.42+(t-.42)*.55,-5),(t,-18)],de)
        grava(f'grito_solta_{i+1}',junta(0,v,2.6,.42,-8,.24,-16))
    # o chão tremendo no lugar do zumbido: só pedra gravada, grave e longe, sem nota nenhuma. Laço de 6 s
    n=6.0; o=np.zeros(int((n+2)*SR))
    tro=tom(le('trovao_1.ogg'),.55); tro=fil(tro,'lowpass',160)
    for t in (0,1.7,3.3,4.9): y=tro[:int(3.4*SR)].copy(); y*=np.sin(np.linspace(0,np.pi,len(y))); i=int(t*SR); m=min(len(y),len(o)-i); o[i:i+m]+=y[:m]/np.abs(tro).max()
    for i in range(34):
        y=tom(le(f'pedrao_{R.integers(1,4)}.ogg') if i%3 else le(f'crack_{R.integers(1,4)}.ogg'),.7+R.random()*.9)[:int(.35*SR)]; y=y*np.linspace(1,0,len(y))**.7
        j=int(R.random()*n*SR); o[j:j+len(y)]+=y/np.abs(y).max()*(.05+.10*R.random())
    N=int(n*SR); o[:int(2*SR)]+=o[N:N+int(2*SR)]; o=fil(np.tile(o[:N],2),'highpass',32)[N:]
    o*=.30/np.abs(o).max(); subprocess.run(['ffmpeg','-v','error','-y','-f','f32le','-ar',str(SR),'-ac','1','-i','-',f'{D}/charge.wav'],input=o.astype(np.float32).tobytes(),check=True)
    # a aura abrindo: pancada seca de pedra, sem assobio
    x=soma(1.3,[(0,-3,tom(le('boom.wav'),.72)[:int(1.1*SR)]),(0,-9,le('pedrao_2.ogg')),(.01,-10,le('crack_1.ogg')),(.05,-16,tom(le('crack_3.ogg'),1.3))]); salva('ki_abre',x,rms=-15.0)
