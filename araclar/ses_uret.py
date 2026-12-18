#!/usr/bin/env python3
"""Oyunun ses efektlerini sıfırdan sentezler (hazır ses dosyası / lisans gerekmez).

Kullanım:  python3 araclar/ses_uret.py      -> assets/ses/*.wav
Gerekenler: numpy, scipy
"""
import os
import numpy as np
from scipy.signal import butter, sosfilt, sosfiltfilt
from scipy.io import wavfile

SR = 22050
KOK = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "ses")
rng = np.random.default_rng(1234)


def t(sure):
    return np.arange(int(sure * SR)) / SR


def gurultu(sure):
    return rng.standard_normal(int(sure * SR))


def bant(x, lo, hi, derece=2):
    return sosfilt(butter(derece, [lo, hi], "bandpass", fs=SR, output="sos"), x)


def alcak(x, f, derece=2):
    return sosfilt(butter(derece, f, "lowpass", fs=SR, output="sos"), x)


def yuksek(x, f, derece=2):
    return sosfilt(butter(derece, f, "highpass", fs=SR, output="sos"), x)


def zarf(n, atak, sonum):
    """Üstel sönümlü, yumuşak atak zarfı."""
    tt = np.arange(n) / SR
    a = np.clip(tt / max(atak, 1e-4), 0, 1)
    return a * np.exp(-np.maximum(tt - atak, 0) / sonum)


def karistir(*parcalar):
    n = max(len(p) for p in parcalar)
    out = np.zeros(n)
    for p in parcalar:
        out[: len(p)] += p
    return out


def kaydir(x, sn):
    return np.concatenate([np.zeros(int(sn * SR)), x])


def kaydet(ad, x, tepe=0.89):
    x = x - np.mean(x)
    # sonda tık olmasın
    k = min(len(x), int(0.01 * SR))
    x[-k:] *= np.linspace(1, 0, k)
    m = np.max(np.abs(x))
    if m > 0:
        x = x / m * tepe
    os.makedirs(KOK, exist_ok=True)
    wavfile.write(os.path.join(KOK, ad + ".wav"), SR, (x * 32767).astype(np.int16))
    print(f"{ad}.wav  {len(x)/SR:.2f} sn")


# ---------------------------------------------------------------- kılıç savurma
def savur(sure, f0, f1, f2):
    """Zamanla merkez frekansı değişen bant geçiren gürültü: havayı yaran kılıç."""
    n = int(sure * SR)
    g = gurultu(sure)
    out = np.zeros(n)
    blok = 128
    # merkez frekans eğrisi: yüksel, tepe, düş
    eg = np.interp(np.linspace(0, 1, n // blok + 1), [0, 0.45, 1], [f0, f1, f2])
    zi = None
    for i in range(0, n, blok):
        fc = eg[i // blok]
        sos = butter(2, [fc * 0.6, fc * 1.5], "bandpass", fs=SR, output="sos")
        if zi is None:
            zi = np.zeros((sos.shape[0], 2))
        from scipy.signal import sosfilt as _sf
        y, zi = _sf(sos, g[i : i + blok], zi=zi)
        out[i : i + blok] = y
    tt = np.arange(n) / n
    env = np.sin(np.pi * np.clip(tt / 0.55, 0, 1) * 0.5) ** 2 * np.exp(-np.maximum(tt - 0.45, 0) * 7)
    return out * env


for i, (s, a, b, c) in enumerate([(0.32, 350, 1500, 500), (0.28, 450, 1900, 650), (0.36, 300, 1250, 420)]):
    kaydet(f"savur{i+1}", savur(s, a, b, c))


# ---------------------------------------------------------------- çelik çarpışması (blok)
def celik(f0, sure=0.9, ahsap=0.5):
    tt = t(sure)
    oranlar = [1.0, 2.32, 2.76, 4.07, 5.40, 6.9, 8.93]
    out = np.zeros(len(tt))
    for k, r in enumerate(oranlar):
        f = f0 * r * (1 + rng.uniform(-0.01, 0.01))
        if f > SR / 2 - 500:
            continue
        sonum = 0.45 / (1 + k * 0.55)
        out += np.sin(2 * np.pi * f * tt + rng.uniform(0, 6.28)) * np.exp(-tt / sonum) / (1 + k * 0.35)
    # hafif titreşim (vuruş)
    out *= 1 + 0.15 * np.sin(2 * np.pi * 7 * tt)
    tik = yuksek(gurultu(0.02), 2500) * zarf(int(0.02 * SR), 0.0005, 0.004) * 2.0
    tok = np.sin(2 * np.pi * 140 * t(0.15) * (1 - 0.3 * t(0.15))) * zarf(int(0.15 * SR), 0.001, 0.04) * ahsap * 2.5
    return karistir(out * zarf(len(tt), 0.0008, 10), tik, tok)


for i, f in enumerate([780, 920, 690]):
    kaydet(f"celik{i+1}", celik(f))


# ---------------------------------------------------------------- darbe (zırha / bedene isabet)
def darbe(f_tok, zincir=0.5):
    tok_t = t(0.25)
    f = f_tok * (1 - 0.45 * np.clip(tok_t / 0.1, 0, 1))
    tok = np.sin(2 * np.pi * np.cumsum(f) / SR) * zarf(len(tok_t), 0.001, 0.07)
    et = alcak(gurultu(0.14), 1800) * zarf(int(0.14 * SR), 0.001, 0.03) * 1.3
    # zincir zırh şıngırtısı: kısa yüksek frekanslı taneler
    z = np.zeros(int(0.3 * SR))
    for _ in range(14):
        bas = int(rng.uniform(0, 0.12) * SR)
        ff = rng.uniform(2500, 6000)
        tn = t(0.04)
        tane = np.sin(2 * np.pi * ff * tn) * np.exp(-tn / 0.008) * rng.uniform(0.2, 0.6)
        z[bas : bas + len(tane)] += tane
    return karistir(tok * 1.2, et, z * zincir)


for i, (f, z) in enumerate([(120, 0.45), (95, 0.6), (140, 0.35)]):
    kaydet(f"darbe{i+1}", darbe(f, z))


# ---------------------------------------------------------------- yere düşme (ölüm)
def dusme():
    def gum(f, s):
        tt = t(0.3)
        return np.sin(2 * np.pi * f * tt * (1 - 0.4 * tt)) * zarf(len(tt), 0.002, s)
    hisirti = alcak(gurultu(0.5), 900) * zarf(int(0.5 * SR), 0.02, 0.12) * 0.4
    sing = np.zeros(int(0.6 * SR))
    for _ in range(20):
        bas = int(rng.uniform(0.05, 0.35) * SR)
        ff = rng.uniform(1800, 5000)
        tn = t(0.05)
        tane = np.sin(2 * np.pi * ff * tn) * np.exp(-tn / 0.01) * rng.uniform(0.1, 0.35)
        sing[bas : bas + len(tane)] += tane
    return karistir(gum(70, 0.08) * 1.4, kaydir(gum(55, 0.1), 0.18) * 1.1, hisirti, sing * 0.5)


kaydet("dusme1", dusme())
kaydet("dusme2", dusme())


# ---------------------------------------------------------------- yay bırakma (Karplus-Strong tel)
def yay_birak(f=105):
    n = int(0.55 * SR)
    p = int(SR / f)
    buf = rng.uniform(-1, 1, p)
    out = np.zeros(n)
    for i in range(n):
        out[i] = buf[i % p]
        buf[i % p] = 0.5 * (buf[i % p] + buf[(i + 1) % p]) * 0.994
    out = alcak(out, 1400) * zarf(n, 0.001, 0.15)
    sap = yuksek(gurultu(0.05), 1500) * zarf(int(0.05 * SR), 0.0005, 0.008) * 1.5
    tok_t = t(0.12)
    tok = np.sin(2 * np.pi * 180 * tok_t) * zarf(len(tok_t), 0.0005, 0.025)
    return karistir(out * 1.3, sap, tok)


kaydet("yay1", yay_birak(105))
kaydet("yay2", yay_birak(118))

# ---------------------------------------------------------------- ok vızıltısı (yakından geçerken)
kaydet("ok_vizilti", savur(0.3, 1800, 3200, 1400) * 1.0)


# ---------------------------------------------------------------- ok saplanması
def saplanma(f, parlak):
    tt = t(0.18)
    tok = np.sin(2 * np.pi * f * tt) * zarf(len(tt), 0.0005, 0.03)
    k = yuksek(gurultu(0.06), parlak) * zarf(int(0.06 * SR), 0.0003, 0.006)
    # sapın titreşimi
    tit = np.sin(2 * np.pi * 38 * tt) * np.sin(2 * np.pi * 900 * tt) * zarf(len(tt), 0.002, 0.06) * 0.3
    return karistir(tok, k * 0.9, tit)


kaydet("ok_beden", saplanma(160, 900))
kaydet("ok_yer", alcak(saplanma(110, 600), 2500))


def ahsap_tik():
    tt = t(0.25)
    out = np.zeros(len(tt))
    for f, s, a in [(320, 0.06, 1.0), (760, 0.04, 0.6), (1380, 0.025, 0.4), (2100, 0.015, 0.3)]:
        out += np.sin(2 * np.pi * f * tt) * np.exp(-tt / s) * a
    k = yuksek(gurultu(0.02), 2000) * zarf(int(0.02 * SR), 0.0003, 0.003)
    return karistir(out, k)


kaydet("ok_kalkan", ahsap_tik())


# ---------------------------------------------------------------- savaş borusu
def boru_nota(f, sure, guc=1.0, kayma=0.0):
    tt = t(sure)
    vib = 1 + 0.006 * np.sin(2 * np.pi * 5.2 * tt) * np.clip(tt / 0.4, 0, 1)
    perde = f * vib * (1 + kayma * np.clip(1 - tt / 0.12, 0, 1))
    faz = 2 * np.pi * np.cumsum(perde) / SR
    ses = np.zeros(len(tt))
    for h in range(1, 14):
        ses += np.sin(h * faz) / h ** 0.9
    # nefesle parlaklaşan ton: zarfa bağlı alçak geçiren
    env = np.clip(tt / 0.15, 0, 1) * np.clip((sure - tt) / 0.35, 0, 1)
    parlak = alcak(ses, 900) * (1 - env * 0.5) + alcak(ses, 2200) * env * 0.5
    nefes = bant(gurultu(sure), 500, 2500) * 0.03
    return (parlak + nefes) * env * guc


def boru(notalar):
    parcalar = []
    zaman = 0.0
    for f, s in notalar:
        a = boru_nota(f, s, kayma=-0.04)
        b = boru_nota(f * 1.004, s, 0.6, kayma=-0.05)  # ikinci boru, hafif kayık
        parcalar.append(kaydir(a + b, zaman))
        zaman += s * 0.92
    x = karistir(*parcalar)
    # basit yankı (açık alan)
    yank = np.zeros(len(x) + int(0.6 * SR))
    yank[: len(x)] += x
    for gec, k in [(0.13, 0.35), (0.29, 0.22), (0.47, 0.12)]:
        g = int(gec * SR)
        yank[g : g + len(x)] += alcak(x, 1500) * k
    return yank


D3, Fd3, A3, D4, A2 = 146.83, 185.0, 220.0, 293.66, 110.0
kaydet("boru", boru([(D3, 0.45), (A3, 2.0)]))
kaydet("zafer", boru([(D3, 0.3), (Fd3, 0.3), (A3, 0.3), (D4, 1.6)]))
kaydet("yenilgi", boru([(A3, 0.6), (Fd3 * 0.94, 0.6), (D3, 1.8)]), tepe=0.75)


# ---------------------------------------------------------------- ortam döngüleri
def dongu_yap(x, gecis=1.0):
    """Sonu başına yumuşakça bağla: kesintisiz döngü."""
    g = int(gecis * SR)
    bas, son = x[:g], x[-g:]
    w = np.linspace(0, 1, g)
    orta = x[g:-g].copy()
    birlesim = son * (1 - w) + bas * w
    return np.concatenate([orta, birlesim])


def ruzgar(sure=12.0):
    n = int(sure * SR)
    g = alcak(gurultu(sure + 2), 500, 3)[: n + 2 * SR]
    tt = np.arange(len(g)) / SR
    mod = 0.55 + 0.3 * np.sin(2 * np.pi * 0.11 * tt + 1) + 0.15 * np.sin(2 * np.pi * 0.27 * tt)
    hiss = bant(gurultu(sure + 2), 1200, 3500)[: len(g)] * 0.08 * (0.5 + 0.5 * np.sin(2 * np.pi * 0.17 * tt))
    return dongu_yap(g * mod + hiss, 2.0)


kaydet("ruzgar", ruzgar(), tepe=0.5)


def savas_ugultusu(sure=14.0):
    n = int((sure + 2) * SR)
    tt = np.arange(n) / SR
    # uzaktan kalabalık: insan sesi bandında dalgalanan gürültü
    kalabalik = bant(rng.standard_normal(n), 250, 900, 3)
    mod = 0.6 + 0.25 * np.sin(2 * np.pi * 0.23 * tt) + 0.15 * np.sin(2 * np.pi * 0.61 * tt + 2)
    out = kalabalik * mod * 0.5
    # uzaktan seyrek çelik sesleri
    for _ in range(int(sure * 3.2)):
        bas = int(rng.uniform(0, sure + 1.5) * SR)
        c = celik(rng.uniform(650, 1000), 0.5, 0.3) * rng.uniform(0.08, 0.25)
        c = alcak(c, 2500)
        son = min(n, bas + len(c))
        out[bas:son] += c[: son - bas]
    return dongu_yap(out, 2.0)


kaydet("savas_ugultusu", savas_ugultusu(), tepe=0.6)


# --- Toynak: çimenli toprağa vuran nal (boğuk gümleme + toprak hışırtısı)
def toynak(f, parlak):
    n = int(0.16 * SR)
    tt = t(0.16)
    gum = np.sin(2 * np.pi * (f * tt - 18 * tt * tt)) * zarf(n, 0.002, 0.028)
    toprak = bant(gurultu(0.16), 300, parlak) * zarf(n, 0.001, 0.02) * 0.5
    tik = yuksek(gurultu(0.16), 2500) * zarf(n, 0.0005, 0.004) * 0.12
    return alcak(karistir(gum, toprak, tik), 4000)


for i, (f, p) in enumerate([(70, 1400), (82, 1700), (64, 1200)]):
    kaydet(f"toynak{i+1}", toynak(f, p))
