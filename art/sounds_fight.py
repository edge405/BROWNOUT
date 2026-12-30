"""Synthesises the fight: steel, wood, rubber, powder, wet things, and the drums. Run: python art/sounds_fight.py"""
from synth import *
import synth
synth.rg = np.random.default_rng(808); rg = synth.rg
def shape(s, xs, ys): return np.interp(t(s), np.asarray(xs) * s, ys)
def sweep(s, a, b, k=1.): return np.sin(2 * np.pi * np.cumsum(a * (b / a) ** (np.linspace(0, 1, N(s)) ** k)) / SR)
def dist(x, g): return np.tanh(x * g) / np.tanh(g)
def room(x, wrap=False, g=1.):
    o = x.copy()
    for d, v in ((.023, .30), (.041, .24), (.067, .18), (.101, .12)):
        k = N(d); o += (np.roll(x, k) if wrap else np.concatenate([np.zeros(k), x[:-k]])) * v * g
    return o
def whoosh(s, lo, hi, peak):
    n = N(s); x = np.zeros(n); f = shape(s, [0, peak, 1], [lo, hi, lo * .8]); raw = noise(s); k = N(.012); low = band = 0.; out = np.empty(n)
    q = .45                                                   # a resonant filter that follows the blade
    for i in range(n):
        g = 2 * np.sin(np.pi * min(f[i], 7000) / SR); high = raw[i] - low - q * band; band += g * high; low += g * band; out[i] = band
    return out * shape(s, [0, peak * .5, peak, peak + (1 - peak) * .4, 1], [0, .35, 1, .3, 0])
for i, (s, lo, hi, p) in enumerate(((.26, 420, 2300, .38), (.24, 480, 2700, .34), (.32, 300, 1800, .45))): save(f'swing{i + 1}', whoosh(s, lo, hi, p), .55)
save('swing_heavy', whoosh(.42, 170, 1500, .5) + .5 * whoosh(.42, 90, 600, .5), .75)
save('dodge', whoosh(.30, 220, 1100, .35) + .35 * flt(noise(.30), 200, 900) * env(N(.30), .01, .07), .5)

def thump(f0, f1, s, d): return sweep(s, f0, f1, .5) * env(N(s), .002, d)
for i in range(3):                                            # a blade into something that was alive
    s = .30; b = np.zeros(N(s)); put(b, thump(190 - 15 * i, 55, s, .05), 0., 1.); put(b, flt(noise(.09), 900, 5200) * env(N(.09), .001, .014), 0., .8)
    for k in range(9): put(b, flt(noise(.03), 500, 2600) * env(N(.03), .001, .007), float(rg.uniform(.01, .13)), rg.uniform(.15, .4))
    save(f'flesh{i + 1}', dist(norm(b), 1.8), .75)
s = .5; b = np.zeros(N(s)); put(b, thump(150, 38, s, .11), 0., 1.2); put(b, flt(noise(.14), 700, 4200) * env(N(.14), .001, .025), 0., .9)
for k in range(14): put(b, mode(rg.uniform(900, 2600), .008, .05), float(rg.uniform(.0, .07)), .25)
save('flesh_heavy', dist(norm(b), 2.4), .9)
save('crit', dist(norm(b), 2.0) * 1. + .35 * sum(mode(f, .16, .5) for f in (2093, 3136, 4186)), .9)

s = 1.1; b = np.zeros(N(s))                                   # steel turning a blow aside
for f, d, g in ((1240, .30, 1), (1873, .26, .8), (2790, .22, .7), (3911, .16, .55), (5230, .10, .45), (6870, .07, .3)): put(b, mode(f * rg.uniform(.99, 1.01), d, s, rg.uniform(0, 6)), 0., g)
put(b, flt(noise(.03), 2000, 11000) * env(N(.03), .0005, .006), 0., 2.2); put(b, thump(210, 80, .12, .03), 0., .9); save('parry', room(b), .85)
s = .34; b = np.zeros(N(s)); put(b, thump(230, 90, s, .045), 0., 1.); put(b, mode(620, .03, .2) + .7 * mode(1430, .02, .2), 0., .6); put(b, flt(noise(.05), 1200, 6000) * env(N(.05), .001, .01), 0., .5); save('block', b, .7)
s = .8; b = np.zeros(N(s)); put(b, thump(160, 50, .4, .09), 0., 1.1); put(b, flt(noise(.3), 300, 2400) * env(N(.3), .002, .08), 0., .8); [put(b, mode(rg.uniform(700, 2200), .03, .2), float(rg.uniform(.02, .3)), .3) for _ in range(9)]; save('guard_break', b, .85)

s = .55; f = 180 + 240 * np.linspace(0, 1, N(s)) ** 1.4; save('stretch', flt(np.sign(np.sin(2 * np.pi * np.cumsum(28 + 30 * np.linspace(0, 1, N(s))) / SR)) * .3 + np.sin(2 * np.pi * np.cumsum(f) / SR), 150, 1800) * shape(s, [0, .1, .9, 1], [0, .5, 1, 0]), .22)
s = .30; b = np.zeros(N(s)); put(b, sweep(s, 520, 140, .4) * env(N(s), .001, .05), 0., 1.); put(b, flt(noise(.05), 1500, 8000) * env(N(.05), .0005, .01), 0., .9); put(b, whoosh(.22, 900, 3600, .2), .02, .5); save('twang', b, .6)
s = .12; b = np.zeros(N(s)); put(b, mode(1900, .012, s) + .8 * mode(3100, .008, s), 0.); put(b, flt(noise(.03), 800, 5000) * env(N(.03), .001, .006), 0., .8); save('pebble', b, .5)
s = 1.7; b = np.zeros(N(s)); put(b, noise(.02) * env(N(.02), .0003, .004), 0., 3.2); put(b, flt(noise(s), None, 1700) * env(N(s), .001, .10), 0., 5.); put(b, thump(120, 30, .6, .13), 0., 3.); put(b, flt(noise(s), 200, 900) * env(N(s), .05, .45), .03, 1.1)
save('blast', dist(norm(room(b)), 3.2), .95)
s = 1.4; b = np.zeros(N(s))
for at, f, g in ((.05, 1500, .8), (.13, 900, .6), (.55, 2300, .5), (.95, 1300, 1.), (1.04, 700, .8)): put(b, mode(f, .02, .2) + .6 * mode(f * 1.7, .012, .2) + flt(noise(.2), 800, 4000) * env(N(.2), .001, .012) * .5, at, g)
save('reload', b, .5)

s = 1.3; b = np.zeros(N(s)); put(b, sum(mode(f, .02, .2) for f in (3300, 4700, 6100)), 0., .9); put(b, flt(noise(s), 90, 1400) * shape(s, [0, .06, .3, 1], [0, 1, .5, 0]), .03, 2.2); put(b, thump(90, 40, .4, .1), .03, 1.4); save('fire_burst', b, .85)
s = 4.; x = loopnoise(s, lambda f: bp(320, .9)(f) + .25 * bp(1500, .7)(f)) * (1 + .3 * np.sin(2 * np.pi * 3 * t(s) / 1.0)); x += drop_hits(s, 16, 900, 3200, .006, .05); save('fire_loop', x, .6, True)
s = .5; save('gulp', sum(np.concatenate([np.zeros(N(a)), sweep(.09, 260, 520) * env(N(.09), .01, .03), np.zeros(N(s) - N(a) - N(.09))]) for a in (.05, .2, .35)), .4)
s = .42; save('pant', flt(noise(s), 500, 3200) * shape(s, [0, .25, .45, .55, .8, 1], [0, .8, .1, .1, .7, 0]), .28)
s = .34; save('grunt', voice(s, [150, 128, 96], [(560, 1), (1080, .6), (2450, .2)], .05, .25) * shape(s, [0, .06, .4, 1], [0, 1, .6, 0]), .55)

for i in range(2):                                            # the nest: sacks, roots, breath
    s = .45; b = np.zeros(N(s)); put(b, thump(120 - 20 * i, 45, s, .08), 0., 1.); [put(b, flt(noise(.05), 300, 1500) * env(N(.05), .004, .012), float(rg.uniform(0, .22)), rg.uniform(.3, .8)) for _ in range(14)]; save(f'nest_hit{i + 1}', dist(norm(b), 1.6), .75)
s = 2.6; b = np.zeros(N(s)); put(b, thump(80, 24, 1.2, .4), 0., 2.); put(b, voice(2.2, [70, 190, 150, 60, 44], [(420, 1), (900, .8), (1700, .5)], .16, .5) * shape(2.2, [0, .1, .5, 1], [0, 1, .7, 0]), .05, 1.6); [put(b, flt(noise(.08), 200, 1400) * env(N(.08), .004, .02), float(rg.uniform(0, 1.1)), rg.uniform(.5, 1.4)) for _ in range(40)]
save('nest_die', room(dist(norm(b), 1.7)), .95)
s = 1.; b = voice(s, [330, 470, 260, 130, 80], [(700, 1), (1500, .7), (2600, .4)], .13, .4) * shape(s, [0, .06, .4, 1], [0, 1, .6, 0]); save('die', dist(norm(b), 1.6), .7)

s = .32; save('warn', sum(mode(f, .10, s) * g for f, g in ((1760, 1), (2637, .6), (3520, .35))) * shape(s, [0, .02, 1], [0, 1, 0]), .40)
s = .46; save('warn_red', dist(sum(mode(f, .16, s) * g for f, g in ((233, 1), (247, .9), (466, .5), (698, .3))), 2.5) * shape(s, [0, .03, 1], [0, 1, 0]), .62)

# Drums and gongs. An original pattern on a frame drum, a log and small bossed gongs.
def gong(f, d, s): return sum(mode(f * k, d / (1 + .5 * i), s) * g for i, (k, g) in enumerate(((1, 1), (2.01, .5), (2.76, .35), (4.1, .2), (5.4, .12))))
def drum(f, d=.16): return thump(f * 1.9, f, .5, d) + .3 * flt(noise(.5), 300, 2500) * env(N(.5), .001, .012)
bpm = 126; q = 60 / bpm; bars = 4; L = q * 4 * bars
low = np.zeros(N(L)); high = np.zeros(N(L))
for bar in range(bars):
    o = bar * 4 * q
    for at, f, g in ((0, 58, 1.), (.75, 74, .5), (1.5, 58, .8), (2.5, 74, .6), (3, 58, .9), (3.5, 74, .55)): put(low, drum(f), int(N(o + at * q)), g, True)
    for i in range(16): put(low, mode(980 + 60 * (i % 3), .014, .08) * (.30 if i % 4 else .55), int(N(o + i * q / 4 + (.012 if i % 2 else 0))), .5, True)
scale = [294, 330, 392, 440, 523, 587, 659, 784]
tune = [(0, 4), (.5, 5), (1, 4), (1.5, 2), (2, 3), (2.75, 4), (3.25, 2), (4, 0), (4.5, 2), (5, 3), (5.5, 4), (6, 6), (6.75, 5), (7.25, 4), (8, 7), (8.5, 6), (9, 5), (9.5, 6), (10, 4), (10.75, 5), (11.25, 3), (12, 2), (12.5, 3), (13, 2), (13.5, 0), (14, 2), (14.75, 1), (15.25, 0)]
for at, n in tune: put(high, gong(scale[n], .30, .9), int(N(at * q)), .55, True)
for bar in range(bars): put(high, gong(98, 1.1, 2.2), int(N(bar * 4 * q)), .9, True); put(high, drum(110, .07), int(N((bar * 4 + 1) * q)), .8, True); put(high, drum(110, .07), int(N((bar * 4 + 3) * q)), .8, True); put(high, drum(132, .05), int(N((bar * 4 + 3.5) * q)), .7, True)
save('tambol', room(low, True), .75, True); save('kulintang', room(high, True), .62, True)
b = np.zeros(N(3.6)); [put(b, gong(scale[n], .7, 2.), at, g) for at, n, g in ((0., 2, .7), (.16, 4, .8), (.32, 5, .8), (.52, 7, 1.), (.52, 4, .6))]; put(b, gong(98, 1.6, 3.), .52, 1.2); put(b, drum(62, .3), .52, 1.2); save('win', room(b), .8)
b = np.zeros(N(3.)); [put(b, gong(f, 1.2, 2.6), at, .9) for at, f in ((0., 146), (.05, 98), (.6, 92))]; put(b, drum(46, .5), 0., 1.6); save('lose', room(b), .8)
b = np.zeros(N(1.6)); [put(b, gong(scale[n], .5, 1.2), at, .8) for at, n in ((0., 3), (.11, 5), (.22, 7))]; save('charm', room(b), .55)
b = np.zeros(N(1.)); [put(b, gong(scale[n], .2, .6), at, .8) for at, n in ((0., 4), (.09, 6))]; save('goal', room(b), .4)
b = np.zeros(N(.22)); put(b, mode(1320, .03, .2) + .6 * mode(1980, .03, .2), 0.); put(b, flt(noise(.05), 1000, 4000) * env(N(.05), .002, .01), 0., .5); save('pickup', b, .4)
b = np.zeros(N(5.)); [put(b, gong(74, 1.8, 4.), a, 1.) for a in (0., .7, 1.4)]; put(b, voice(3.4, [90, 260, 420, 300, 120], [(760, 1), (1400, .8), (2700, .5)], .10, .4) * shape(3.4, [0, .2, .6, 1], [0, 1, .8, 0]), 1.2, 1.4); save('boss_in', room(dist(norm(b), 1.5)), .9)

synth.rg = np.random.default_rng(4147); rg = synth.rg       # insects, a few hundred of them, turning as one
s = 1.5; b = np.zeros(N(s))
for k in range(26):
    f = rg.uniform(150, 260); wob = 1 + .035 * np.sin(2 * np.pi * rg.uniform(3, 9) * t(s) + rg.uniform(0, 6.3)); ph = 2 * np.pi * np.cumsum(f * wob * shape(s, [0, .35, 1], [.9, 1.12, .82])) / SR
    b += (np.sin(ph) + .6 * np.sin(2 * ph) + .45 * np.sin(3 * ph) + .3 * np.sin(5 * ph)) * (.5 + .5 * np.sin(2 * np.pi * rg.uniform(1.5, 5) * t(s) + rg.uniform(0, 6.3))) * rg.uniform(.3, 1)
b += flt(noise(s), 2600, 7500) * 2.2 * (.5 + .5 * np.sin(2 * np.pi * 31 * t(s))) ** 2
save('kulisap', dist(norm(b), 1.6) * shape(s, [0, .12, .45, 1], [0, 1, .75, 0]), .6)

synth.rg = np.random.default_rng(9091); rg = synth.rg       # the last night: pots, scales, and what swallowed the lights
s = 1.5; b = np.zeros(N(s))                                   # a dented aluminium pot, struck and struck again
for at, g, k in ((0., 1., 1.), (.17, .75, 1.03), (.33, .9, .99)):
    for f, d, a in ((392, .20, .7), (611, .26, 1), (977, .22, .8), (1433, .16, .7), (2210, .11, .5), (3170, .07, .35), (4480, .04, .25)): put(b, mode(f * k * rg.uniform(.995, 1.005), d, .9, rg.uniform(0, 6)), at, a * g)
    put(b, flt(noise(.03), 1500, 9000) * env(N(.03), .0005, .006), at, 1.6 * g); put(b, thump(240, 110, .1, .03), at, .7 * g)
save('clang', dist(norm(room(b)), 1.4), .85)
s = 2.2; b = voice(s, [74, 118, 96, 70, 48], [(300, 1), (640, .8), (1250, .4)], .22, .6) * shape(s, [0, .12, .5, 1], [0, 1, .7, 0])
b += .55 * flt(noise(s), 1800, 6500) * shape(s, [0, .25, .7, 1], [0, .9, .5, 0]) * (.75 + .25 * np.sin(2 * np.pi * 27 * t(s))); put(b, sweep(1.2, 70, 34) * env(N(1.2), .08, .5), .05, .9)
save('serpent', room(dist(norm(b), 1.9)), .85)
s = .8; b = flt(noise(s), 160, 1500) * shape(s, [0, .3, .7, 1], [0, 1, .7, 0]) * (.45 + .55 * (np.sin(2 * np.pi * np.cumsum(shape(s, [0, .5, 1], [16, 30, 14])) / SR) > 0)); b = flt(b, None, 2200) + .5 * flt(noise(s), 60, 220) * shape(s, [0, .4, 1], [0, 1, 0]); save('drag', b, .6)
s = .5; b = np.zeros(N(s)); [put(b, flt(noise(.07), 350, 2100) * env(N(.07), .002, .016) + .6 * thump(260, 120, .07, .02), at, g) for at, g in ((0., 1.), (.13, .8), (.27, .95))]; save('clap_ears', b, .55)
s = 1.; b = flt(noise(s), 250, 3800) * shape(s, [0, .08, .4, 1], [0, 1, .5, 0]); [put(b, flt(noise(.06), 500, 3000) * env(N(.06), .003, .015), float(rg.uniform(.1, .8)), rg.uniform(.3, .9)) for _ in range(18)]; put(b, thump(130, 50, .3, .07), 0., 1.2); save('gush', b, .7)
s = 5.; b = np.zeros(N(s)); put(b, voice(3.6, [240, 180, 110, 60, 38], [(500, 1), (1100, .6), (2100, .3)], .10, .5) * shape(3.6, [0, .15, .6, 1], [0, 1, .8, 0]), 0., 1.3); [put(b, gong(f, 1.7, 3.6), 1.1, g) for f, g in ((65, 1.4), (69, 1.1), (131, .5))]; put(b, sweep(2., 60, 24) * env(N(2.), .3, .8), 1.1, 1.5); save('moon_out', room(dist(norm(b), 1.6)), .9)
