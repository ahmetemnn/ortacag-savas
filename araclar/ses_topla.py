#!/usr/bin/env python3
"""1.4.3 toplu asker sesleri: depodaki CC0 kayıtların katmanlanması ve küçük sentez.
Çıktı assets/ses/{kalkan_kir,kalkan_vur,dur,cekil,ok_yagmur}.ogg. Gerekenler: numpy, ffmpeg."""
import os, subprocess, tempfile, wave
import numpy as np
K = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "ses")
SR = 22050
r = np.random.default_rng(143)

def oku(ad):
    ham = subprocess.run(["ffmpeg", "-v", "error", "-i", os.path.join(K, ad), "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"], capture_output=True, check=True).stdout
    return np.frombuffer(ham, np.float32).copy()

def perde(x, k):
    return np.interp(np.arange(0, len(x) - 1, k), np.arange(len(x)), x)

def alcak(x, f):
    X = np.fft.rfft(x); h = np.fft.rfftfreq(len(x), 1 / SR)
    return np.fft.irfft(X / (1 + (h / f) ** 4), len(x))

def koy(out, x, sn, guc=1.0):
    i = int(sn * SR); x = x[: max(0, len(out) - i)]
    out[i:i + len(x)] += x * guc

def yaz(ad, x, tepe=0.8, kbit=40):
    n = int(0.03 * SR); x[-n:] *= np.linspace(1, 0, n)
    x = np.tanh(x / np.max(np.abs(x)) * 1.6); x = x / np.max(np.abs(x)) * tepe
    with tempfile.NamedTemporaryFile(suffix=".wav") as t:
        with wave.open(t.name, "wb") as w:
            w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype("<i2").tobytes())
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", t.name, "-c:a", "libvorbis", "-b:a", "%dk" % kbit, "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact", os.path.join(K, ad + ".ogg")], check=True)
    print(ad, "%.2f sn %d bayt" % (len(x) / SR, os.path.getsize(os.path.join(K, ad + ".ogg"))))

def sec(l): return l[r.integers(len(l))]
tahta = [oku("temas_tahta%d.wav" % i) for i in (1, 2, 3)]
bagir = [oku("bagir%d.wav" % i) for i in range(1, 7)]
dusme = [oku("dusme%d.wav" % i) for i in (1, 2)]
vizilti = oku("ok_vizilti.wav")

# Kalkan kırılması: tok darbe, ardından çatırdayan tahta lifleri
x = np.zeros(int(0.75 * SR))
koy(x, perde(tahta[0], 0.62), 0, 1.2); koy(x, perde(tahta[1], 0.8), 0.015, 0.9)
for i in range(26):
    n = int(r.uniform(0.003, 0.012) * SR)
    koy(x, r.normal(0, 1, n) * np.exp(-np.arange(n) / n * 4), 0.03 + r.exponential(0.09), r.uniform(0.1, 0.4))
yaz("kalkan_kir", x, 0.89)

# Kalkan duvarı: üç kez topluca kalkana vurma
x = np.zeros(int(1.75 * SR))
for v in range(3):
    for i in range(11):
        koy(x, perde(sec(tahta), r.uniform(0.6, 0.95)), 0.05 + v * 0.46 + abs(r.normal(0, 0.028)), r.uniform(0.3, 0.8))
yaz("kalkan_vur", alcak(x, 3200))

# Dur: tek kısa kalabalık ses ve ayak vuruşu
x = np.zeros(int(0.95 * SR))
for i in range(7):
    b = perde(sec(bagir), r.uniform(0.82, 1.0)); n = min(len(b), int(0.42 * SR)); b = b[:n] * np.linspace(1, 0, n) ** 0.6
    koy(x, b, 0.02 + abs(r.normal(0, 0.035)), r.uniform(0.3, 0.6))
for i in range(8):
    koy(x, perde(sec(dusme), r.uniform(0.9, 1.3)), 0.3 + abs(r.normal(0, 0.03)), r.uniform(0.2, 0.5))
yaz("dur", alcak(x, 3800))

# Çekil: iki kısa, alçalan boru sesi ve uzak bağırışlar
x = np.zeros(int(1.9 * SR))
for bas, f, sure in ((0.0, 233.1, 0.5), (0.55, 174.6, 1.0)):
    n = int(sure * SR); t = np.arange(n) / SR
    faz = 2 * np.pi * f * (t + 0.0007 * np.sin(2 * np.pi * 5.2 * t))
    n_ = sum(np.sin(faz * k) * a for k, a in ((1, 1), (2, .75), (3, .55), (4, .32), (5, .2), (6, .1)))
    koy(x, n_ * np.minimum(1, t / 0.04) * np.minimum(1, (sure - t) / 0.12), bas, 0.4)
for i in range(6):
    koy(x, perde(sec(bagir), r.uniform(0.8, 1.05)), 0.75 + r.uniform(0, 0.5), r.uniform(0.15, 0.35))
yaz("cekil", alcak(x, 3400))

# Ok yağmuru: üst üste binen vızıltılar
x = np.zeros(int(1.5 * SR))
for i in range(22):
    v = perde(vizilti, r.uniform(0.75, 1.3))
    koy(x, v * np.hanning(len(v)), np.clip(r.normal(0.42, 0.24), 0, 1.0), r.uniform(0.2, 0.6))
yaz("ok_yagmur", alcak(x, 6000))
