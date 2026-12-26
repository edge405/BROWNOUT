"""Synthesises the neighbours: what a barangay sounds like through its walls. Run: python art/sounds_night.py"""
from synth import *
import synth
synth.rg = np.random.default_rng(404); rg = synth.rg
hz = lambda m: 440 * 2 ** ((m - 69) / 12)
def shape(s, xs, ys): return np.interp(t(s), np.asarray(xs) * s, ys)
def room(x, wrap=False):
    o = x.copy()
    for d, g in ((.031, .5), (.047, .42), (.071, .33), (.113, .25), (.171, .16)):
        k = N(d); o += (np.roll(x, k) if wrap else np.concatenate([np.zeros(k), x[:-k]])) * g
    return o

# Somebody's videoke, two walls away: an original slow tune, sung a little flat and a little late.
beat = .62; bars = 8; L = beat * 4 * bars; m = np.zeros(N(L))
chords = [(48, 64, 67, 72), (45, 60, 64, 69), (53, 60, 65, 69), (55, 59, 62, 67)] * 2
for i, c in enumerate(chords):
    at = i * 4 * beat
    for n in c[1:]: put(m, sum(np.sin(2 * np.pi * hz(n) * k * t(beat * 4)) / k ** 1.6 for k in (1, 2, 3)) * shape(beat * 4, [0, .03, .9, 1], [0, .16, .12, 0]), int(N(at)), 1., True)
    for b in (0, 2, 2.5): put(m, mode(hz(c[0] - 12), .22, .5) * .9, int(N(at + b * beat)), 1., True)
    for b in range(4): put(m, (mode(60, .06, .2) * 1.2 if b % 2 == 0 else flt(noise(.2), 900, 5000) * env(N(.2), .001, .03) * .5), int(N(at + b * beat)), 1., True)
T = 0.
for n, d in ((67, 1.5), (69, .5), (72, 2), (71, 1), (69, 1), (64, 2), (65, 1.5), (67, .5), (69, 2), (67, 1), (65, 1), (62, 2), (67, 1.5), (69, .5), (72, 1), (76, 1), (74, 1.5), (72, .5), (69, 2), (72, 1), (69, 1), (65, 1), (67, 1), (67, 3), (0, 1)):
    if n:
        s = d * beat * .94; f = hz(n) * .985; v = voice(s, [f * .95, f, f * 1.006, f * .99], [(620, 1), (1150, .55), (2500, .12)], .004, .04) * shape(s, [0, .12, .85, 1], [0, 1, .85, 0]) * (1 + .12 * np.sin(2 * np.pi * 5.4 * t(s))); put(m, v * 1.5, int(N(T * beat + .05)), 1., True)
    T += d
x = room(norm(m), True); save('videoke', flt(np.tile(x, 2), 90, 850)[len(x):], .5, True)

# A battery television nobody is watching: two people arguing, a crowd that laughs.
b = np.zeros(N(9.))
for i in range(15):
    d = rg.uniform(.3, .75); f = rg.choice([118, 205]) * rg.uniform(.9, 1.1); put(b, voice(d, [f, f * 1.2, f * .85], [(rg.uniform(450, 700), 1), (rg.uniform(1100, 1700), .6)], .02, .2) * (.55 + .45 * np.sign(np.sin(2 * np.pi * rg.uniform(3.5, 5.5) * t(d)))) * shape(d, [0, .1, .8, 1], [0, 1, .8, 0]), int(N(i * .6 + rg.uniform(0, .15))), 1., True)
crowd = flt(noise(1.6), 500, 2600) * shape(1.6, [0, .2, .6, 1], [0, 1, .7, 0]) * (1 + .4 * np.sin(2 * np.pi * 7 * t(1.6))); put(b, norm(crowd) * .5, int(N(6.6)), 1., True); save('tv', flt(np.tile(b, 2), 300, 1500)[len(b):], .35, True)

# Far things.
b = np.zeros(N(2.6))
for a, g in ((0., 1), (.34, .8), (1.15, .9), (1.45, .7)): put(b, voice(.22, [330, 420, 250], [(620, 1), (1250, .6)], .09, .2) * env(N(.22), .01, .06), a, g)
save('dog_far', flt(room(b), 200, 1300), .4)
s = 6.5; f = np.interp(t(s), [0, 2, 3, 3.3, 6.5], [38, 52, 58, 40, 50]); e = np.tanh(3 * np.sin(2 * np.pi * np.cumsum(f) / SR) + 1.2 * np.sin(4 * np.pi * np.cumsum(f) / SR) + .3 * noise(s)); save('jeep_far', flt(e, 40, 420) * shape(s, [0, .45, .6, 1], [0, 1, .7, 0]), .4)
s = 1.5; save('bata', flt(room(voice(s, [390, 520, 470, 430, 360], [(900, 1), (1500, .6), (2900, .2)], .02, .12) * shape(s, [0, .1, .4, .5, .6, 1], [0, 1, .5, .1, 1, 0])), 200, 1500), .3)
for i in range(3):
    b = np.zeros(N(.45)); put(b, mode(520 + 170 * i, .03, .3) + mode(1420 + 210 * i, .018, .3) * .7 + mode(2850 + 160 * i, .012, .3) * .4, 0.); put(b, np.sin(2 * np.pi * np.interp(t(.09), [0, .09], [700, 1500 + 200 * i]) * t(.09)) * env(N(.09), .01, .02) * .35, .055); save(f'drip{i+1}', b, .35)
