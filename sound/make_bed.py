"""make_bed.py OUT.wav  -  every sound in "Tilly's Last Turn", made with numpy from the word times.

Layers: cold wind and snow air, five boot steps on the flagstones, frost creeping over the gears,
the town clock slowing and stopping, windows going dark, the crank winding and snapping, the bare hub,
the warm key's chord, the key pulled out, three winding turns with the gears waking, the tower bell
(struck three times), the hush when she goes still, windows lighting one by one, dawn pad and birds,
and her little heart ticking twice.
"""
import sys, wave
import numpy as np

SR = 48000
LEN = 53.42
N = int(round(LEN * SR))
T = np.arange(N) / SR


def rng(seed):
    return np.random.default_rng(seed)


def bp(x, lo, hi, order=3.0):
    """zero-phase Butterworth-like band filter in the frequency domain"""
    n = len(x)
    X = np.fft.rfft(x)
    f = np.fft.rfftfreq(n, 1.0 / SR)
    g = 1.0 / np.sqrt(1.0 + (lo / np.maximum(f, 1e-3)) ** (2 * order)) / np.sqrt(1.0 + (f / hi) ** (2 * order))
    return np.fft.irfft(X * g, n)


def lenv(ts, vs, x):
    return np.interp(x, ts, vs)


def cut(t0, t1):
    return (T >= t0) & (T < t1)


def env(points):
    ts = [p[0] for p in points]
    vs = [p[1] for p in points]
    return np.interp(T, ts, vs)


def put(buf, t0, sig, gain=1.0):
    i = int(round(t0 * SR))
    if i < 0:
        sig = sig[-i:]
        i = 0
    j = min(len(buf), i + len(sig))
    if j > i:
        buf[i:j] += gain * sig[: j - i]


def local(dur):
    return np.arange(int(round(dur * SR))) / SR


# ---------------------------------------------------------------- sound makers
def thump(f0, f1, dur, decay, drop=0.0):
    x = local(dur)
    f = f0 + (f1 - f0) * np.exp(-x / (decay * 0.6))
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-x / decay)


def click(seed, hi=6000.0, lo=1700.0, decay=0.006, tone=1300.0, tone_decay=0.02, tone_amt=0.6):
    r = rng(seed)
    x = local(decay * 7 + 0.05)
    s = bp(r.standard_normal(len(x)), lo, hi, 2.0) * np.exp(-x / decay)
    if tone > 0:
        s += tone_amt * np.sin(2 * np.pi * tone * x + r.random() * 6.28) * np.exp(-x / tone_decay)
    return s


def metal_clink(seed, partials, decays, dur=0.5, noise_amt=0.35, noise_decay=0.01):
    r = rng(seed)
    x = local(dur)
    s = np.zeros(len(x))
    for f, d in zip(partials, decays):
        s += np.sin(2 * np.pi * f * (1 + 0.003 * (r.random() - 0.5)) * x + r.random() * 6.28) * np.exp(-x / d) * (0.5 + 0.5 * r.random())
    s /= max(1.0, len(partials) * 0.55)
    s += noise_amt * bp(r.standard_normal(len(x)), 700, 6500, 2.0) * np.exp(-x / noise_decay)
    return s


def bell(f0, dur, seed):
    r = rng(seed)
    x = local(dur)
    parts = [(0.5, .44, 2.1), (0.997, .60, 1.55), (1.183, .34, 1.25), (1.506, .26, 1.02), (2.0, .40, 0.92),
             (2.514, .23, 0.70), (2.662, .20, 0.60), (3.011, .17, 0.50), (4.166, .11, 0.36),
             (5.433, .075, 0.26), (6.796, .05, 0.18)]
    s = np.zeros(len(x))
    for ratio, a, dec in parts:
        f = f0 * ratio
        ph = r.random() * 6.28
        d = 1.0 + 0.0015 * (r.random() - 0.5)
        s += a * np.sin(2 * np.pi * f * d * x + ph) * np.exp(-x / (dec * 1.35))
        s += a * 0.30 * np.sin(2 * np.pi * f * (2 - d) * x + ph * 1.7) * np.exp(-x / (dec * 1.2))
    strike = (bp(r.standard_normal(len(x)), 1500, 5200, 2.0) * np.exp(-x / 0.012) * 0.55
              + np.sin(2 * np.pi * f0 * 0.5 * x) * np.exp(-x / 0.06) * 0.40)
    return s * 0.34 + strike


def chime(f0, dur=1.6, seed=0, decay=1.0):
    r = rng(seed)
    x = local(dur)
    s = (np.sin(2 * np.pi * f0 * x) * np.exp(-x / (0.42 * decay))
         + 0.32 * np.sin(2 * np.pi * f0 * 2.01 * x + 0.4) * np.exp(-x / (0.22 * decay))
         + 0.11 * np.sin(2 * np.pi * f0 * 3.03 * x + 1.1) * np.exp(-x / (0.12 * decay)))
    s += 0.18 * bp(r.standard_normal(len(x)), 2500, 7000, 2.0) * np.exp(-x / 0.004)
    return s


def bird(seed, base=3200.0, notes=3, spread=0.07):
    r = rng(seed)
    out = np.zeros(int((spread * notes + 0.12) * SR))
    for i in range(notes):
        dur = 0.055 + 0.03 * r.random()
        x = local(dur + 0.02)
        f = base * (0.9 + 0.25 * r.random())
        sweep = f * (1.0 + (0.25 + 0.2 * r.random()) * np.sin(np.pi * x / (dur + 0.02)) + (r.random() - 0.5) * 0.15 * x / dur)
        e = np.sin(np.pi * np.clip(x / (dur + 0.02), 0, 1)) ** 1.2
        s = np.sin(2 * np.pi * np.cumsum(sweep) / SR) * e
        s += 0.2 * np.sin(4 * np.pi * np.cumsum(sweep) / SR) * e
        put(out, i * spread + 0.01 * r.random(), s)
    return out


# ---------------------------------------------------------------- the stems
buf = np.zeros(N)

# 1. wind: cold air over the roof, a gust with the snap, the "nothing" beat, the bravest line, and dawn
r = rng(1)
w1 = bp(r.standard_normal(N), 55, 210, 2.0)
w2 = bp(r.standard_normal(N), 260, 720, 2.0)
w3 = bp(r.standard_normal(N), 950, 3800, 2.0)
slow = 0.72 + 0.22 * np.sin(2 * np.pi * 0.083 * T + 0.4) + 0.12 * np.sin(2 * np.pi * 0.21 * T + 1.7)
gust = (0.55 * np.exp(-((T - 18.7) / 1.1) ** 2) + 0.40 * np.exp(-((T - 21.6) / 1.0) ** 2)
        + 0.50 * np.exp(-((T - 31.2) / 1.4) ** 2) + 0.30 * np.exp(-((T - 9.3) / 1.5) ** 2)
        + 0.60 * np.exp(-((T - 47.9) / 1.6) ** 2))
hush = 1.0 - 0.60 * env([(42.2, 0), (43.4, 1), (46.9, 1), (48.0, 0)])
wind = (w1 * (0.55 + 0.30 * slow + 0.55 * gust) * hush * 0.46
        + w2 * (0.30 + 0.25 * slow + 0.75 * gust) * hush * 0.34
        + w3 * (0.10 + 0.08 * slow + 0.45 * gust) * hush * 0.24)
# the wind listens to the film: softer under the quiet opening, fuller at night
wind *= env([(0, 0.55), (2.2, 0.9), (8.0, 1.0), (40.5, 0.95), (42.4, 0.55), (43.4, 0.40), (46.9, 0.44),
             (48.0, 0.55), (50.5, 0.42), (LEN, 0.34)])
buf += wind

# 2. the town clock ticking before the frost stops it: slow, widening, then it gives up
tickbuf = np.zeros(N)
tt, dt, i = 0.55, 0.80, 0
while tt < 11.2:
    put(tickbuf, tt, click(100 + i, hi=5200, lo=1200, decay=0.007, tone=1250 if i % 2 == 0 else 820,
                           tone_decay=0.028 if i % 2 == 0 else 0.036, tone_amt=0.75), 0.105)
    tt += dt
    dt *= 1.045
    i += 1
put(tickbuf, 11.55, click(199, hi=3000, lo=700, decay=0.012, tone=560, tone_decay=0.06, tone_amt=0.9), 0.15)   # the hands stop
put(tickbuf, 12.70, thump(118, 74, 0.9, 0.28), 0.16)                                                          # midnight held its breath
put(tickbuf, 12.70, click(198, hi=1600, lo=400, decay=0.02, tone=240, tone_decay=0.08, tone_amt=0.8), 0.10)
# ticks wake with the gears (one turn -> three turns), faster and faster
tt, dt, i = 34.95, 0.36, 0
while tt < 40.28:
    put(tickbuf, tt, click(300 + i, hi=5600, lo=1300, decay=0.006, tone=1380 if i % 2 == 0 else 900,
                           tone_decay=0.022, tone_amt=0.7), 0.085 + 0.0005 * i)
    tt += dt
    dt = max(0.155, dt * 0.958)
    i += 1
# after she gives the key and goes still, two last little ticks fade away
put(tickbuf, 42.78, click(401, hi=4200, lo=1000, decay=0.006, tone=980, tone_decay=0.03, tone_amt=0.7), 0.075)
put(tickbuf, 43.42, click(402, hi=3600, lo=900, decay=0.007, tone=800, tone_decay=0.035, tone_amt=0.7), 0.045)
buf += tickbuf

# 3. five boot steps on the snow-dusted flagstones (land times from story.js: climbs 2.44 + .22/.52/.82/1.10/1.36)
for k, tl in enumerate([2.66, 2.96, 3.26, 3.54, 3.80]):
    rk = rng(20 + k)
    thud = thump(96 + 8 * (k % 2), 58, 0.16, 0.045)
    crunch = bp(rk.standard_normal(int(0.13 * SR)), 220, 2400, 1.5) * np.exp(-np.arange(int(0.13 * SR)) / SR / (0.032 + 0.006 * (k % 2)))
    squeak = bp(rk.standard_normal(int(0.07 * SR)), 2600, 6200, 2.0) * np.exp(-np.arange(int(0.07 * SR)) / SR / 0.018)
    put(buf, tl - 0.012, thud, 0.30 + 0.04 * (k % 2))
    put(buf, tl - 0.004, crunch, 0.20)
    put(buf, tl + 0.012, squeak, 0.055)

# 4. frost creeping over the gears (8.55 -> 10.6): cold shimmer sweep + a rain of tiny ice pings
frost = np.zeros(N)
rf = rng(7)
fr_noise = bp(rf.standard_normal(N), 2100, 7600, 2.0)
fr_env = env([(8.45, 0), (8.9, .25), (9.5, .75), (10.0, .9), (10.6, .35), (11.3, 0)])
frost += fr_noise * fr_env * (0.55 + 0.25 * np.sin(2 * np.pi * 19.0 * T) + 0.20 * np.sin(2 * np.pi * 31.0 * T + 1.0)) * 0.085
pitches = [2349.3, 2793.8, 3136.0, 3520.0, 4186.0, 4698.6, 5274.0, 6271.9]
n_p = 0
for k in range(110):
    tt = 8.55 + 1.95 * (rf.random() ** 0.72)
    f = pitches[rf.integers(0, len(pitches))] * (1 + 0.01 * (rf.random() - 0.5))
    d = 0.05 + 0.10 * rf.random()
    x = local(d)
    amp = 0.030 + 0.055 * rf.random()
    grow = 0.35 + 0.65 * np.clip((tt - 8.5) / 0.9, 0, 1)
    put(frost, tt, np.sin(2 * np.pi * f * x + rf.random() * 6.28) * np.exp(-x / (0.012 + 0.03 * rf.random())), amp * grow)
    n_p += 1
buf += frost

# 5. windows going dark, one by one (14.92, 15.82, 16.14, 16.34, 16.62)
for k, tw in enumerate([14.92, 15.82, 16.14, 16.34, 16.62]):
    f1 = 430 - 22 * k
    put(buf, tw, thump(f1, f1 * 0.62, 0.30, 0.085), 0.095 - 0.008 * k)
    put(buf, tw, click(50 + k, hi=2400, lo=600, decay=0.008, tone=0, tone_amt=0), 0.05)

# 6. the crank: ratchet winding 17.42 -> 18.88, then the snap, then the handle tumbling down the stones
tt, dt, i = 17.42, 0.175, 0
while tt < 18.87:
    put(buf, tt, click(600 + i, hi=5200, lo=1500, decay=0.006, tone=310 + 9 * (i % 3), tone_decay=0.022, tone_amt=0.65), 0.115 + 0.0008 * i)
    tt += dt
    dt = max(0.112, dt * 0.972)
    i += 1
x = local(1.5)
creak_f = 470 + 90 * np.sin(2 * np.pi * 7.5 * x) + 60 * np.sin(2 * np.pi * 13 * x + 1)
creak = np.sin(2 * np.pi * np.cumsum(creak_f) / SR) * (0.5 + 0.5 * np.sin(2 * np.pi * 22 * x)) ** 2
put(buf, 17.42, creak * lenv([17.42, 18.0, 18.55, 18.86], [0, .6, .9, 1], x + 17.42), 0.035)
# SNAP at 18.90
SNAP = 18.90
put(buf, SNAP, metal_clink(71, [523, 811, 1240, 1743, 2380, 3120, 3990], [0.42, 0.34, 0.27, 0.20, 0.14, 0.09, 0.06], dur=1.1, noise_amt=0.7, noise_decay=0.014), 0.60)
put(buf, SNAP, thump(150, 62, 0.4, 0.09), 0.30)
# the broken handle bounces away across the flagstones and settles
for k, (tb, a) in enumerate([(19.07, 0.42), (19.21, 0.30), (19.33, 0.21), (19.43, 0.145), (19.51, 0.10), (19.58, 0.065), (19.64, 0.04), (19.69, 0.025)]):
    put(buf, tb, metal_clink(80 + k, [1180 + 40 * k, 1790 + 55 * k, 2530 + 70 * k, 3310], [0.11, 0.085, 0.06, 0.04], dur=0.5, noise_amt=0.5, noise_decay=0.008), a)
# she tries the bare hub: two dull knocks, a twist that grips nothing, then "nothing"
put(buf, 20.10, metal_clink(91, [410, 655, 980, 1410], [0.12, 0.09, 0.06, 0.04], dur=0.5, noise_amt=0.45, noise_decay=0.01), 0.32)
put(buf, 20.44, metal_clink(92, [430, 690, 1010, 1490], [0.11, 0.085, 0.055, 0.038], dur=0.5, noise_amt=0.45, noise_decay=0.01), 0.27)
x = local(0.85)
grind = bp(rng(93).standard_normal(len(x)), 280, 1100, 2.0) * (0.45 + 0.55 * np.clip(np.sin(2 * np.pi * 13 * x), 0, 1) ** 3) * np.clip(x / 0.06, 0, 1) * np.clip((0.85 - x) / 0.1, 0, 1)
put(buf, 20.12, grind, 0.085)
put(buf, 21.24, thump(104, 70, 0.6, 0.17), 0.26)
put(buf, 21.24, click(94, hi=1400, lo=350, decay=0.025, tone=205, tone_decay=0.09, tone_amt=0.8), 0.13)
# a small falling minor sigh in the pad after "nothing"
for f0, f1, a in [(220.0, 196.0, 0.030), (261.6, 233.1, 0.024)]:
    x = local(1.3)
    f = f0 + (f1 - f0) * np.clip(x / 1.0, 0, 1)
    put(buf, 21.35, np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * np.clip(x / 1.3, 0, 1)) ** 1.5, a)

# 7. the warm key: an A-major glow in her back, breathing and shimmering, from "the only warm thing left"
A2, E3, A3, Cs4, E4, Gs4, B4, Cs5, E5, A5 = 110.0, 164.81, 220.0, 277.18, 329.63, 415.30, 493.88, 554.37, 659.25, 880.0
key_env = env([(22.2, 0), (23.2, .38), (24.3, .70), (25.6, .78), (27.4, .82), (29.0, .92), (30.4, .95), (32.5, .95),
               (33.5, 1.02), (36.0, .95), (39.0, 1.02), (40.4, 1.08), (41.0, 1.0), (42.1, .55), (43.7, 0)])
trem = 0.84 + 0.10 * np.sin(2 * np.pi * 4.6 * T) + 0.06 * np.sin(2 * np.pi * 7.3 * T + 1.0)
keypad = np.zeros(N)
for f, a in [(A2, .50), (E3, .36), (A3, .42), (Cs4, .24), (E4, .24), (Gs4, .11), (B4, .11), (Cs5, .085)]:
    keypad += a * (np.sin(2 * np.pi * f * 0.9985 * T) + np.sin(2 * np.pi * f * 1.0015 * T + 0.7))
keypad *= key_env * trem * 0.055
shim = (np.sin(2 * np.pi * E5 * T) + 0.6 * np.sin(2 * np.pi * A5 * T + 1.0)) * key_env * (0.5 + 0.5 * np.sin(2 * np.pi * 5.8 * T)) ** 2 * 0.018
buf += keypad + shim

# 8. she takes the key out (32.82 -> 33.45): a rising silver pull and a small heartbeat
x = local(0.62)
pull_f = 520 + 1250 * np.clip(x / 0.58, 0, 1) ** 1.4
pull = np.sin(2 * np.pi * np.cumsum(pull_f) / SR) * np.sin(np.pi * np.clip(x / 0.62, 0, 1)) ** 1.3
pull += 0.4 * np.sin(2 * np.pi * np.cumsum(pull_f * 2.01) / SR + 0.6) * np.sin(np.pi * np.clip(x / 0.62, 0, 1)) ** 1.6
put(buf, 32.82, pull, 0.045)
for k, (tsp, f, a) in enumerate([(33.24, 1318.5, .040), (33.36, 1760.0, .046), (33.47, 2093.0, .036)]):
    put(buf, tsp, chime(f, 1.2, 700 + k, decay=0.7), a)
put(buf, 33.46, thump(74, 48, 0.28, 0.085), 0.16)

# 9. three winding turns: ratchet bursts, the gear train waking, creaks
for k, (t0, t1, step) in enumerate([(34.02, 35.0, 0.088), (36.10, 36.86, 0.079), (39.02, 40.0, 0.071)]):
    tt, i = t0, 0
    while tt < t1:
        put(buf, tt, click(750 + 50 * k + i, hi=5400, lo=1400, decay=0.006, tone=300 + 12 * (i % 3), tone_decay=0.024, tone_amt=0.68), 0.115 + 0.012 * k)
        tt += step * (1.0 - 0.12 * (tt - t0) / (t1 - t0))
        i += 1
gear_env = env([(34.82, 0), (34.98, .45), (35.25, .52), (35.7, .30), (36.05, .34), (36.5, .50), (36.9, .52),
                (37.4, .34), (38.9, .36), (39.1, .52), (40.0, .62), (40.6, .50), (41.6, .34), (42.3, .20),
                (43.0, .10), (44.2, 0)])
gear_rate = np.interp(T, [34.8, 35.2, 36.1, 36.9, 37.5, 39.0, 40.0, 41.0, 44.2], [10.5, 12.0, 12.5, 14.0, 12.0, 13.0, 16.5, 14.0, 9.0])
ph = 2 * np.pi * np.cumsum(gear_rate) / SR
rg = rng(31)
gear_band = bp(rg.standard_normal(N), 170, 950, 2.0)
gear_hi = bp(rg.standard_normal(N), 900, 3200, 2.0)
gear = (gear_band * (0.50 + 0.50 * np.sin(ph) ** 2) + 0.30 * gear_hi * (0.5 + 0.5 * np.sin(ph + 1.1) ** 2)) * gear_env * 0.20
gear += bp(rng(32).standard_normal(N), 42, 130, 2.0) * gear_env * 0.26
buf += gear
for k, (tc, fa, fb) in enumerate([(34.93, 860, 1120), (36.03, 930, 1210), (38.94, 1020, 1330)]):
    x = local(0.22)
    f = fa + (fb - fa) * np.sin(np.pi * x / 0.22)
    put(buf, tc, np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * x / 0.22) ** 1.5, 0.035)

# 10. the tower bell: three strokes on the chime times (40.65, 41.25, 41.80)
x = local(0.7)
swell = bp(rng(41).standard_normal(len(x)), 600, 4200, 2.0) * (x / 0.7) ** 2.2
put(buf, 39.95, swell, 0.055)
for k, (tb, a, dur) in enumerate([(40.655, 0.42, 4.4), (41.255, 0.48, 4.4), (41.805, 0.56, 5.6)]):
    put(buf, tb, bell(440.0, dur, 800 + k), a)

# 11. she goes still (42.3 -> 44.6): only the cold air and one low held note
x = local(3.6)
drone = (np.sin(2 * np.pi * 87.31 * x) * 0.6 + np.sin(2 * np.pi * 130.81 * x + 0.5) * 0.45 + np.sin(2 * np.pi * 174.61 * x + 1.0) * 0.25)
drone *= np.sin(np.pi * x / 3.6) ** 1.2 * (0.85 + 0.15 * np.sin(2 * np.pi * 0.35 * x))
put(buf, 42.35, drone, 0.019)

# 12. the town windows open again: one soft chime at 44.8, one at 45.9, then a cascade at 46.8 -> 47.4
put(buf, 44.80, chime(659.25, 1.8, 901, decay=1.2), 0.050)
put(buf, 45.92, chime(783.99, 1.8, 902, decay=1.2), 0.044)
put(buf, 45.97, chime(987.77, 1.8, 903, decay=1.1), 0.030)
for k, (tc, f) in enumerate([(46.84, 523.25), (46.95, 659.25), (47.05, 783.99), (47.15, 1046.5), (47.25, 1318.5), (47.35, 1568.0), (47.46, 2093.0)]):
    put(buf, tc, chime(f, 1.7, 910 + k, decay=0.95), 0.038 + 0.004 * k)

# 13. dawn: a broad warm C-major chord under everything from 45.4 on, swelling at "first sunbeam", high shimmer
C3, G3, C4, E4, G4, B4, D5, E5, G5 = 130.81, 196.0, 261.63, 329.63, 392.0, 493.88, 587.33, 659.25, 783.99
dawn_env = env([(44.9, 0), (46.6, .28), (47.8, .42), (48.6, .62), (49.6, .80), (50.6, .95), (51.6, 1.0), (52.8, .88), (LEN, .70)])
sw = 0.88 + 0.08 * np.sin(2 * np.pi * 0.22 * T) + 0.04 * np.sin(2 * np.pi * 0.57 * T + 2.0)
dawnpad = np.zeros(N)
for f, a in [(C3, .50), (G3, .40), (C4, .40), (E4, .34), (G4, .28), (B4, .16), (D5, .14), (E5, .10)]:
    dawnpad += a * (np.sin(2 * np.pi * f * 0.9987 * T) + np.sin(2 * np.pi * f * 1.0013 * T + 0.9))
dawnpad *= dawn_env * sw * 0.055
dawnshim = (np.sin(2 * np.pi * 1318.5 * T) + 0.7 * np.sin(2 * np.pi * 1568.0 * T + 0.8) + 0.5 * np.sin(2 * np.pi * 2093.0 * T + 1.9)) \
           * dawn_env * (0.5 + 0.5 * np.sin(2 * np.pi * 3.1 * T)) ** 2 * 0.011
buf += dawnpad + dawnshim

# 14. birds in the morning town (48.5 -> 53)
for k, (tb, base, notes, amp) in enumerate([(48.62, 3150, 3, .050), (49.38, 3650, 4, .056), (50.14, 3000, 3, .046),
                                            (50.92, 3550, 4, .052), (51.68, 3300, 3, .050), (52.34, 3850, 4, .044),
                                            (52.88, 3100, 2, .034)]):
    put(buf, tb, bird(950 + k, base, notes, 0.065 + 0.012 * (k % 2)), amp)

# 15. her little heart ticks again: lub-dub at 50.60 and 51.32, a small bright sparkle, one softer beat later
for tb, a in [(50.60, 0.34), (51.32, 0.30), (52.06, 0.20)]:
    put(buf, tb, thump(66, 44, 0.30, 0.070), a)
    put(buf, tb + 0.13, thump(58, 40, 0.25, 0.055), a * 0.72)
    put(buf, tb, bp(rng(int(tb * 10)).standard_normal(int(0.14 * SR)), 90, 380, 1.5) * np.exp(-local(0.14) / 0.030), a * 0.30)
for k, (tc, f, a) in enumerate([(50.66, 1046.5, .050), (50.72, 1318.5, .040), (51.38, 1318.5, .045), (51.44, 1568.0, .034)]):
    put(buf, tc, chime(f, 1.4, 1200 + k, decay=0.75), a)

# ---------------------------------------------------------------- master
bed = buf.copy()
bed -= np.mean(bed)
bed *= env([(0, 0), (0.25, 1), (LEN - 1.1, 1), (LEN, 0)])          # gentle top and tail
peak = np.max(np.abs(bed))
bed = bed / peak * 0.82
bed = np.tanh(bed * 1.25) / 1.25 * 1.02                          # a little warmth, never clipping
bed = np.clip(bed, -0.95, 0.95)

out = sys.argv[1] if len(sys.argv) > 1 else "bed.wav"
w = wave.open(out, "wb")
w.setnchannels(1)
w.setsampwidth(2)
w.setframerate(SR)
w.writeframes((bed * 32767).astype("<i2").tobytes())
w.close()
rms = np.sqrt(np.mean(bed ** 2))
print(f"{out}: {LEN:.2f} s, peak {np.max(np.abs(bed)):.3f}, rms {20 * np.log10(rms):.1f} dBFS")
for a, b in [(0, 8.4), (8.5, 11), (11, 17), (17, 22.4), (22.5, 32.6), (32.7, 40), (40, 42.4), (42.5, 44.8), (44.9, 47.8), (47.9, 53.4)]:
    seg = bed[int(a * SR):int(b * SR)]
    print(f"  {a:5.1f}-{b:5.1f} s  rms {20 * np.log10(np.sqrt(np.mean(seg ** 2)) + 1e-9):6.1f} dB  peak {np.max(np.abs(seg)):.2f}")
