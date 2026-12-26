"""Who gets built. Shape numbers are explained in body.shape, skin numbers in paint.skin, clothes in outfits.dress."""
OLD = dict(browc=(.22,.20,.19), hairc=(.34,.33,.32))
def kapre_coat(b, v):
    low = b.fur(v, (b.ISARM > .5) & (b.AX < .62) | ((b.Z < .60) & (b.Z > .10)) & (b.ISARM < .5), 2300, .085, 2, .017); body = b.fur(v, (b.Z > 1.02) & (b.Z < 1.40) & (b.ISARM < .5) & ((b.B.Y > .02) | (b.Z > 1.22)), 1500, .075, 5, .017); return [low, body]
def tik_coat(b, v):
    back = b.spine_line(v, 1.690, 1.10, 18); mane = b.ridge(v, back, 420, .26, 3, .022); legs = b.fur(v, (b.Z < .66) & (b.Z > .10) & (b.ISARM < .5), 1500, .055, 6, .013); arms = b.fur(v, (b.ISARM > .5) & (b.AX < .55), 700, .05, 7, .012); return [mane, legs, arms, b.tail(v, .70)]
def aso_coat(b, v):
    ridge = b.ridge(v, b.spine_line(v, 1.665, .98, 22), 460, .15, 3, .022, .020); body = b.fur(v, ((b.ISARM > .5) & (b.AX < .60)) | ((b.Z < 1.42) & (b.Z > .10)) & (b.ISARM < .5), 4200, .062, 6, .014); neck = b.fur(v, (b.Z > 1.36) & (b.Z < 1.52) & (b.B.Y > -.09), 700, .085, 8, .013); return [ridge, body, neck, b.tail(v, .50)]
CLAWS = dict(hand=(1.10,.92), thumb=(1.30,.82), index=(1.45,.80), middle=(1.50,.80), ring=(1.48,.80), pinky=(1.45,.78))
FIGURES = dict(
 berto = dict(shape=dict(wide=.25, jaw=.35, nose_w=.7, bags=.8, jowl=.5, hollow=.35, hood=.6, brow=.4, ear=.8, belly=.7, girth=.2, neck=.1, stoop=.25),
              skin=dict(age=.75, stubble=.8, brow=1.25, hairline=1.640, moles=((.031,1.531,.0014),), **OLD), hair='crop', wear='kapote'),
 nena  = dict(shape=dict(fem=.85, wide=.55, fat=.75, cheek=.4, nose_w=.45, bags=.35, jowl=.25, lip=.25, belly=.8, girth=1.1, jaw=.1, neck=.25),
              skin=dict(age=.35, brow=.8, arch=.5, lips=(.95,.55,.55), moles=((-.018,1.512,.0013),)), hair='bun', wear='duster', towel=True),
 totoy = dict(shape=dict(fem=.10, wide=-.35, jaw=-.9, chin=-.5, cheek=.1, fat=.15, ear=1.1, nose_tip=.3, girth=-.9, neck=-.5, lip=.2, hood=-.2),
              skin=dict(age=0., brow=.95, hairline=1.626), hair='fringe', wear='jersey'),
 joy   = dict(shape=dict(fem=.95, wide=-.1, jaw=-.2, chin=.1, cheek=.35, nose_tip=.2, lip=.35, tilt=.5, bags=.25),
              skin=dict(age=.05, tired=.5, brow=.75, arch=.8, lips=(1.0,.58,.58), moles=((.020,1.478,.0012),)), hair='ponytail', wear='scrubs', vneck=True),
 dado  = dict(shape=dict(jaw=.6, chin=.35, cheek=.4, hollow=.3, nose_w=.3, brow=.6, hood=.2, girth=.1, neck=.15, temple=.3),
              skin=dict(age=.30, stubble=.9, moustache=.75, brow=1.2, hairline=1.636), hair='crop', wear='shirt', towel=True, cap=True),
 ising = dict(shape=dict(fem=.9, hollow=.95, bags=1., jowl=.75, hood=.9, nose_w=.35, nose_tip=-.5, lip=-.7, sock=.4, ear=.5, stoop=1., girth=-.5, slope=.8),
              skin=dict(age=1.15, brow=.55, lips=(.86,.66,.62), hairline=1.622, browc=(.42,.40,.38), hairc=(.62,.60,.58)), hair='bun', wear='duster', shawl=True, fit=dict(hem=.32)),
 boyet = dict(shape=dict(jaw=.1, chin=.1, cheek=-.1, hollow=.25, nose_w=.5, lip=.5, brow=.2, hood=.5, girth=-.2, wide=.05),
              skin=dict(age=.05, tired=.6, stubble=.35, brow=1.15, moles=((-.040,1.548,.0013),)), hair='fringe', wear='hoodie', fit=dict(hem=.80, bend=1.2, ease=.036, extra=.055, flare=.05)),
 tess  = dict(shape=dict(fem=1., wide=.15, fat=.3, cheek=.55, nose_w=.1, nose_tip=.35, lip=.7, tilt=.3, girth=.5, belly=.3, hood=.2),
              skin=dict(age=.25, brow=.6, arch=1.1, lips=(1.0,.44,.44), moles=((-.024,1.488,.0016),)), hair='bob', wear='duster', fit=dict(hem=.50)),
 kap   = dict(shape=dict(wide=.6, fat=.9, jaw=.7, jowl=.5, nose_w=.6, bags=.5, neck=.9, belly=1.6, girth=1.2, brow=.3, hood=.3),
              skin=dict(age=.5, moustache=1., brow=1.35, hairline=1.642), hair='crop', wear='shirt', vest=(1.,1.,1.), cap=True),
 lina  = dict(shape=dict(fem=1., hollow=.6, bags=.8, jowl=.6, hood=.7, nose_tip=-.2, lip=-.4, cheek=.4, stoop=.7, girth=-.3, slope=.6),
              skin=dict(age=1., brow=.5, hairline=1.622, lips=(.88,.64,.62), browc=(.50,.48,.47), hairc=(.75,.73,.71)), hair='bun', wear='duster', fit=dict(hem=.24, sleeve=1.3)),
 lady    = dict(shape=dict(fem=1., hollow=1.1, bags=1., sock=1.2, cheek=.35, nose_tip=.2, lip=-.3, gaunt=.35, girth=-1.1, stoop=.35, crook=.8), stretch=dict(upper=(1.06,.86), fore=(1.12,.82), hand=(1.08,.88), index=(1.22,.80), middle=(1.25,.80), ring=(1.22,.80), pinky=(1.20,.78), thumb=(1.12,.84)),
                skin=dict(age=.45, brow=.7, tired=1.4, lips=(.62,.50,.56), veins=1., dirt=.55, grime=.8), hair='long', hang=.62, veil=.85, locks=900, wear='gown'),
 mourner = dict(shape=dict(fem=1., hollow=1., bags=1., sock=1.3, jowl=.4, hood=.9, lip=-.6, stoop=.6, girth=-.6), skin=dict(age=1., brow=.3, tired=1.3, lips=(.60,.50,.54), veins=.8, dirt=.35), hair=None, wear='robe'),
 mananang= dict(shape=dict(fem=1., hollow=.9, cheek=.5, bags=.7, lip=.2, mouth_w=2.2, sock=.4, gaunt=.8, girth=-.8, brow=.3), stretch=dict(upper=(1.05,.88), fore=(1.14,.84), **CLAWS), teeth=dict(sharp=True, long=1.7), tongue=True,
                skin=dict(age=.55, brow=.8, arch=1.6, tired=1.2, lips=(.60,.20,.18), veins=1., blood=1., sores=.5, dirt=.35), hair='long', hang=.44, veil=.20, wear='blouse', cut='upper'),
 half    = dict(shape=dict(fem=1., girth=-.2), skin=dict(age=.3, dirt=.3, grime=.7), wear='saya', cut='lower'),
 kapre   = dict(shape=dict(wide=.9, jaw=1.1, chin=.6, cheek=.7, nose_w=2.4, bridge=-.4, brow=2.2, sock=.8, lip=1.2, mouth_w=1.2, ear=1.4, neck=1.4, belly=.8, girth=1.6, slope=.9, stoop=1.1), stretch=dict(upper=(1.16,1.22), fore=(1.22,1.24), hand=(1.18,1.30), thumb=(1.05,1.25), index=(1.05,1.25), middle=(1.05,1.25), ring=(1.05,1.25), pinky=(1.05,1.25), thigh=(.92,1.12), shin=(.94,1.10), foot=(1.10,1.15)),
                skin=dict(age=1., brow=2.2, dirt=.9, veins=.3, lips=(.70,.55,.52), hairline=1.612), hair='long', hang=.42, veil=.0, lock=.020, beard=.24, coat=kapre_coat, wear='bahag'),
 tikbalang=dict(shape=dict(beast=dict(long=.200, drop=.150, narrow=.12, ears=.13, eyes=.022, girth=1.3, blunt=.75), gaunt=.9, girth=.5, neck=.8, slope=.6, stoop=.3), stretch=dict(neck=(1.75,1.20), chest=(1.06,1.10), upper=(1.22,1.02), fore=(1.38,.96), thigh=(1.06,1.12), shin=(1.12,.92), foot=(2.1,.86), toe=(1.0,.90), **CLAWS), eye=.0148, teeth=dict(long=1.9), hooves=True,
                skin=dict(age=.8, brow=.01, dirt=1., veins=.8, lips=(.62,.55,.52), scalp=0., sores=.25), hair=None, coat=tik_coat, wear='bahag', fit=dict(hem=.60)),
 aso     = dict(shape=dict(beast=dict(long=.130, drop=.055, narrow=.38, ears=.085, eyes=.008, girth=.6, blunt=.15), gaunt=1., girth=-.6, stoop=.4), stretch=dict(neck=(1.45,1.05), upper=(1.05,.94), fore=(1.22,.86), hand=(.95,.95), thigh=(.88,1.), shin=(.92,.86), foot=(1.75,.84), toe=(1.0,.95), thumb=(1.0,.9), index=(1.05,.9), middle=(1.05,.9), ring=(1.05,.9), pinky=(1.05,.9)), eye=.0140, teeth=dict(sharp=True, long=1.9), tongue=True,
                skin=dict(age=.7, brow=.01, dirt=1., lips=(.40,.32,.32), scalp=0., sores=.8, blood=.5), hair=None, coat=aso_coat, wear='bahag', fit=dict(hem=.66)),
 wing    = dict(only='wing'),
 arm_twin  = dict(shape=dict(fem=.35), skin=dict(age=.2), only='arm'),
 arm_wrong = dict(shape=dict(fem=.5, girth=-1.2), stretch=dict(upper=(1.05,.80), fore=(1.22,.74), hand=(1.18,.86), thumb=(1.45,.78), index=(1.60,.74), middle=(1.66,.74), ring=(1.62,.74), pinky=(1.60,.72)), skin=dict(age=1., veins=.9, dirt=.9), only='arm'),
)
