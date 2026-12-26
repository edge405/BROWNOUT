"""Synthesises the barangay sounds. Run: python art/sounds_town.py   Output: assets/audio/*.wav, 32 kHz mono."""
import numpy as np
from synth import *
def cat(*a): return np.concatenate(a)
def gap(s): return np.zeros(N(s))
def shape(s,xs,ys): return np.interp(t(s),np.asarray(xs)*s,ys)
def echo(x,taps=((.11,.35),(.23,.22),(.41,.13)),tail=.9):   # a wet lane, block walls
    o=np.concatenate([x,np.zeros(N(tail))]); w=flt(o,None,2200)
    for d,g in taps: k=N(d); o[k:]+=w[:-k]*g
    return o
# throats
h=voice(3.1,[150,300,430,452,440,395,250,170],[(460,1),(900,.7),(1500,.25)],.012,.05)*shape(3.1,[0,.1,.35,.8,1],[0,.5,1,.8,0]); save('howl',np.tanh(norm(echo(h))*1.6),.8)
for i in range(2): g=voice(1.5,[62+i*8,55,68,52],[(260,1),(620,.6),(1500,.2)],.3,.25)*shape(1.5,[0,.2,.7,1],[0,1,.8,0]); save(f'growl{i+1}',np.tanh(norm(g)*2),.7)
b=np.zeros(N(.7))
for a in (0.,.27): put(b,voice(.2,[260,330,190],[(520,1),(1100,.8),(2300,.3)],.12,.3)*env(N(.2),.008,.05),a)
save('bark',np.tanh(norm(b)*2),.7)
s2=voice(1.9,[380,1150,1380,1240,900,420],[(1200,1),(2300,1),(3500,.7)],.10,.45)*shape(1.9,[0,.06,.5,1],[0,1,.8,0]); save('shriek',np.tanh(norm(echo(s2))*2.6),.85)
w=np.zeros(N(5.2))
for a,f0,d in ((0.,410,.9),(1.05,430,.7),(1.9,395,1.3),(3.5,370,1.4)):
    x=voice(d,[f0*.94,f0*1.08,f0,f0*.82],[(720,1),(1250,.5),(2900,.12)],.006,.10); x*=shape(d,[0,.12,.6,1],[0,1,.6,0])*(1+.25*np.sin(2*np.pi*6.1*t(d))); put(w,x,a)
save('weep',echo(w,((.09,.4),(.21,.3),(.37,.2)),.8),.5)
hum=np.zeros(N(6.)); tune=((69,.9),(72,.6),(71,.6),(69,.9),(64,1.2),(68,.9),(69,.9)); T=0.
for m,d in tune: put(hum,(np.sin(2*np.pi*440*2**((m-69)/12)*t(d)*(1+.002*np.sin(2*np.pi*5*t(d))))+.25*np.sin(4*np.pi*440*2**((m-69)/12)*t(d)))*shape(d,[0,.2,.7,1],[0,1,.8,0]),T); T+=d
save('hum',echo(hum),.35)
g=voice(2.6,[44,40,47,38,42],[(180,1),(420,.55),(900,.15)],.16,.16)*shape(2.6,[0,.15,.75,1],[0,1,.9,0]); lf=np.zeros(N(2.6)); [put(lf,voice(.3,[62,48],[(210,1),(560,.6)],.1,.2)*env(N(.3),.02,.09),.15+i*.34,1-.1*i) for i in range(6)]
save('kapre_rumble',np.tanh(norm(g)*1.8),.8); save('kapre_laugh',np.tanh(norm(echo(lf))*1.8),.8)
x=np.zeros(N(1.3)); [put(x,flt(noise(.25),900,5200)*env(N(.25),.04,.06)*(.7+.3*(i%2)),a) for i,a in enumerate((.0,.15,.34,.5,.72))]; y=voice(1.3,[118,126,112,120,104],[(520,1),(1250,.5)],.03,.6)*(np.abs(flt(np.pad(np.abs(x),(0,0)),None,14))/.06).clip(0,1); save('tabi',x*.35+norm(y)*.6,.4)
z=np.zeros(N(1.1)); [put(z,flt(noise(.6),1200,7000)*env(N(.6),.12,.12)*rg.uniform(.3,1),float(a)) for a in rg.uniform(0,.45,5)]; save('whisper',z,.35)
sc=voice(1.0,[420,640,700,560,430],[(850,1),(1500,.8),(2700,.4)],.03,.15)*shape(1.,[0,.06,.7,1],[0,1,.8,0]); save('scream_far',flt(echo(sc),None,1900),.55)
sn=np.zeros(N(1.4)); [put(sn,flt(noise(.16),900,3800)*env(N(.16),.03,.03)*(1. if i%3 else .6),a) for i,a in enumerate((0.,.17,.31,.44,.8,.95,1.08))]; save('sniff',sn,.45)
# wings, hooves, bodies
f=flt(noise(.55),60,900)*env(N(.55),.08,.10)+flt(noise(.55),1200,4000)*env(N(.55),.05,.05)*.18+mode(46,.08,.55)*.8; save('wing',f,.75)
f=flt(noise(.3),200,2600)*env(N(.3),.05,.05); save('flutter',cat(f,f*.8,f*.55),.4)
sw=flt(noise(1.1),150,2400)*shape(1.1,[0,.55,.7,1],[0,.35,1,0])+0; save('swoop',sw*(1+.5*np.sin(2*np.pi*13*t(1.1))),.7)
for i in range(2): save(f'hoof{i+1}',mode(88+i*9,.05,.4)*1.6+mode(420+i*60,.02,.4)*.7+flt(noise(.4),500,4200)*env(N(.4),.002,.03)*.7,.75)
for i in range(3): save(f'mud{i+1}',flt(noise(.26),180,1500)*env(N(.26),.01,.035)+flt(noise(.26),1800,5200)*env(N(.26),.03,.02)*.3+np.roll(mode(rg.uniform(240,360),.012,.26),N(.09))*.35,.42)
save('paws',cat(*[flt(noise(.09),200,1800)*env(N(.09),.003,.014) for _ in range(4)]),.35)
save('thud',mode(51,.11,.7)*2+mode(118,.05,.7)+flt(noise(.7),120,1400)*env(N(.7),.002,.05),.8)
c=np.zeros(N(1.2)); [put(c,flt(noise(.1),900,6500)*env(N(.1),.012,.03)*rg.uniform(.3,1),float(a)) for a in rg.uniform(0,1.,24)]; save('leaves',c,.4)
c=np.zeros(N(.5)); [put(c,flt(noise(.1),700,5200)*env(N(.1),.012,.025)*rg.uniform(.4,1),float(a)) for a in rg.uniform(0,.35,7)]; save('rustle',c,.35)
# doors, planks, tools
def creak(s,f0,f1): x=t(s); f=np.interp(x,[0,s*.4,s],[f0,f1,f0*1.1])*(1+.06*flt(noise(s),None,30)*4); p=(np.cumsum(f)/SR)%1; return sum(flt((p<.08)*1.,fc*.8,fc*1.2,1)*g for fc,g in ((640,1),(1320,.8),(2400,.4)))*shape(s,[0,.1,.8,1],[0,1,.7,0])
save('door_open',cat(mode(720,.02,.08)+flt(noise(.08),900,5000)*env(N(.08),.001,.01),creak(.85,34,58)),.5)
save('door_shut',cat(creak(.28,60,42)*.6,mode(96,.06,.5)*1.6+mode(260,.03,.5)+flt(noise(.5),250,3000)*env(N(.5),.001,.02)),.6)
save('creak',creak(1.5,19,33),.4)
hm=np.zeros(N(1.35)); [put(hm,mode(230+20*i,.03,.3)+mode(1250,.02,.3)*.6+flt(noise(.3),900,6000)*env(N(.3),.0008,.012),a) for i,a in enumerate((0.,.30,.58,.95))]; save('hammer',hm,.6)
sp=np.zeros(N(1.1)); [put(sp,mode(rg.uniform(160,520),.025,.2)+flt(noise(.2),500,6500)*env(N(.2),.0008,.02),float(a),rg.uniform(.3,1)) for a in np.sort(rg.beta(1,3,22)*.9)]; put(sp,mode(58,.1,.6)*2.5,0.); save('splinter',np.tanh(sp*1.2),.85)
save('whip',flt(noise(.42),900,7000)*shape(.42,[0,.4,.47,.55,1],[0,.12,1,.08,0])**1.2+np.pad(flt(noise(.03),1800,12000)*env(N(.03),.0004,.006)*4,(N(.19),N(.42)-N(.19)-N(.03))),.65)
save('hiss',flt(noise(1.7),2600,11000)*shape(1.7,[0,.04,.4,1],[0,1,.5,0]),.45)
x=np.zeros(N(1.5)); [put(x,flt(noise(.03),1500,12000)*env(N(.03),.0004,.005)*rg.uniform(.3,1.2),float(a)) for a in rg.beta(1,2.4,60)*1.3]; hum2=np.tanh(2*np.sin(2*np.pi*60*t(1.5))+np.sin(2*np.pi*180*t(1.5)))*shape(1.5,[0,.3,1],[.6,.3,0]); put(x,mode(63,.2,.8)*2,0.); save('fuse_blow',np.tanh(x+hum2*.6),.75)
save('fuse_in',cat(mode(900,.02,.12)+flt(noise(.12),900,7000)*env(N(.12),.0008,.01),np.tanh(1.5*np.sin(2*np.pi*60*t(1.6)))*shape(1.6,[0,.1,.5,1],[0,1,.6,0])*.5+flt(noise(1.6),2000,8000)*shape(1.6,[0,.05,.2,1],[0,.5,.05,0])),.5)
save('static',flt(noise(.5),600,7000)*shape(.5,[0,.1,.8,1],[0,1,.7,0])*(1+.5*np.sin(2*np.pi*31*t(.5))),.3)
save('paper',np.sum([np.pad(flt(noise(.1),1800,9000)*env(N(.1),.01,.02)*rg.uniform(.4,1),(k,N(.55)-N(.1)-k)) for k in rg.integers(0,N(.4),8)],0),.35)
save('chime',sum(np.pad(mode(f,.6,1.6-d)+mode(f*2.76,.2,1.6-d)*.3,(N(d),N(1.6)-N(1.6-d)-N(d))) for f,d in ((880,0.),(1108.7,.09),(1318.5,.18))),.38)
save('cloth',flt(noise(.6),400,3200)*shape(.6,[0,.25,.5,.7,1],[0,1,.3,.8,0]),.35)
# chapel bell: slow beating partials
bl=sum((mode(f,d,5.5)+mode(f*1.004,d,5.5)*.8)*g for f,d,g in ((196,2.6,1.),(392,1.8,.8),(470,1.4,.6),(588,1.,.5),(784,.8,.4),(1180,.4,.25))); bl+=flt(noise(5.5),500,3500)*env(N(5.5),.001,.02)*.6; two=np.zeros(N(7.)); put(two,bl,0.); put(two,bl,1.5,.8); save('church_bell',two,.75)
# beds
wn=loopnoise(12.,lambda f: bp(330,.7)(f)+.4*bp(900,.5)(f)); lf_=norm(loopnoise(12.,lambda f: np.exp(-((f-.12)/.16)**2))); save('wind',wn*(.55+.45*lf_),.5,True)
hb=np.zeros(N(2.)); put(hb,mode(52,.07,.4)*2,0.); put(hb,mode(45,.08,.4)*1.5,.22); put(hb,mode(52,.07,.4)*2,1.); put(hb,mode(45,.08,.4)*1.5,1.22); save('heart_loop',hb,.6,True)
ch=loopnoise(10.,lambda f: sum(np.exp(-((f-c)/2.2)**2)*g for c,g in ((49,1),(51.5,1),(73,.7),(98,.5),(155.5,.35),(164.8,.3))))+loopnoise(10.,bp(420,.3))*.10; pulse=np.abs(np.sin(np.pi*3.2*t(10.)))**6; save('chase',np.tanh(norm(ch)*1.5)*(.45+.55*pulse),.65,True)
nl=loopnoise(2.,bp(2600,.35))*.4; cr=np.zeros(N(2.)); [put(cr,mode(4150+rg.uniform(-60,60),.02,.12)*(np.sin(2*np.pi*48*t(.12))>0),int(N(i*2/9)),rg.uniform(.6,1),True) for i in range(9)]; save('crickets',cr+nl*.1,.3,True)
# omens: many voices praying under their breath, never in step; and a cold fire that sings
ds=np.zeros(N(12.))
for i in range(16): d=rg.uniform(.7,1.5); f0=rg.choice([98,110,123,147,196,220])*rg.uniform(.985,1.015); put(ds,voice(d,[f0,f0*1.03,f0*.97,f0*.9],[(rg.uniform(380,620),1),(rg.uniform(900,1300),.5)],.02,.45)*shape(d,[0,.15,.75,1],[0,1,.8,0]),i*12/16+rg.uniform(-.2,.2)+.2,rg.uniform(.5,1),True)
ds2=np.roll(ds,N(3.7))*.7+np.roll(ds,N(7.9))*.5+ds; save('dasal',flt(np.tile(ds2,2),None,1500)[len(ds2):],.5,True)
sf=loopnoise(6.,lambda f: sum(np.exp(-((f-c)/3.)**2)*g for c,g in ((523,1),(526,1),(784,.6),(1046,.35))))*(.6+.4*np.sin(2*np.pi*t(6.)*.5)**2); ck=np.zeros(N(6.)); [put(ck,flt(noise(.04),1800,9000)*env(N(.04),.0008,.008),float(a),rg.uniform(.2,.8),True) for a in rg.uniform(0,6.,46)]; save('santelmo',norm(sf)*.6+ck*.25,.4,True)
print('ok')
