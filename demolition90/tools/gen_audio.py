"""임시 효과음과 배경음을 합성한다. 외부 음원 없음. 실행: python3 tools/gen_audio.py"""
import os, wave
import numpy as np
R = 32000
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "audio")
rng = np.random.default_rng(90)
T = lambda s: np.arange(int(s * R)) / R
sin = lambda f, t: np.sin(2 * np.pi * f * t)
noise = lambda t: rng.uniform(-1, 1, len(t))
def low(x, hz):
    f = np.fft.rfft(x); q = np.fft.rfftfreq(len(x), 1 / R)
    return np.fft.irfft(f / (1 + (q / hz) ** 4), len(x))
def band(x, a, b): return low(x, b) - low(x, a)
def save(name, x, gain):
    x = x / max(1e-6, np.abs(x).max()) * gain
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(R)
        w.writeframes((np.clip(x, -1, 1) * 32000).astype("<i2").tobytes())
t = T(.5); save("start", sin(np.where(t < .2, 660, 990), t) * np.exp(-((t % .2) * 6)), .5)
t = T(.14); save("pick", (sin(500, t) + .5 * sin(1500, t) + .4 * band(noise(t), 1500, 6000)) * np.exp(-t * 35), .5)
t = T(.25); save("drop", (sin(85, t) + .6 * low(noise(t), 900)) * np.exp(-t * 22), .7)
t = T(.25); save("throw", band(noise(t), 400, 2500) * np.sin(np.pi * t / .25) ** 2, .45)
t = T(.4); save("break", band(noise(t), 2500, 11000) * np.exp(-t * 14) + .4 * sin(3100, t) * np.exp(-t * 18), .6)
t = T(.2); save("deny", (sin(180, t) + .4 * sin(360, t)) * (t < .08) + sin(140, t) * (t > .1), .3)
t = T(.12); save("step", low(noise(t), 700) * np.exp(-t * 45), .3)
t = T(.7); save("load", low(noise(t), 500) * np.exp(-t * 16) * 2 + .35 * sin(1318, t) * np.exp(-t * 6) + .3 * sin(1976, t) * np.exp(-np.maximum(0, t - .09) * 7) * (t > .09), .75)
t = T(.6); save("open", sin(210, t) * np.exp(-t * 14) + .5 * band(noise(t), 800, 5000) * np.exp(-t * 20) + .2 * sin(420 + 90 * t, t) * np.exp(-t * 5), .65)
t = T(.5); save("work", band(noise(t), 300, 3000) * np.exp(-((t % .25) * 22)), .3)
t = T(.5); save("cash", sum(sin(f, t) * np.exp(-np.maximum(0, t - d) * 9) * (t > d) for f, d in [(1568, 0), (2093, .07), (2637, .14)]), .45)
t = T(.25); save("gavel", (sin(260, t) + low(noise(t), 1800)) * np.exp(-t * 28), .7)
t = T(.08); save("bid", sin(880, t) * np.exp(-t * 30), .4)
t = T(1.6); save("stage_1", band(noise(t), 1200, 5000) * np.sin(np.pi * t / 1.6) * (.5 + .5 * sin(11, t) ** 2), .22)
t = T(1.5); save("stage_2", low(noise(t), 160) * np.exp(-t * 2) * 5 + .3 * sin(820, t) * ((t % .4) < .18) * (t < .7), .7)
t = T(2); f = 620 - 170 * np.cos(np.pi * t); save("stage_3", np.sin(2 * np.pi * np.cumsum(f) / R) + .3 * np.sin(4 * np.pi * np.cumsum(f) / R), .22)
t = T(1.6); save("stage_4", (low(noise(t), 220) * 4 + band(noise(t), 500, 3000) * .5) * np.exp(-t * 2.6), .85)
t = T(.1); save("tick", sin(1250, t) * np.exp(-t * 30), .5)
t = T(4); save("stage_5", (low(noise(t), 130) * 6 + band(noise(t), 200, 2500) * (.4 + .6 * (sin(3.1, t) > 0))) * np.minimum(1, t * 5) * np.exp(-t * .9), .95)
def pad(notes, t, L):  # 이어 붙여도 끊기지 않게 주기를 길이에 맞춘다
    x = np.zeros_like(t)
    for n in notes:
        f = round(440 * 2 ** ((n - 69) / 12) * L) / L
        for k, a in ((1, 1), (2, .35), (3, .12)): x += a * sin(f * k, t)
    return x
L = 24; t = T(L); x = np.zeros_like(t); S = L / 4
for i, ch in enumerate([(50, 57, 60, 64), (46, 53, 57, 62), (43, 50, 58, 62), (45, 52, 55, 61)]):
    d = np.abs(((t - (i + .5) * S + L / 2) % L) - L / 2); x += pad(ch, t, L) * np.clip(1.15 - d / (S / 2) * .75, 0, 1) ** 2 * (d < S * .77)
pl = np.zeros_like(t)
for i in range(32):
    n = [74, 69, 72, 76, 70, 74, 77, 74, 70, 74, 67, 74, 69, 73, 76, 73][(i // 2) % 16]; s = i * L / 32
    if i % 4 != 3: u = t - s; pl += np.where(u >= 0, sin(440 * 2 ** ((n - 69) / 12), u) * np.exp(-np.maximum(u, 0) * 3), 0)
save("music_office", x + pl * 2.2, .4)
L = 16; t = T(L); beat = L / 32; u = t % beat
x = pad((38, 45), t, L) * (.6 + .4 * sin(2 / beat / 2, t)) + 4 * sin(55, u) * np.exp(-u * 12) + .8 * band(noise(t), 5000, 9000) * np.exp(-((t % (beat / 2)) * 50))
for i in range(64):
    n = [62, 65, 69, 65, 62, 65, 70, 65][i % 8]; v = t - i * L / 64; x += np.where(v >= 0, .9 * sin(440 * 2 ** ((n - 69) / 12), v) * np.exp(-np.maximum(v, 0) * 9), 0)
save("music_run", x, .4)
t = T(.55); save("crack", (band(noise(t), 700, 5000) * (np.exp(-t * 26) + .7 * np.exp(-np.maximum(0, t - .11) * 30) * (t > .11)) + 1.2 * low(noise(t), 260) * np.exp(-t * 12)), .7)
t = T(1.1); save("shutter", band(noise(t), 900, 6500) * np.exp(-((t % .09) * 38)) * np.minimum(1, t * 12) * np.exp(-t * 1.6) + .25 * sin(190, t) * np.exp(-t * 7), .5)
t = T(2.2); save("water", (band(noise(t), 500, 7000) * (.75 + .25 * sin(7, t)) + low(noise(t), 400)) * np.minimum(1, t * 9) * np.exp(-t * 1.3), .5)
