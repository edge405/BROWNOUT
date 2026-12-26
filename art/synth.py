"""Small synthesis helpers shared by the sound scripts."""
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
def voice(s,f0,forms,rough=.0,br=.05):
    n=N(s); x=t(s); f=np.interp(x,np.linspace(0,s,len(f0)),f0)*(1+rough*flt(noise(s),None,60)*3); ph=np.cumsum(f)/SR; src=2*(ph%1)-1+br*noise(s)*3
    return sum(flt(src,fc*.86,fc*1.16,1)*g for fc,g in forms)
bp=lambda c,w: (lambda f: np.exp(-(np.log((f+1)/c)/w)**2))
