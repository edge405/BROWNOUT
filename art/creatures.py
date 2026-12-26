"""Sculpts the barangay's creatures and walking legs from the same distance fields as sculpt.py.
Run: python art/creatures.py [name ...]   Parts are rigid; each pivots at its own origin. +Z is forward."""
import os, sys
from concurrent.futures import ProcessPoolExecutor
import numpy as np, glb
from sculpt import *
def sym(P): Q=P.copy(); Q[:,0]=np.abs(Q[:,0]); return Q
def flat(col): return lambda v: np.ones((len(v),3),'float32')*A(*col)
def write(name,ms): glb.write(f'{OUT}/{name}.glb',ms); return name+' '+' '.join(f"{m['name']} {len(m['v'])}" for m in ms)
def fur(P,f,amp):   # downward clumps with no visible repeat
    x,y,z=P.T; w=.02*np.sin(y*f*.21+x*f*.13)+.03*np.sin(z*f*.17+y*f*.09); out=0
    for k,(a,b,c) in enumerate(((1,.18,.55),(-.62,.25,.95),(.35,.12,-1.1),(1.45,.30,-.4),(-1.2,.22,.3))): out=out+np.sin((x*a+y*b+z*c+w*(1+k*.4))*f*(1+.23*k)+k*1.9)
    return amp*.42*out

# --- walking legs: hip and knee pivots
def thigh(P): return U(cap(P,(0,0,0),(0,-.30,0),.078,.056),ell(P,(0,-.30,.004),(.056,.060,.060)),.03)+.004*folds(P,3,34)
def shin(P):
    d=cap(P,(0,0,0),(0,-.24,-.012),.056,.043); d=d+.005*folds(P,5,38)*step(-.27,-.18,P[:,1])
    f=U(cap(P,(0,-.24,-.012),(0,-.33,-.02),.034,.033),ell(P,(0,-.352,.045),(.042,.028,.105)),.02); return np.minimum(d,f)
def shin_paint(v): w=step(-.235,-.255,v[:,1])[:,None]; return np.ones((len(v),3),'float32')*(1-w)+A(1.6,1.1,.85)*w
def make_legs(): return write('walk_legs',[mesh('thigh',thigh,(-.1,-.38,-.1),(.1,.09,.1),.008),mesh('shin',shin,(-.08,-.40,-.09),(.08,.07,.17),.006,shin_paint)])

# --- Aswang as a dog: too long, too thin, shoulders above its skull
def dog_body(P):
    Q=sym(P); x,y,z=P.T
    d=U(ell(P,(0,.02,.26),(.125,.185,.24)),ell(P,(0,.03,-.32),(.085,.115,.20)),.20); d=U(d,cap(P,(0,.045,.15),(0,.055,-.28),.090,.068),.10); d=S(d,ell(P,(0,-.20,-.10),(.10,.11,.22)),.08)
    d=U(d,cap(Q,(.055,.20,.30),(.085,.02,.36),.050,.060),.06); d=U(d,cap(P,(0,.10,.42),(0,.16,.66),.085,.062),.09)
    for i in range(15): d=U(d,ell(P,(0,.165-.02*np.cos(i*.45)-.0022*i,.40-i*.062),(.012,.030,.020)),.022)
    rib=np.sin((z*1.0+y*.35)*105); d=d-.0075*np.maximum(rib,0)*np.exp(-((z-.16)/.17)**2)*step(.05,.09,np.abs(x))*step(.16,.05,y)
    d=U(d,cap(P,(0,.05,-.48),(0,-.16,-.70),.026,.010),.04); return d+fur(P,150,.0035)
def dog_head(P):
    Q=sym(P); d=U(ell(P,(0,.03,.03),(.080,.078,.105)),cap(P,(0,.005,.10),(0,-.012,.275),.050,.030),.05)
    d=U(d,cap(Q,(.050,.085,-.015),(.085,.185,-.055),.030,.007),.018); d=S(d,ell(Q,(.040,.048,.105),(.018,.013,.018)),.010)
    d=S(d,cap(Q,(.0,-.022,.30),(.036,-.030,.10),.0085),.006)                       # a mouth that opens too far back
    for i in range(7): d=U(d,cap(Q,(.012+.0035*i,-.006,.285-i*.026),(.013+.0035*i,-.034,.283-i*.026),.0052,.0012),.002)
    return d+fur(P,210,.0018)*step(.24,.10,P[:,2])
def dog_jaw(P):
    Q=sym(P); d=U(cap(P,(0,0,0),(0,-.022,.20),.030,.018),ell(P,(0,-.012,.03),(.040,.022,.045)),.02)
    for i in range(6): d=U(d,cap(Q,(.010+.003*i,.0,.19-i*.027),(.011+.003*i,.026,.19-i*.027),.0048,.001),.002)
    return d
def dog_hpaint(v):
    c=np.ones((len(v),3),'float32'); m=(step(.012,-.004,v[:,1])*step(.07,.12,v[:,2]))[:,None]; return c*(1-m)+A(1.5,.75,.62)*m
def dog_leg(up):
    def fn(P):
        if up: return U(cap(P,(0,.02,0),(0,-.30,-.035),.060,.026),ell(P,(0,-.04,0),(.058,.10,.080)),.05)+fur(P,150,.0025)
        d=cap(P,(0,0,0),(0,-.32,.035),.024,.017); d=U(d,ell(P,(0,-.345,.065),(.034,.020,.056)),.02)
        for k in range(4): d=U(d,cap(P,(-.021+.014*k,-.348,.10),(-.024+.016*k,-.362,.150),.0095,.002),.006)
        return d
    return fn
def make_dog(): return write('dog',[mesh('body',dog_body,(-.20,-.24,-.75),(.20,.30,.76),.0085,flat((1,1,1))),mesh('head',dog_head,(-.12,-.06,-.10),(.12,.21,.32),.0042,dog_hpaint),
    mesh('jaw',dog_jaw,(-.06,-.05,-.04),(.06,.04,.23),.0036,flat((1.4,.7,.6))),mesh('upper',dog_leg(1),(-.09,-.35,-.12),(.09,.10,.11),.0065),mesh('lower',dog_leg(0),(-.05,-.38,-.04),(.05,.04,.17),.0050)])

# --- Tikbalang
def tkb_body(P):
    Q=sym(P); x,y,z=P.T
    d=U(ell(P,(0,1.72,.0),(.225,.26,.135)),ell(P,(0,1.30,.0),(.135,.22,.090)),.14); d=U(d,ell(P,(0,1.06,-.02),(.165,.13,.125)),.08)
    d=U(d,cap(Q,(.05,1.90,-.02),(.265,1.865,-.02),.085,.082),.07); d=U(d,ell(Q,(.09,1.79,.095),(.095,.075,.050)),.05)
    d=S(d,ell(P,(0,1.36,.125),(.10,.15,.05)),.06); rib=np.sin((y+.4*np.abs(x))*72); d=d-.0075*np.maximum(rib,0)*np.exp(-((y-1.52)/.13)**2)*step(.03,.08,np.abs(x))
    d=U(d,cap(P,(0,1.90,-.02),(0,2.20,.10),.125,.095),.09); d=U(d,ell(P,(0,.98,.0),(.19,.10,.15)),.05); return d+fur(P,120,.0030)
def tkb_head(P):
    Q=sym(P); d=U(ell(P,(0,.10,.02),(.092,.125,.125)),cap(P,(0,.045,.10),(0,-.145,.330),.075,.052),.07); d=U(d,ell(P,(0,-.165,.355),(.062,.050,.055)),.03)
    d=U(d,cap(Q,(.045,.19,-.02),(.070,.330,-.030),.030,.008),.02); d=S(d,ell(Q,(.074,.085,.105),(.020,.019,.028)),.012); d=S(d,ell(Q,(.026,-.145,.402),(.012,.016,.016)),.008)
    d=S(d,cap(Q,(0,-.205,.385),(.052,-.150,.235),.0075),.006)
    for i in range(6): d=U(d,rbox(Q,(.007+.0095*i,-.190+.004*i,.392-.0135*i),(.0045,.0135,.004),.002),.002)
    d=S(d,ell(Q,(.080,.0,.17),(.020,.055,.080)),.03); return d+fur(P,170,.0016)
def tkb_hpaint(v):
    c=np.ones((len(v),3),'float32'); m=np.exp(-(((v-A(0,-.19,.38))/A(.05,.028,.05))**2).sum(1))[:,None]; e=np.minimum(np.linalg.norm(v-A(.078,.085,.105),axis=1),np.linalg.norm(v-A(-.078,.085,.105),axis=1)); k=step(.05,.02,e)[:,None]; return (c*(1-m)+A(1.9,1.7,1.2)*m)*(1-.7*k)
def tkb_mane(P):
    x,y,z=P.T; d=np.full(len(P),9.,'float32')
    for i in range(30):
        t=i/29; s=np.sin(i*5.1); b=(.012*s,.24-.40*t,-.09-.11*t+.02*s); e=(b[0]+.10*np.sin(i*2.3),b[1]-.26-.10*abs(s),b[2]-.10-.07*np.cos(i*1.7)); d=U(d,cap(P,b,e,.021,.003),.016)
    for i in range(7): d=U(d,cap(P,(.012*(i-3),.25,.05),(.020*(i-3),.09-.02*(i%3),.150),.014,.003),.010)
    return d+.0022*np.sin((x+.4*z)*430+9*np.sin(y*22))
def tkb_leg(up):
    def fn(P):
        if up: return U(cap(P,(0,.02,0),(0,-.46,.13),.110,.060),ell(P,(0,-.12,-.01),(.105,.19,.125)),.06)+fur(P,120,.003)
        d=U(cap(P,(0,0,0),(0,-.24,-.20),.052,.034),cap(P,(0,-.24,-.20),(0,-.50,-.125),.034,.030),.03); d=U(d,ell(P,(0,-.47,-.125),(.050,.055,.055)),.03)+fur(P,150,.0035)*step(-.58,-.45,P[:,1])
        return np.minimum(d,np.maximum(np.sqrt(P[:,0]**2+(P[:,2]+.108)**2)-(.050+.10*(-.50-P[:,1])),np.maximum(P[:,1]+.505,-.60-P[:,1])))
    return fn
def hoof_paint(v): w=step(-.495,-.51,v[:,1])[:,None]; return np.ones((len(v),3),'float32')*(1-w)+A(.35,.32,.30)*w
def make_tikbalang(): return write('tikbalang',[mesh('body',tkb_body,(-.38,.84,-.22),(.38,2.32,.24),.0125),mesh('head',tkb_head,(-.13,-.25,-.13),(.13,.36,.44),.0058,tkb_hpaint),mesh('hair',tkb_mane,(-.16,-.55,-.42),(.16,.30,.20),.0072),
    mesh('upper',tkb_leg(1),(-.14,-.55,-.18),(.14,.15,.22),.010),mesh('lower',tkb_leg(0),(-.08,-.61,-.27),(.08,.07,.07),.0070,hoof_paint)])

# --- Kapre: seated on the branch, knees drawn up, twice a man
def kpr_body(P):
    Q=sym(P); d=U(ell(P,(0,.55,-.02),(.40,.46,.30)),ell(P,(0,.10,.0),(.40,.26,.33)),.22); d=U(d,cap(Q,(.10,.92,-.02),(.42,.86,.0),.17,.16),.15)
    d=U(d,cap(Q,(.20,.05,.10),(.34,.40,.66),.185,.125),.10); d=U(d,cap(Q,(.34,.40,.66),(.30,-.42,.70),.125,.075),.07); d=U(d,ell(Q,(.30,-.48,.80),(.105,.065,.20)),.05)
    for k in range(5): d=U(d,ell(Q,(.225+.038*k,-.50,.975-.012*abs(k-1)),(.022,.024,.035)),.012)
    d=U(d,cap(P,(0,.95,.0),(0,1.12,.07),.15,.13),.10); return d+fur(P,62,.010)
def kpr_arm(P):   # shoulder at origin, resting on a knee, hand near the mouth on one side only by posing
    d=U(cap(P,(0,0,0),(.05,-.50,.12),.125,.085),cap(P,(.05,-.50,.12),(.0,-.38,.60),.085,.055),.06); d=U(d,ell(P,(0,-.375,.68),(.075,.050,.095)),.04)
    for k in range(4): d=U(d,cap(P,(-.055+.036*k,-.375,.74),(-.055+.036*k,-.430,.835),.022,.015),.012)
    return d+fur(P,66,.008)*step(.66,.5,P[:,2])
def kpr_head(P):
    Q=sym(P); d=U(ell(P,(0,.12,.0),(.155,.185,.165)),ell(P,(0,.0,.07),(.120,.110,.110)),.07); d=U(d,cap(Q,(.02,.155,.150),(.095,.150,.110),.026,.020),.03); d=S(d,ell(Q,(.060,.110,.165),(.034,.022,.030)),.02)
    d=U(d,ell(P,(0,.070,.185),(.040,.042,.034)),.03); d=U(d,ell(Q,(.032,.055,.175),(.022,.018,.022)),.014); d=U(d,ell(P,(0,-.012,.155),(.062,.032,.035)),.02); d=S(d,ell(P,(0,-.012,.190),(.052,.006,.03)),.006); d=U(d,ell(Q,(.160,.09,-.01),(.020,.060,.040)),.02); return d
def kpr_hair(P):
    x,y,z=P.T; d=ell(P,(0,.16,-.03),(.180,.190,.175)); d=S(d,ell(P,(0,.075,.17),(.115,.115,.12)),.02)
    for i in range(34):
        t=(i/33-.5)*5.0; s=np.sin(i*4.7); d=U(d,cap(P,(np.sin(t)*.15,.10+.03*s,-.02+np.cos(t)*.13),(np.sin(t)*(.20+.03*s),-.24-.12*abs(s),-.02+np.cos(t)*.17),.034,.006),.02)
    for i in range(11): d=U(d,cap(P,(.022*(i-5),-.045,.135),(.026*(i-5),-.27-.05*(i%3),.175),.022,.004),.014)   # beard
    d=np.maximum(d,-ell(P,(0,.11,-.01),(.140,.165,.150))); return d+.004*np.sin((x+.3*z)*210+6*np.sin(y*14))
def kpr_paint(v): k=np.exp(-(((np.abs(v)-A(.060,.110,.150))/A(.035,.025,.04))**2).sum(1))[:,None]; return np.ones((len(v),3),'float32')*(1-.75*k)
def make_kapre(): return write('kapre',[mesh('body',kpr_body,(-.75,-.60,-.42),(.75,1.30,1.08),.021),mesh('arm',kpr_arm,(-.20,-.62,-.16),(.20,.18,.90),.0135),mesh('head',kpr_head,(-.20,-.13,-.19),(.20,.33,.24),.0062,kpr_paint),mesh('hair',kpr_hair,(-.28,-.45,-.26),(.28,.38,.27),.0078)])

# --- Rosa
def lady_dress(P):
    x,y,z=P.T; Q=sym(P); t=np.clip((1.02-y)/.95,0,1); w=.105+.16*t**1.2; dp=.085+.15*t**1.2; r=np.sqrt((x/w)**2+(z/dp)**2); d=(r-1)*np.minimum(w,dp); d=np.maximum(d,y-1.02); d=np.maximum(d,.06-y)*.8
    a=np.arctan2(x,z); d=d+(.004+.020*t)*np.sin(a*11+2.0*np.sin(y*3.1))*t+.004*folds(P,4,20)
    d=U(d,ell(P,(0,1.13,.0),(.135,.17,.088)),.06); d=U(d,ell(Q,(.055,1.155,.065),(.050,.048,.035)),.04); d=U(d,cap(Q,(.03,1.29,-.01),(.140,1.255,-.01),.040,.045),.05)
    d=U(d,ell(Q,(.142,1.225,-.006),(.082,.112,.070)),.04)                          # butterfly sleeves, soaked and fallen
    d=U(d,cap(P,(0,1.30,-.01),(0,1.40,-.01),.050,.044),.03); return S(d,(y-.10-.03*np.sin(a*7)-.02*np.sin(a*17)),.01)
def lady_paint(v): w=step(1.315,1.335,v[:,1])[:,None]; g=(.75+.25*step(.1,.7,v[:,1]))[:,None]; return (np.ones((len(v),3),'float32')*g)*(1-w)+A(.62,.52,.47)*w
def lady_hair(P):
    x,y,z=P.T; d=ell(P,(0,.182,-.018),(.086,.094,.104))
    for i in range(44):
        t=(i/43-.5)*6.1; s=np.sin(i*7.3)
        if abs(t)<.20: continue
        L=.62+.10*s if abs(t)>.75 else .34+.05*s
        d=U(d,cap(P,(np.sin(t)*.075,.175+.015*s,-.015+np.cos(t)*.086),(np.sin(t)*(.098+.012*s),.17-L,-.01+np.cos(t)*(.098 if abs(t)>.75 else .112)),.0150,.0030),.007)
    d=np.maximum(d,-ell(P,(0,.165,-.012),(.070,.080,.088))); return d+.0016*np.sin((x+.3*z+.010*np.sin(y*22))*720)
def make_lady():
    p={**BASE,'jaw':.86,'cheek':.80,'nose':.88,'brow':.6,'lip':1.0,'fem':1,'eye':1.25,'age':.25}
    return write('lady',[mesh('dress',lady_dress,(-.36,.04,-.32),(.36,1.46,.32),.0098,lady_paint),mesh('skin',head_fn(p),(-.095,-.085,-.115),(.095,.265,.125),.0026,head_paint(p),head_masks),mesh('hair',lady_hair,(-.15,-.58,-.15),(.15,.30,.14),.0050)])

# --- Manananggal: ragged blouse over the cut, wings of skin, and what she leaves standing
def mng_cloth(P):
    x,y,z=P.T; d=ell(P,(0,.40,.0),(.150,.235,.105)); d=U(d,cap(sym(P),(.02,.565,-.01),(.170,.550,-.005),.048,.046),.05); a=np.arctan2(x,z); d=np.maximum(d,.19+.035*np.sin(a*5)+.03*np.sin(a*13)-y); d=np.maximum(d,-(ell(P,(0,.40,.0),(.138,.225,.093)))); return S(d,ell(P,(0,.66,.06),(.085,.10,.09)),.02)+.005*folds(P,9,40)
def wing(tip):
    def fn(P):
        x,y,z=P.T; L=.95 if not tip else 1.05; u=np.clip(x/L,0,1)
        drop=(.62-.10*u if not tip else .52*(1-u)**.8+.02); scal=.09*np.abs(np.sin(u*np.pi*(3 if not tip else 2.5))); sheet=np.abs(z-.05*np.sin(u*3)-.03*np.sin(y*9))-.0088-.0015*np.sin(x*60)*np.sin(y*40)
        d=np.maximum(np.maximum(sheet,y-.004),np.maximum(-(y+drop-scal),np.maximum(-x,x-L))); d=U(d,cap(P,(0,0,0),(L,.0 if not tip else -.05,0),.030 if not tip else .020,.018 if not tip else .005),.014)
        for k in range(3 if not tip else 2):
            ux=(k+1)/(3. if not tip else 2.6)*L; d=U(d,cap(P,(0 if tip else L*.98,0,0),(ux*(.78 if not tip else 1.),-(.60-.05*k if not tip else .50-.17*k),.05*np.sin(ux/L*3)),.0125,.005),.008)
        if tip: d=U(d,cap(P,(0,0,0),(-.03,.14,.03),.014,.003),.01)
        return d
    return fn
def wing_paint(v): e=step(-.02,-.12,v[:,1])[:,None]; return np.ones((len(v),3),'float32')*(1-e)+A(1.25,.62,.55)*e
def half(P):   # skirt and bare feet, cut at the waist
    x,y,z=P.T; Q=sym(P); t=np.clip((.98-y)/.75,0,1); w=.125+.10*t; r=np.sqrt((x/w)**2+(z/(w*.82))**2); d=(r-1)*w*.8; a=np.arctan2(x,z); d=d+.015*t*np.sin(a*9+y*4); d=np.maximum(np.maximum(d,y-.98),.24-y)*.85
    d=U(d,cap(Q,(.075,.40,.0),(.080,.07,-.01),.050,.034),.01); return U(d,ell(Q,(.082,.034,.05),(.040,.030,.100)),.02)
def half_top(P):
    x,y,z=P.T; d=np.maximum(ell(P,(0,.90,0),(.120,.16,.098)),y-1.00-.012*np.sin(x*60)*np.sin(z*70)); d=U(d,cap(P,(0,.92,-.045),(0,1.055,-.05),.020,.014),.01)
    for k in range(6): d=U(d,ell(P,(.055*np.cos(k*1.1),1.0,.035*np.sin(k*1.1)+.01),(.026,.020,.024)),.012)
    return d
def half_paint(v): w=step(.225,.20,v[:,1])[:,None]; return np.ones((len(v),3),'float32')*(1-w)+A(1.7,1.25,1.0)*w
def make_mananang(): return write('mananang',[mesh('cloth',mng_cloth,(-.25,.10,-.14),(.25,.66,.14),.0062),mesh('wing1',wing(0),(-.06,-.68,-.06),(1.0,.05,.12),.0095,wing_paint),mesh('wing2',wing(1),(-.08,-.60,-.06),(1.10,.18,.12),.0095,wing_paint)])
def make_half(): return write('lower_half',[mesh('cloth',half,(-.26,.0,-.22),(.26,1.0,.22),.0085,half_paint),mesh('skin',half_top,(-.15,.80,-.13),(.15,1.10,.13),.0058,flat((.62,.12,.10)))])

# --- Tiktik, the bird that is not quite a bird
def bird(P):
    x,y,z=P.T; Q=sym(P); d=U(ell(P,(0,0,-.02),(.075,.070,.150)),ell(P,(0,.045,.150),(.050,.048,.058)),.05); d=U(d,cap(P,(0,.040,.19),(0,.015,.345),.018,.004),.012); d=U(d,cap(Q,(.02,-.0,-.14),(.055,-.01,-.32),.022,.010),.02); d=U(d,cap(Q,(.028,-.05,-.03),(.034,-.17,-.01),.010,.007),.012); return d+fur(P,230,.0030)
def bwing(P):
    x,y,z=P.T; u=np.clip(x/.55,0,1); d=np.maximum(np.maximum(np.abs(y-.05*np.sin(u*3))-.0095,-x),np.maximum(z-.055+.09*u*u,-(z+.17*(1-u*.55)+.02*np.sin(x*80)))); d=np.maximum(d,x-.56); return U(d,cap(P,(0,0,.03),(.55,.0,-.03),.014,.004),.012)
def make_tiktik_bird(): return write('tiktik_bird',[mesh('body',bird,(-.10,-.20,-.34),(.10,.12,.37),.0055),mesh('wing',bwing,(-.03,-.05,-.22),(.58,.09,.09),.0058)])

ALL=dict(legs=make_legs,dog=make_dog,tikbalang=make_tikbalang,kapre=make_kapre,lady=make_lady,mananang=make_mananang,half=make_half,bird=make_tiktik_bird)
if __name__=='__main__':
    os.makedirs(OUT,exist_ok=True)
    with ProcessPoolExecutor(5) as ex:
        for r in [ex.submit(ALL[w]) for w in (sys.argv[1:] or ALL)]: print(r.result(),flush=True)
