"""Synthesises every BROWNOUT sound. Run: python art/sounds.py   Output: assets/audio/*.wav, 32 kHz mono."""
import os, wave
import numpy as np
from scipy.signal import butter, sosfilt, sosfiltfilt
SR=32000; OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','assets','audio')
rg=np.random.default_rng(31)
def N(s): return int(s*SR)
def t(s): return np.arange(N(s))/SR
def noise(s): return rg.normal(size=N(s))
def flt(x,lo=None,hi=None,o=2):
    if lo and hi: q=butter(o,[lo,hi],'band',fs=SR,output='sos')
    elif lo: q=butter(o,lo,'high',fs=SR,output='sos')
    else: q=butter(o,hi,'low',fs=SR,output='sos')
    return sosfilt(q,x)
def loopnoise(s,shape):  # circular noise: seamless by construction
    n=N(s); f=np.fft.rfftfreq(n,1/SR); return norm(np.fft.irfft(np.fft.rfft(rg.normal(size=n))*shape(f),n))
def env(n,a,d): i=np.arange(n)/SR; return np.minimum(i/a,1)*np.exp(-np.maximum(i-a,0)/d)
def norm(x): return x/(np.abs(x).max()+1e-9)
def put(b,x,at,g=1.,wrap=False):
    i=N(at) if isinstance(at,float) else at
    if wrap: np.add.at(b,(np.arange(len(x))+i)%len(b),x*g)
    else: m=min(len(x),len(b)-i); b[i:i+m]+=x[:m]*g
def mode(f,d,s,ph=0): x=t(s); return np.sin(2*np.pi*f*x+ph)*np.exp(-x/d)
def save(name,x,peak=.8,loop=False):
    x=norm(x-(x.mean() if loop else 0))*peak
    if not loop: k=min(len(x)//4,400); x[-k:]*=np.linspace(1,0,k); x[:24]*=np.linspace(0,1,24)
    with wave.open(f'{OUT}/{name}.wav','wb') as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x*32767).astype('<i2').tobytes())
def drop_hits(s,rate,fl,fh,d,g):
    b=np.zeros(N(s))
    for _ in range(int(rate*s)):
        f=rg.uniform(fl,fh); k=N(d*5); put(b,mode(f,d*rg.uniform(.5,1.4),d*5)*rg.pareto(3)*g,int(rg.integers(0,len(b))),wrap=True)
    return b
# --- weather
bp=lambda c,w: (lambda f: np.exp(-(np.log((f+1)/c)/w)**2))
roof=loopnoise(9.,lambda f: bp(1500,1.0)(f)+.5*bp(420,.5)(f))*.55+drop_hits(9.,420,900,4200,.004,.16)+drop_hits(9.,60,300,700,.012,.22); save('rain_roof',roof,.62,True)
st=loopnoise(9.,lambda f: bp(3200,1.0)(f)+.35*bp(700,.7)(f))*.7+drop_hits(9.,240,1800,6500,.003,.12)
save('rain_street',st,.5,True)
for i,(d,c) in enumerate(((4.5,75),(5.5,55),(3.6,120))):
    n=noise(d); x=t(d); e=np.exp(-x/(d*.28))*(1+.8*np.interp(x,np.linspace(0,d,26),rg.random(26))); r=flt(flt(n,None,c*2.2),18)*e*3
    if i==2: r=norm(r)+norm(flt(noise(d),900,6000)*np.exp(-x/.09)*(1+np.interp(x,np.linspace(0,d,400),rg.random(400))*2))*.7
    save(f'thunder{i+1}',np.tanh(norm(r)*1.7),.85)
# --- body and room
for i in range(4):
    x=mode(rg.uniform(78,105),.035,.22)*1.1+mode(rg.uniform(190,260),.018,.22)*.5+flt(noise(.22),500,2600)*env(N(.22),.004,.022)*.35
    if i%2: x+=mode(rg.uniform(500,640),.03,.22)*.05
    save(f'step{i+1}',x,.5)
for i in range(3): save(f'splash{i+1}',flt(noise(.32),500,4200)*env(N(.32),.012,.05)+flt(noise(.32),90,400)*env(N(.32),.004,.04)*1.4+np.roll(mode(rg.uniform(700,1100),.012,.32),N(.05))*.15,.45)
def rattle(s,rate,fall):
    b=np.zeros(N(s)); T=0.
    while T<s-.12: put(b,sum(mode(f*rg.uniform(.97,1.03),.03,.12,rg.random()*6)*g for f,g in ((310,1),(730,.7),(1480,.5),(2750,.3)))*rg.uniform(.4,1),float(T)); T+=rate*rg.uniform(.6,1.4)
    return b+flt(noise(s),700,3800)*.25
x=np.concatenate([rattle(.42,.022,1)*np.linspace(.4,1,N(.42)),np.zeros(N(.75))]); put(x,mode(62,.12,.7)*2.6+sum(mode(f,.16,.7)*.5 for f in (212,349,571,1240))+flt(noise(.7),200,5000)*env(N(.7),.002,.03),.41); save('shutter_down',np.tanh(x),.85)
save('shutter_up',rattle(.75,.03,1)*np.linspace(1,.35,N(.75)),.55)
for i in range(3): save(f'pound{i+1}',np.tanh(1.6*(mode(58+i*7,.09,.6)*2+sum(mode(f*(1+.03*i),.10,.6)*.6 for f in (188,307,498,980))+flt(noise(.6),150,3000)*env(N(.6),.002,.03))),.85)
save('knock',np.concatenate([np.pad(mode(210,.03,.16)+mode(420,.02,.16)*.6+flt(noise(.16),400,2500)*env(N(.16),.001,.01)*.6,(0,N(.14))) for _ in range(3)]),.6)
# --- goods
save('glass',mode(2150,.09,.4)+mode(3480,.06,.4)*.6+mode(5230,.03,.4)*.4+mode(240,.02,.4)*.5,.42)
save('tin',mode(690,.05,.3)+mode(1720,.04,.3)*.7+mode(2890,.03,.3)*.5+flt(noise(.3),900,4000)*env(N(.3),.001,.012)*.5,.42)
c=np.zeros(N(.34)); [put(c,flt(noise(.012),2200,9000)*env(N(.012),.0006,.003),float(a),rg.uniform(.2,1)) for a in np.sort(rg.uniform(0,.28,26))]; save('pack',c,.40)
save('putdown',mode(130,.03,.2)+mode(340,.018,.2)*.6+flt(noise(.2),300,2500)*env(N(.2),.001,.012)*.5,.5)
c=np.zeros(N(.8)); [put(c,(mode(f,.13,.5)+mode(f*1.52,.09,.5)*.6+mode(f*2.31,.05,.5)*.4)*g,a) for a,f,g in ((0.,3150,1.),(.075,2840,.8),(.16,3320,.6),(.22,2950,.35),(.265,3010,.2))]; save('coins',c,.42)
save('click',flt(noise(.05),1500,8000)*env(N(.05),.0005,.003)+np.pad(flt(noise(.03),900,6000)*env(N(.03),.0005,.002),(N(.02),0))*.7,.4)
c=np.zeros(N(.7)); [put(c,flt(noise(.02),3500,12000)*env(N(.02),.001,.004),float(a),rg.uniform(.1,.7)) for a in np.sort(rg.beta(1.5,3,170)*.6)]; save('salt',c,.5)
save('bell',sum(mode(f,d,1.8)*g for f,d,g in ((2093,.5,1),(2093*2.76,.25,.5),(2093*5.4,.1,.25),(2101,.45,.6))),.42)
x=t(.9); save('sms',(np.sin(2*np.pi*1318*x)*((x<.09)|((x>.18)&(x<.27)))+np.sin(2*np.pi*1760*x)*((x>.36)&(x<.52)))*.5+flt(np.sign(np.sin(2*np.pi*160*x)),100,900)*.12*(x<.6),.32)
x=t(.12); save('ui',np.sin(2*np.pi*(520-900*x)*x)*np.exp(-x/.02),.3)
# --- power
x=t(2.2); f=np.interp(x,[0,2.2],[118,24]); save('power_out',np.tanh(3*np.sin(2*np.pi*np.cumsum(f)/SR))*np.exp(-x/.7)*.5+flt(noise(2.2),2000,9000)*np.exp(-x/.012)*1.2+mode(48,.3,2.2)*1.3,.7)
def engine(s,hz):
    n=N(s); b=np.zeros(n); k=int(round(s*hz))
    for i in range(k): put(b,(mode(74,.022,.12)*1.3+mode(163,.014,.12)*.8+flt(noise(.12),200,1900)*env(N(.12),.002,.014)*.6)*rg.uniform(.8,1.1),int(i*n/k),wrap=True)
    return b+loopnoise(s,bp(1100,.8))*.10
save('generator',np.tanh(engine(3.,17)*1.2),.6,True)
e=engine(1.6,17); save('gen_start',np.concatenate([flt(noise(.3),300,2500)*np.linspace(.2,.7,N(.3)),e*np.linspace(.3,1,len(e))]),.7)
x=np.zeros(N(1.7)); T=0.; g=1.
while T<1.4: put(x,mode(74,.03,.14)*1.3+flt(noise(.14),200,1500)*env(N(.14),.002,.015)*.5,float(T),g); T+=.06/max(g,.18); g*=.88
save('gen_stop',x,.6)
save('cord',flt(noise(.4),500,3500)*np.linspace(.1,1,N(.4))**2*np.abs(np.sin(2*np.pi*34*t(.4)))+0,.45); save('cord_slip',np.concatenate([flt(noise(.18),600,3000)*.4,mode(88,.05,.45)+mode(240,.03,.45)*.5]),.5)
# --- the thing
tk=mode(1480,.0035,.09)+mode(2960,.002,.09)*.6+mode(610,.008,.09)*.7; k2=mode(1180,.004,.09)+mode(500,.009,.09)*.8; x=np.zeros(N(.32)); put(x,tk,0.); put(x,k2,.13,.85); save('tik',x,.75)
def voice(s,f0,forms,rough=.0,br=.05):
    n=N(s); x=t(s); f=np.interp(x,np.linspace(0,s,len(f0)),f0)*(1+rough*flt(noise(s),None,60)*3); ph=np.cumsum(f)/SR; src=2*(ph%1)-1+br*noise(s)*3
    return sum(flt(src,fc*.86,fc*1.16,1)*g for fc,g in forms)
sc=voice(1.5,[240,760,980,820,420,180],[(900,1),(1700,1),(2900,.9),(4300,.5)],.07,.5)*env(N(1.5),.03,.6); save('screech',np.tanh(norm(sc)*3),.85)
x=t(4.); br=flt(noise(4.),350,1600)*(np.clip(np.sin(2*np.pi*x/2.),0,1)**1.4+.55*np.clip(-np.sin(2*np.pi*x/2.),0,1)**2)+voice(4.,[58,52,58,50,58],[(320,1),(800,.4)],.12,.2)*.25*np.clip(np.sin(2*np.pi*x/2.),0,1); save('breath',br,.5,True)
x=np.zeros(N(1.6)); put(x,mode(52,.18,1.2)*2.4+flt(noise(1.2),120,1800)*env(N(1.2),.003,.06),0.); [put(x,mode(rg.uniform(150,260),.03,.2)+flt(noise(.2),500,3000)*env(N(.2),.002,.02),a,.4) for a in (.35,.6,.95)]; save('drop',np.tanh(x*1.4),.9)
x=np.zeros(N(.55)); [put(x,flt(noise(.09),700,4200)*env(N(.09),.02,.03),float(a),rg.uniform(.3,.8)) for a in np.linspace(.02,.42,6)]; put(x,mode(95,.04,.2),.02,1.2); save('crawl',x,.5)
x=np.zeros(N(.55)); [put(x,(flt(noise(.03),700,5000)*env(N(.03),.0006,.004)+mode(rg.uniform(300,700),.006,.03)*.8),float(a),rg.uniform(.4,1)) for a in np.sort(rg.uniform(0,.38,9))]; save('knuckles',x,.5)
x=t(2.6); s2=sum(np.sin(2*np.pi*f*x*(1+.01*np.sin(2*np.pi*5*x+i)))*np.exp(-x/(.6+.1*i)) for i,f in enumerate((233,247,349,370,523,554,831)))+mode(41,.5,2.6)*3+flt(noise(2.6),1000,7000)*np.exp(-x/.05)*.8; save('sting',np.tanh(s2*.6),.85)
x=np.zeros(N(1.0)); put(x,mode(54,.07,.4)*2,0.); put(x,mode(46,.08,.4)*1.6,.24); save('heart',x,.7)
save('snuff',flt(noise(.7),900,5000)*env(N(.7),.05,.12)+np.pad(flt(noise(.5),3000,9000)*env(N(.5),.01,.12)*.3,(N(.2),0)),.4)
save('gasp',flt(noise(.6),700,3500)*np.linspace(.1,1,N(.6))**1.5,.4)
dr=sum(loopnoise(12.,lambda f,c=c: np.exp(-((f-c)/1.6)**2))*g for c,g in ((41,1),(43.5,.9),(61.7,.6),(82,.35),(123,.2),(185,.12)))+loopnoise(12.,bp(260,.35))*.08; save('drone',dr,.6,True)
# --- neighbourhood
def tuko():
    b=np.zeros(N(3.4))
    for i in range(4): put(b,voice(.16,[300,520,470],[(1100,1),(2100,.6)],.03)*env(N(.16),.01,.05),.0+i*.8,1-.12*i); put(b,voice(.3,[420,330,250],[(700,1),(1500,.4)],.03)*env(N(.3),.01,.10),.22+i*.8,1-.12*i)
    return b
save('tuko',tuko(),.4)
fr=np.zeros(N(8.))
for f0,per,off in ((330,.95,0),(410,1.33,.3),(285,1.6,.7),(520,.8,.1)):
    for i in range(int(8/per)): put(fr,voice(.2,[f0,f0*1.15,f0],[(f0*3.1,1),(f0*5,.4)])*env(N(.2),.02,.06)*(np.sin(2*np.pi*42*t(.2))>0),int(N(i*8/int(8/per)+off)%len(fr)),rg.uniform(.3,.7),True)
save('frogs',fr,.35,True)
r=np.concatenate([voice(d,f,[(900,1),(1900,1),(2900,.5)],.01)*np.interp(t(d),[0,.03,d-.05,d],[0,1,.9,0]) for d,f in ((.16,[420,560]),(.14,[620,680]),(.2,[720,830]),(.95,[960,1020,900,560]))]); save('rooster',np.concatenate([r,np.zeros(N(.4))]),.5)
# --- radio: an original slow waltz, plucked strings through a small speaker
def pluck(f,s,g=1.):
    n=int(SR/f); b=flt(rg.uniform(-1,1,n+64),None,4200)[64:64+n]; o=np.zeros(N(s)); o[:n]=b
    for i in range(n,len(o),n):
        a=o[i-n:i]; k=min(n,len(o)-i); o[i:i+k]=(.498*(a+np.roll(a,1)))[:k]
    return o*g
hz=lambda m: 440*2**((m-69)/12); beat=.52; bars=[(45,[60,64,69]),(50,[62,65,69]),(52,[62,64,68]),(45,[60,64,69]),(53,[60,65,69]),(48,[60,64,67]),(52,[59,62,68]),(45,[60,64,69])]*2
mel=[(76,2),(74,1),(72,1.5),(71,.5),(69,1),(71,2),(68,1),(69,3),(72,2),(77,1),(76,1.5),(74,.5),(72,1),(71,1),(74,1),(68,1),(69,3),(81,2),(79,1),(77,1.5),(76,.5),(74,1),(76,2),(71,1),(72,3),(69,1),(72,1),(77,1),(76,2),(72,1),(71,1.5),(72,.5),(68,1),(69,3)]
L=beat*3*16; m=np.zeros(N(L))
for i,(bs,ch) in enumerate(bars):
    put(m,pluck(hz(bs-12+12),1.8),int(N(i*3*beat)),1.,True)
    for b in (1,2): [put(m,pluck(hz(c),.9),int(N((i*3+b)*beat+.012*j)),.42,True) for j,c in enumerate(ch)]
T=0.
for p,d in mel: put(m,pluck(hz(p),2.0),int(N(T*beat)),1.,True); T+=d
m=np.tanh(flt(m,380,3100)*1.4)+loopnoise(L,bp(2600,.6))*.035+drop_hits(L,9,1500,4000,.002,.10); save('radio',m,.42,True)
if __name__=='__main__':
    tot=0
    for f in sorted(os.listdir(OUT)):
        if f.endswith('.wav'):
            w=wave.open(f'{OUT}/{f}'); a=np.frombuffer(w.readframes(w.getnframes()),'<i2')/32768; tot+=len(a)*2
            seam=abs(a[0]-a[-1]) if f[:-4] in('rain_roof','rain_street','generator','breath','drone','frogs','radio') else 0
            print(f"{f[:-4]}:{len(a)/SR:.1f}s pk{np.abs(a).max():.2f} rms{np.sqrt((a*a).mean()):.3f}"+(f" seam{seam:.3f}" if seam else ''),end=' | ')
            assert np.abs(a).max()<.99 and np.isfinite(a).all() and np.sqrt((a*a).mean())>.004, f
    print(f'\n{tot/1e6:.1f} MB')
