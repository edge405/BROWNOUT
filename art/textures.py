"""Generates tileable surface textures and printed matter. Run: python art/textures.py [surfaces|labels|town|signs|icon] (all by default)"""
import os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','assets'); T=R+'/textures/'; L=R+'/labels/'
rg=np.random.default_rng(8)
def fbm(n,beta=2.0,lo=1,hi=1e9,ax=1.,ay=1.):
    f=np.fft.fftfreq(n)*n; X,Y=np.meshgrid(f/ax,f/ay); r=np.hypot(X,Y); r[0,0]=1
    s=np.where((r>=lo)&(r<=hi),r**(-beta/2),0); s[0,0]=0
    h=np.fft.ifft2(np.fft.fft2(rg.normal(size=(n,n)))*s).real; h-=h.mean(); return h/(h.std()+1e-9)
def ss(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def mix(a,b,t): t=np.asarray(t)[...,None]; return np.asarray(a,float)*(1-t)+np.asarray(b,float)*t
def img(a): return Image.fromarray((np.clip(a,0,1)*255).round().astype('uint8'))
def nrm(h,k):
    dx=(np.roll(h,-1,1)-np.roll(h,1,1))*k; dy=(np.roll(h,-1,0)-np.roll(h,1,0))*k
    v=np.stack([-dx,dy,np.ones_like(h)],-1); return v/np.linalg.norm(v,axis=-1,keepdims=True)*.5+.5
def save(name,alb,h,k,rough):
    img(alb).save(T+name+'_a.png'); img(nrm(h,k)).save(T+name+'_n.png'); img(rough).save(T+name+'_r.png')
def surfaces():
    n=512
    # wood: grain runs along U
    g=fbm(n,1.8,ax=.35,ay=9); fine=fbm(n,.8,ax=.10,ay=16); w=np.sin(g*3.2+fbm(n,3)*1.4); bl=fbm(n,2.4)
    v=.62+.16*w+.10*fine*.6+.10*bl
    alb=np.clip(v,0,1.2)[...,None]*np.array([1.,.93,.86]); wear=ss(1.0,2.2,fbm(n,1.8)); alb=mix(alb,[.88,.82,.74],wear*.35)
    save('wood',alb*.86,w*.30+fine*.30,.40,.66+.08*fine-.12*wear)
    # painted plywood, chipped to bare wood
    p=fbm(n,2.1); chip=ss(1.75,1.95,p+.35*fbm(n,.8,30)); drip=fbm(n,1.7,ax=12,ay=1)
    paint=(.80+.05*fbm(n,2.)+.05*drip)[...,None]*np.ones(3); paint=mix(paint,[.42,.33,.26],chip); paint=mix(paint,[.5,.46,.40],ss(.9,2.4,drip)*.5)
    save('paint',paint,-chip*2.5+.15*fine,1.4,.62+.25*chip+.05*bl)
    # cement
    c=fbm(n,1.9); pit=ss(1.9,2.6,fbm(n,.6,25)); stain=ss(.3,2.,fbm(n,2.8))
    save('cement',(.60+.055*c-.16*pit-.14*stain)[...,None]*np.array([1.,.98,.94]),c*.35+fbm(n,.7,20)*.25-pit*2,1.2,.86-.14*stain)
    # unplastered hollow blocks 2 x 5
    yy,xx=np.mgrid[0:n,0:n]/n; row=np.floor(yy*5); u=(xx*2+.5*(row%2))%1; vv=(yy*5)%1
    ed=np.minimum(np.minimum(u,1-u)*2.5,np.minimum(vv,1-vv)); mort=1-ss(.035,.075,ed+.012*fbm(n,1.,8))
    idx=(row*7+np.floor(xx*2+.5*(row%2))%2*3).astype(int); tone=rg.uniform(-.06,.06,64)[idx%64]
    save('block',mix((.50+tone+.05*c-.12*pit)[...,None]*np.array([1.,.98,.95]),[.62,.60,.56],mort*.8),-(mort*2.2)+fbm(n,.8,15)*.4+c*.3,1.3,.92+0*c)
    # corrugated GI roofing with rust
    ph=np.sin(xx*2*np.pi*8); rust=ss(.35,1.5,fbm(n,1.8,ax=1,ay=2)+.3*fbm(n,.8,20))
    save('gi',mix((.56+.05*fbm(n,1.5,ax=8,ay=1))[...,None]*np.array([.95,1.,1.03]),(.30+.07*fbm(n,1.))[...,None]*np.array([1.35,.74,.45]),rust),ph*9+rust*.6*fbm(n,.7,20),1.,.42+.45*rust)
    # asphalt with puddle basins in roughness
    s=fbm(n,.35,40); d=fbm(n,2.6); pud=ss(.15,.75,d); cr=ss(.985,1.,1-np.abs(fbm(n,2.0))*.35)
    save('asphalt',((.20+.055*s)*(1-.45*pud)-.08*cr)[...,None]*np.array([1.,1.02,1.05]),(s*.55-cr*2)*(1-pud),1.1,(.70+.08*s)*(1-pud)+.04*pud)
    # printed linoleum floor, worn along the walkway
    q=8; cx,cy=(xx*q)%1-.5,(yy*q)%1-.5; dm=np.abs(cx)+np.abs(cy); chk=(np.floor(xx*q)+np.floor(yy*q))%2
    lin=mix(np.broadcast_to([.55,.40,.27],(n,n,3)),[.36,.17,.12],chk); lin=mix(lin,[.80,.70,.50],ss(.03,.0,np.abs(dm-.36))); lin=mix(lin,[.24,.33,.28],ss(.16,.13,dm)); seam=ss(.485,.5,np.maximum(np.abs(cx),np.abs(cy)))
    lin=mix(lin,[.12,.09,.07],seam*.6); sc=ss(1.1,2.4,fbm(n,1.3,ax=7,ay=1)); dirt=ss(-.2,2.,fbm(n,2.2))
    lin=mix(lin,[.50,.43,.35],sc*.45); lin=lin*(1-.38*dirt[...,None])
    save('lino',lin,-seam*1.5+sc*.25*fine+.12*bl,1.,.38+.30*dirt+.16*sc)
    # utility: noise channels, droplets
    img(np.stack([fbm(n,b,l)*.17+.5 for b,l in ((2.2,2),(1.2,6),(.5,40),(3.,1))],-1)).save(T+'noise.png')
    H=np.zeros((n,n)); M=np.zeros((n,n))
    for _ in range(1150):
        r=rg.choice([2.2,3.,4.2,6.5],p=[.45,.3,.18,.07])*rg.uniform(.8,1.2); x,y=rg.integers(0,n,2); k=int(r*1.8)+2; o=np.arange(-k,k+1); X,Y=np.meshgrid(o,o); e=1-(X**2+(Y/rg.uniform(1.,1.45))**2)/r**2
        iy,ix=np.ix_((y+o)%n,(x+o)%n); hh=np.sqrt(np.clip(e,0,1))*r; H[iy,ix]=np.maximum(H[iy,ix],hh); M[iy,ix]=np.maximum(M[iy,ix],ss(0,.25,e))
    N=nrm(H,.55); st=ss(.9,1.7,fbm(n,1.4,ax=26,ay=1))
    Image.fromarray((np.clip(np.stack([N[...,0],N[...,1],M,st],-1),0,1)*255).astype('uint8'),'RGBA').save(T+'drops.png')
    # flashlight cookie: hot centre, rings of a cheap reflector
    y2,x2=np.mgrid[0:256,0:256]/255*2-1; r2=np.hypot(x2,y2); k=np.clip(1-r2**2.6,0,1)*(.82+.18*np.cos(r2*17))*(1+.05*np.sin(np.arctan2(y2,x2)*3+1))+.55*np.exp(-(r2/.33)**2); k/=k.max()
    img(np.stack([k,k*.985,k*.95],-1)).save(T+'beam.png')
    # cloth print for curtains and Lola's shawl
    D=np.broadcast_to([.93,.90,.86],(n,n,3)).copy()
    for _ in range(58):
        x,y=rg.integers(0,n,2); r=rg.uniform(13,27); col=[(.62,.18,.20),(.80,.47,.22),(.30,.36,.52)][rg.integers(3)]; o=np.arange(-34,35); X,Y=np.meshgrid(o,o); a=np.arctan2(Y,X); q=np.hypot(X,Y)/r; f=ss(1.,.9,q/(.72+.28*np.cos(a*5+x)));
        iy,ix=np.ix_((y+o)%n,(x+o)%n); D[iy,ix]=mix(D[iy,ix],col,f); D[iy,ix]=mix(D[iy,ix],(.95,.78,.35),ss(.26,.2,q))
    wv=np.sin(xx*np.pi*2*128)*np.sin(yy*np.pi*2*128); save('floral',D*(.88+.05*wv[...,None]),wv*.5,.6,.9+0*wv)

def hair():
    """Four locks side by side. Red: strand shade. Green: greying. Alpha: strands thin out towards the tip."""
    W,H=512,1024; r=np.random.default_rng(4); out=np.zeros((H,W,4)); y=np.arange(H)/H; X=np.arange(W)
    for lock in range(4):
        x0=lock*128
        for k in range(95):
            u=r.beta(1.6,1.6); c=x0+8+u*112; drift=(r.normal()*6+(u-.5)*-26*r.uniform(.2,1))*y**1.6+3*np.sin(y*r.uniform(3,9)+r.uniform(0,6)); end=r.uniform(.55,1.0); w=r.uniform(.9,2.0); sh=r.uniform(.25,1); gr=r.random()
            px=np.clip(c+drift,x0+3,x0+124); d=np.abs(X[None,:]-px[:,None]); a=np.clip(1.25-d/(w*(1.05-.75*y[:,None]/end)),0,1)*(y[:,None]<end); m=a>out[...,3]*.9
            out[...,0]=np.where(m,sh*(.75+.25*np.cos(d/w)),out[...,0]); out[...,1]=np.where(m,gr,out[...,1]); out[...,3]=np.maximum(out[...,3],a)
        out[:90,x0+10:x0+118,3]=np.maximum(out[:90,x0+10:x0+118,3],(1-np.arange(90)/90)[:,None]*.9)
    fill=out[...,3]<.02; out[fill,0]=.45; img(out).save(T+'hair.png')
def labels():
    # --- printed matter
    F=lambda f,s: ImageFont.truetype(f'{R}/fonts/{f}.ttf',s)
    AN,BC,KA,KB='Anton-Regular','BarlowCondensed-SemiBold','Kalam-Regular','Kalam-Bold'
    def fit(d,t,box,font,col,maxs=400,stroke=0,sf=None):
        x0,y0,x1,y1=box; s=maxs
        while s>6:
            b=d.textbbox((0,0),t,font=F(font,s),stroke_width=stroke,align='center')
            if b[2]-b[0]<=x1-x0 and b[3]-b[1]<=y1-y0: break
            s-=2
        d.multiline_text(((x0+x1)/2-(b[0]+b[2])/2,(y0+y1)/2-(b[1]+b[3])/2),t,font=F(font,s),fill=col,stroke_width=stroke,stroke_fill=sf,align='center')
    def age(im,k=.10,edge=.0):
        a=np.asarray(im.convert('RGB'),float)/255; h,w=a.shape[:2]; m=max(h,w); m=int(2**np.ceil(np.log2(m))); f=fbm(m,2.)[:h,:w]; g=fbm(m,.7,20)[:h,:w]
        a=a*(1-k*np.clip(f,0,3)[...,None])+k*.22*g[...,None]
        if edge:
            y,x=np.mgrid[0:h,0:w]; e=np.minimum(np.minimum(x,w-x),np.minimum(y,h-y))/min(h,w); a=a*(1-edge*ss(.12,0,e+.02*f))[...,None]
        return img(a)
    # (file, big word, sub line, ground, band, ink)
    ITEMS=[('kape','KAPE','Barako 3-in-1','#7d1d18','#f3d9a0','#3a1410'),('gatas','GATAS','Evaporada','#e9e4d4','#2f63a8','#ffffff'),('asin','ASIN','Pino · 250 g','#2a7fa3','#f4f4ec','#174a63'),('suka','SUKA','Sukang puti','#f0ead6','#2e7a3b','#ffffff'),
     ('toyo','TOYO','Tatak Lina','#e5b52c','#7c1f16','#ffe9b0'),('sardinas','SARDINAS','sa tomato sauce','#c22a1f','#f5c22e','#7a120d'),('pancit','PANCIT','Canton · Kalamansi','#e98a1c','#fff0c4','#8c2f0e'),('kandila','KANDILA','6 piraso','#5a3c8c','#f2e6c8','#3a2263'),
     ('posporo','POSPORO','Sindi agad','#d8c08a','#a11f1c','#ffe6b5'),('sabon','SABON','Panlaba','#1d5fae','#ffe14d','#b51d28'),('baterya','BATERYA','Laki D','#20242c','#d9542b','#ffffff'),('noodles','MAMI','Lasang manok','#f2cf45','#c0301f','#fff3cf')]
    for f,big,sub,ga,ba,ink in ITEMS:
        im=Image.new('RGB',(512,384),ga); d=ImageDraw.Draw(im)
        for i in range(-6,20): d.polygon([(i*44,0),(i*44+16,0),(i*44-60,384),(i*44-76,384)],fill=tuple(int(c*.93) for c in im.getpixel((2,2))) if i%2 else ga)
        d.rounded_rectangle((18,92,494,268),22,fill=ba); d.line((18,80,494,80),fill=ba,width=7); d.line((18,280,494,280),fill=ba,width=7)
        fit(d,big,(38,106,474,254),AN,ink); d.rectangle((60,300,452,352),fill=ba); fit(d,sub,(70,304,442,347),BC,ink,44)
        d.ellipse((222,14,290,70),fill=ba); fit(d,'L',(236,20,276,64),AN,ink,44); age(im,.05).save(L+f+'.png')
    def sheet(name,size,ground,draw,k=.12,e=.25): im=Image.new('RGB',size,ground); draw(ImageDraw.Draw(im),im); age(im,k,e).save(L+name+'.png')
    def sign(d,im):
        for y in range(256): d.line((0,y,2048,y),fill=(int(26+14*y/256),int(84-20*y/256),int(70-14*y/256)))
        d.rectangle((14,14,2033,241),outline='#e8bd62',width=8); fit(d,'TINDAHAN NI LINA',(300,34,1748,196),AN,'#f8e3ad',190,5,'#7c1f16'); fit(d,'BIGAS · DE-LATA · KAPE · YELO · LOAD',(560,196,1488,232),BC,'#f0c566',40)
        for x in (52,1786): d.rounded_rectangle((x,48,x+210,208),16,fill='#a3241b'); fit(d,'BUKAS\n24 ORAS' if x>99 else 'DITO\nNA PO!',(x+18,58,x+192,198),AN,'#ffe7ad',80)
    sheet('sign',(2048,256),'#1a5446',sign,.16,.3)
    sheet('utang',(768,300),'#e9dcb8',lambda d,i:(fit(d,'BAWAL ANG UTANG',(30,30,738,170),AN,'#a01f18',150),fit(d,'ngayon. Bukas, pwede.',(90,180,678,270),KB,'#2b2b33',70)))
    def bilin(d,im):
        fit(d,'MGA BILIN NI LOLA',(50,30,718,120),KB,'#8a1c18',90); d.line((70,126,690,130),fill='#8a1c18',width=5)
        for i,t in enumerate(['1. Bago mag-abot, BILANGIN','    ang kamay. Dalawa lang.','2. Umuulan? Ang tao, BASA.','    Ang tuyo, hindi galing','    sa labas.','3. \'Pag tumalikod ka,','    TINGNAN mo ulit.','4. \'Pag mali, isara agad.']): d.text((56,150+i*92),t,font=F(KB if i in(0,2,6,7) else KA,51),fill='#22283a')
    sheet('bilin',(768,930),'#d9b98a',bilin,.16,.35)
    def bill(d,im):
        d.rectangle((14,14,497,197),outline='#8a5b2c',width=6); d.ellipse((330,34,460,178),outline='#8a5b2c',width=6); d.ellipse((355,56,435,156),fill='#b98a4e'); fit(d,'20',(34,40,180,170),AN,'#7a3f1a',130); fit(d,'DALAWAMPUNG PISO',(176,150,330,186),BC,'#7a3f1a',30)
        for i in range(9): d.line((190,44+i*11,320,44+i*11),fill='#cf9f62',width=3)
    sheet('bill',(512,212),'#e0a860',bill,.14,.15)
    def lista(d,im):
        fit(d,'LISTAHAN',(50,26,718,110),KB,'#8a1c18',90); fit(d,'nabentahan ngayong gabi',(150,108,618,150),KA,'#444a5c',44)
        for i in range(9): d.line((40,226+i*78,728,226+i*78),fill='#9fb3c4',width=3)
        d.line((110,160,110,920),fill='#d08a86',width=3)
    sheet('listahan',(768,930),'#f0ead6',lista,.12,.25)
    def cal(d,im):
        d.rectangle((0,0,600,230),fill='#234f7d'); d.ellipse((400,40,520,160),fill='#f3c04a'); d.polygon([(0,230),(170,90),(330,230)],fill='#2f7650'); d.polygon([(200,230),(400,110),(600,230)],fill='#1f5a44'); fit(d,'OKTUBRE',(30,240,570,340),AN,'#b3221b')
        for i,c in enumerate('LMMHBSL'): fit(d,c,(24+i*80,350,96+i*80,400),BC,'#b3221b' if i==0 else '#222',40)
        for k in range(31): r,c=divmod(k+3,7); fit(d,str(k+1),(28+c*80,408+r*76,92+c*80,470+r*76),BC,'#b3221b' if c==0 else '#222',56)
        d.ellipse((28+3*80-6,408+3*76-6,92+3*80+6,470+3*76+6),outline='#b3221b',width=6)
    sheet('kalendaryo',(600,880),'#efe9da',cal,.1,.2)
    sheet('yelo',(512,360),'#f2f0e4',lambda d,i:(fit(d,'YELO',(30,20,482,220),AN,'#1f5fa8',220),fit(d,'P5 · ice water P3',(50,240,462,330),KB,'#9c1f1a',70)))
    sheet('load',(512,360),'#f4d63d',lambda d,i:(fit(d,'E-LOAD',(24,20,488,190),AN,'#12386e',220),d.rectangle((24,204,488,336),fill='#12386e'),fit(d,'LAHAT NG NETWORK',(44,216,468,324),AN,'#f4d63d',90)))
    def presyo(d,im):
        fit(d,'PRESYO',(30,16,482,110),AN,'#a01f18',110)
        for i,(a,b) in enumerate([('Kape','12'),('Gatas','32'),('Asin','10'),('Suka','18'),('Toyo','20'),('Sardinas','27'),('Kandila','25'),('Posporo','3'),('Sabon','15')]): d.text((40,120+i*62),a,font=F(KB,50),fill='#20242f'); d.text((370,120+i*62),'P'+b,font=F(KB,50),fill='#a01f18')
    sheet('presyo',(512,700),'#ece4cd',presyo)
    def bigas(d,im):
        d.rectangle((0,0,512,90),fill='#1f6b3a'); d.rectangle((0,422,512,512),fill='#1f6b3a'); fit(d,'BIGAS',(30,110,482,300),AN,'#a3241b',200); fit(d,'SINANDOMENG · 50 KG',(40,320,472,400),BC,'#1f6b3a',70)
    sheet('bigas',(512,512),'#ded6bf',bigas,.18)
    sheet('garapon',(512,200),'#f6efd9',lambda d,i:fit(d,'KENDI  P1',(30,20,482,180),AN,'#c02a62',150))
def town():
    # ground, bark and canopy for the barangay
    global rg; rg=np.random.default_rng(31); n=512
    a=fbm(n,2.2); f=fbm(n,.9,18); wet=ss(.25,1.0,-fbm(n,2.6)); peb=ss(1.3,1.9,fbm(n,.4,45)); tuft=ss(.7,1.6,fbm(n,1.5,8))*(1-wet)
    m=mix((.34+.05*a+.04*f)[...,None]*np.array([1.,.86,.68]),[.40,.39,.36],peb*.7); m=mix(m,(.27+.08*fbm(n,.5,50))[...,None]*np.array([.80,1.,.52]),tuft*.75); m=m*(1-.42*wet[...,None])
    save('mud',m,(a*.8+f*.5+peb*1.2+tuft*fbm(n,.3,60)*.9)*(1-wet),1.5,(.86+.05*f)*(1-wet)+.07*wet)
    k=fbm(n,1.7,ax=5,ay=.8); cr=ss(.55,1.,1-np.abs(k)*.9); g=fbm(n,.9,12)
    save('bark',mix((.55+.07*g+.06*fbm(n,2.))[...,None]*np.array([1.,.92,.80]),[.17,.14,.11],cr*.7),-cr*3+g*.5,1.3,.93+0*k)
    im=Image.new('RGBA',(n,n),(70,92,52,0)); d=ImageDraw.Draw(im)
    for i in range(430):   # one spray of leaves, thinning toward its edge
        a0,rr=rg.uniform(0,6.283),225*rg.uniform(0,1)**.62; x,y=256+rr*np.cos(a0)*(1+.12*np.sin(a0*3)),256+rr*np.sin(a0); L=rg.uniform(30,58); w=L*rg.uniform(.26,.40); t=rg.uniform(0,6.28); c=rg.uniform(.55,1.25); col=(int(118*c),int(150*c),int(84*c),255); u=np.array([np.cos(t),np.sin(t)]); v=np.array([-u[1],u[0]])
        pts=[np.array([x,y])+u*L*(q-.5)+v*w*.5*np.sin(np.pi*q**.8)*sg for sg,qs in ((1,np.linspace(0,1,8)),(-1,np.linspace(1,0,8))) for q in qs]
        for ox in (0,):
            for oy in (0,):
                if -60<x+ox<n+60 and -60<y+oy<n+60: d.polygon([(a_[0]+ox,a_[1]+oy) for a_ in pts],fill=col); e=u*L*.45; d.line((x+ox-e[0],y+oy-e[1],x+ox+e[0],y+oy+e[1]),fill=tuple(int(q*.72) for q in col[:3])+(255,),width=2)
    im.save(T+'leaf_a.png'); lum=np.asarray(im.convert('L'),float)/255; img(nrm(lum*3,1.)).save(T+'leaf_n.png'); img(.62+0*lum).save(T+'leaf_r.png')
def signs():
    F=lambda f,s: ImageFont.truetype(f'{R}/fonts/{f}.ttf',s)
    AN,BC,KB='Anton-Regular','BarlowCondensed-SemiBold','Kalam-Bold'
    def fit(d,t,box,font,col):
        x0,y0,x1,y1=box; s=400
        while s>6:
            b=d.textbbox((0,0),t,font=F(font,s),align='center')
            if b[2]-b[0]<=x1-x0 and b[3]-b[1]<=y1-y0: break
            s-=2
        d.multiline_text(((x0+x1)/2-(b[0]+b[2])/2,(y0+y1)/2-(b[1]+b[3])/2),t,font=F(font,s),fill=col,align='center')
    def age(im,k=.14,edge=.3):
        a=np.asarray(im.convert('RGB'),float)/255; h,w=a.shape[:2]; m=int(2**np.ceil(np.log2(max(h,w)))); f=fbm(m,2.)[:h,:w]; run=fbm(m,1.6,ax=16,ay=1)[:h,:w]; a=a*(1-k*np.clip(f,0,3)[...,None]); a=mix(a,[.40,.24,.15],ss(1.,2.6,run)*.6)
        y,x=np.mgrid[0:h,0:w]; e=np.minimum(np.minimum(x,w-x),np.minimum(y,h-y))/min(h,w); return img(a*(1-edge*ss(.12,0,e+.02*f))[...,None])
    def sheet(name,size,ground,draw,k=.14,e=.3): im=Image.new('RGB',size,ground); draw(ImageDraw.Draw(im)); age(im,k,e).save(L+name+'.png')
    def board(a,b,band,ink,sub):
        def go(d): d.rectangle((10,10,1013,141),outline=ink,width=5); fit(d,a,(40,18,984,98),AN,ink); d.rectangle((40,104,984,136),fill=band); fit(d,b,(60,106,964,133),BC,sub)
        return go
    sheet('barangay',(1024,152),'#e6dfc8',board('BARANGAY SAN ROQUE','TANGGAPAN NG PUNONG BARANGAY · KGG. R. MAGSINO','#1c4f86','#1c4f86','#f5efd8'))
    sheet('kapilya',(1024,180),'#efe8d6',lambda d:(fit(d,'KAPILYA NI SAN ROQUE',(40,18,984,110),AN,'#6d2f22'),fit(d,'Misa: Linggo, 6:00 ng umaga',(200,120,824,166),BC,'#4d4238')))
    sheet('botika',(1024,152),'#f1f3ee',board('BOTIKA NG BAYAN','GAMOT · BITAMINA · GATAS','#1f7a45','#1f7a45','#f1f3ee'))
    sheet('barbero',(1024,164),'#cfd9e2',board('BARBERO NI MANG TONYO','GUPIT · AHIT · KUWENTO','#a3241b','#1b3566','#fff1d0'))
    def danger(d): d.rectangle((8,8,247,311),outline='#1a1a1a',width=8); d.polygon([(140,30),(76,150),(120,150),(98,232),(180,112),(134,112),(160,30)],fill='#1a1a1a'); fit(d,'PANGANIB',(20,240,236,300),AN,'#a3130f')
    sheet('danger',(256,320),'#e9bd22',danger)
    def nawa(d):
        fit(d,'NAWAWALA',(24,18,360,96),AN,'#a01712'); d.rectangle((92,108,292,328),fill='#8f8a7d'); d.ellipse((146,142,238,250),fill='#c9b79c'); d.pieslice((86+42,120,256,250),180,360,fill='#2a241f'); d.rectangle((128,184,146,300),fill='#2a241f'); d.rectangle((238,184,256,300),fill='#2a241f'); d.pieslice((112,248,272,410),180,360,fill='#e6e1d4')
        for x in (174,210): d.ellipse((x-5,196,x+5,204),fill='#241c16')
        d.line((180,228,204,228),fill='#7a4a3c',width=3); fit(d,'ROSA D., 19',(40,338,344,384),BC,'#26221d'); fit(d,'huling nakita sa may balon',(30,392,354,430),KB,'#26221d'); fit(d,'Oktubre 1986',(60,440,324,486),BC,'#5a5348')
    sheet('nawawala',(384,512),'#ddd2b4',nawa,.2,.45)
    def fiesta(d):
        for i in range(20): d.polygon([(480,288),(480+900*np.cos(i*.314),288+900*np.sin(i*.314)),(480+900*np.cos(i*.314+.157),288+900*np.sin(i*.314+.157))],fill='#e0a52c')
        fit(d,'MALIGAYANG',(150,40,810,170),AN,'#8d1b14'); fit(d,'PISTA!',(150,170,810,430),AN,'#8d1b14'); fit(d,'Barangay San Roque',(200,450,760,530),KB,'#1d3d66')
    sheet('fiesta',(960,576),'#efc255',fiesta)
    sheet('bawal',(512,308),'#d9d3c0',lambda d:(fit(d,'BAWAL\nBUKSAN',(40,20,472,226),AN,'#8d1b14'),fit(d,'Utos ng Kapitan, 1986',(60,238,452,290),BC,'#322c26')))
    def hal(d):
        d.rectangle((0,0,480,150),fill='#1c4f86'); fit(d,'MAGSINO',(24,14,456,136),AN,'#f6e7b0'); d.ellipse((150,190,330,410),fill='#a9815f'); d.pieslice((140,170,340,360),180,360,fill='#c9c6bd'); d.pieslice((70,390,410,700),180,360,fill='#f0eee4')
        for x in (208,272): d.ellipse((x-8,284,x+8,296),fill='#1a1512')
        d.arc((196,310,284,370),20,160,fill='#5f2b20',width=6); d.rectangle((0,500,480,624),fill='#a3241b'); fit(d,'KAPITAN MULI!',(24,508,456,570),AN,'#fff1cf'); fit(d,'Subok na. Mula pa 1989.',(40,574,440,616),BC,'#fff1cf')
    sheet('halalan',(480,624),'#e9e4d2',hal,.16,.4)
def icon():
    im=Image.new('RGB',(1024,1024),'#0b111d'); g=Image.new('L',im.size); ImageDraw.Draw(g).ellipse((120,20,904,800),fill=150)
    im.paste('#c9822f',(0,0),g.filter(ImageFilter.GaussianBlur(120))); d=ImageDraw.Draw(im); d.rectangle((0,640,1024,1024),fill='#3a2115'); d.rectangle((0,606,1024,650),fill='#a8693f')
    for x,c,s in ((225,'#c98a5e',1.),(799,'#c98a5e',1.),(512,'#cfd3cb',1.22)):
        y=560; d.rounded_rectangle((x-78*s,y-60,x+78*s,y+110*s),50,fill=c)
        for i,l in enumerate((150,185,175,135)): fx=x+(-58+i*39)*s; d.rounded_rectangle((fx-17*s,y+60,fx+17*s,y+(80+l)*s),16,fill=c)
        d.line((x-60*s,y-5,x-122*s,y+90*s),fill=c,width=int(34*s)); d.ellipse((x-139*s,y+72*s,x-105*s,y+108*s),fill=c)
    im.resize((256,256),Image.LANCZOS).save(R+'/icon.png')
if __name__=='__main__':
    for part in sys.argv[1:] or ['surfaces','hair','labels','town','signs','icon']: dict(hair=hair,surfaces=surfaces,labels=labels,town=town,signs=signs,icon=icon)[part]()
