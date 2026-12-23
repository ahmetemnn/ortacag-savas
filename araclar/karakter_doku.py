#!/usr/bin/env python3
"""Faz 5: karakter renk dokularını aydınlatır ve metal/pürüz haritası (ORM) üretir.
Kaynaklar araclar/kaynak/ içindedir (özgün Mixamo dokuları); çıktı assets/karakterler/.
UV, iskelet ve animasyonlara dokunmaz. Yüz ve ten bölgeleri aynen kalır (ten.gdshader maskeleri renge bakar)."""
import os
import numpy as np
from PIL import Image, ImageFilter
os.chdir(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
K, C = "araclar/kaynak/", "assets/karakterler/"

def oku(ad, mod="RGB"):
    return np.asarray(Image.open(K + ad).convert(mod).resize((1024, 1024), Image.LANCZOS)).astype(np.float32) / 255
def adim(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def yumusat(m, r):
    return np.asarray(Image.fromarray((np.clip(m, 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r))).astype(np.float32) / 255
def desen(ad):
    # Poly Haven dokusunun ortalaması 1 olan parlaklık deseni
    g = np.asarray(Image.open("dokular/cevre/%s/%s_diff.jpg" % (ad, ad)).convert("L").resize((512, 512))).astype(np.float32) / 255
    g = np.tile(g, (2, 2)); return np.clip(g / g.mean(), 0.6, 1.5)
Y, X = np.mgrid[0:1024, 0:1024] / 1024.0
def bolge(x0, y0, x1, y1): return ((X >= x0) & (X <= x1) & (Y >= y0) & (Y <= y1)).astype(np.float32)

def uret(ad, c, metal, ten, ac_metal, ac_kumas, kumas_deseni, p_metal, p_kumas):
    metal = metal * (1 - ten)
    demir, kum = desen("demir"), desen(kumas_deseni)
    # Koyu boyanmış zırhı aç: gama + kazanç; çizim ayrıntısı korunur
    m = np.clip(c, 0, 1) ** ac_metal[0] * ac_metal[1] * (0.75 + 0.25 * demir)[..., None]
    k = np.clip(c, 0, 1) ** ac_kumas[0] * ac_kumas[1] * (0.7 + 0.3 * kum)[..., None]
    y = k * (1 - metal[..., None]) + m * metal[..., None]
    y = y * (1 - ten[..., None]) + c * ten[..., None]
    Image.fromarray((np.clip(y, 0, 1) * 255).astype(np.uint8)).save(C + ad[0], optimize=True)
    g = c.mean(axis=2)
    puruz = metal * np.clip(p_metal + (demir - 1) * 0.25 - (g - g.mean()) * 0.2, 0.25, 0.7) + (1 - metal) * np.clip(p_kumas + (kum - 1) * 0.15, 0.6, 1)
    puruz = puruz * (1 - ten) + 0.62 * ten
    orm = np.stack([np.ones_like(metal), puruz, metal * 0.85], axis=2)
    Image.fromarray((np.clip(orm, 0, 1) * 255).astype(np.uint8)).resize((512, 512), Image.LANCZOS).save(C + ad[1], optimize=True)
    print(ad, "metal %.2f ten %.2f" % (metal.mean(), ten.mean()))

def renk(c):
    mx, mn = c.max(axis=2), c.min(axis=2)
    return mx, (mx - mn) / np.maximum(mx, 1e-3)

c, s = oku("paladin_0.png"), oku("paladin_1.png", "L")
mx, sat = renk(c)
ten = yumusat(bolge(0, .645, .33, .80) * 1.0, 3)
sari = ((c[..., 0] > c[..., 2] * 1.6) & (c[..., 1] > c[..., 2] * 1.25) & (mx > .22)).astype(np.float32)
metal = yumusat(np.maximum((1 - adim(.18, .32, sat)) * adim(.10, .35, s), sari * adim(.1, .3, s)), 1.2)
uret(("paladin_0.png", "paladin_orm.png"), c, metal, ten, (.72, 1.45), (.8, 1.35), "deri", .42, .85)

c, s = oku("knight_0.png"), oku("knight_1.png", "L")
mx, sat = renk(c)
ten = yumusat(bolge(0, 0, .46, .56) * (1 - bolge(.33, .5, .46, .56)), 3)
metal = yumusat((1 - adim(.12, .22, sat)) * adim(.12, .3, s) * adim(.1, .2, mx), 1.2)
uret(("knight_0.png", "knight_orm.png"), c, metal, ten, (.9, 1.08), (.85, 1.15), "keten", .4, .88)

c = oku("erika_2.png")
mx, sat = renk(c)
ten = yumusat(bolge(0, 0, .48, .29), 3)
sari = ((c[..., 0] > c[..., 2] * 1.5) & (c[..., 1] > c[..., 2] * 1.3) & (mx > .3)).astype(np.float32)
uret(("erika_2.png", "erika_orm.png"), c, yumusat(sari, 1.2), ten, (.8, 1.25), (.7, 1.3), "deri", .45, .8)

# Boyalı deri parçaları için renksiz deri deseni (özgün deride mavi kanal yok denecek kadar az, renk kaydırıyordu)
g = np.asarray(Image.open("dokular/cevre/deri/deri_diff.jpg").convert("L").resize((256, 256), Image.LANCZOS)).astype(np.float32) / 255
g = np.clip(0.55 * (0.35 + 0.65 * g / g.mean()), 0, 1)
Image.fromarray((np.stack([g] * 3, axis=2) * 255).astype(np.uint8)).save("dokular/cevre/deri/deri_gri.png", optimize=True)
print("deri_gri dogrusal ortalama", float((g ** 2.2).mean()))
# Arayüz: koyu ahşap ve parşömen
w = np.asarray(Image.open("dokular/cevre/ahsap_kalas/ahsap_kalas_diff.jpg").convert("L").resize((512, 512), Image.LANCZOS)).astype(np.float32) / 255
w = np.clip(0.62 + (w - w.mean()) * 0.85, 0, 1)
os.makedirs("arayuz", exist_ok=True)
Image.fromarray((np.stack([w, w * .97, w * .93], axis=2) * 255).astype(np.uint8)).save("arayuz/ahsap.png", optimize=True)
r = np.random.default_rng(9); p = np.zeros((256, 256), np.float32)
for n, a in [(4, .10), (8, .07), (16, .05), (64, .03), (256, .03)]:
    z = np.tile(r.random((n, n)).astype(np.float32), (3, 3))
    b = np.asarray(Image.fromarray((z * 255).astype(np.uint8)).resize((768, 768), Image.BICUBIC)).astype(np.float32) / 255
    p += (b[256:512, 256:512] - .5) * a * 2
b = np.array([.86, .78, .60]); k = np.clip(b[None, None] * (1 + p[..., None] * np.array([.8, 1, 1.4])), 0, 1)
Image.fromarray((k * 255).astype(np.uint8)).save("arayuz/parsomen.png", optimize=True)

# 1.4: şövalyenin kırmızı kumaşı renksizleştirilir, yeri ORM'nin R kanalına yazılır; krallık rengi oyunda verilir.
def kumas_ayir():
    c = np.asarray(Image.open(C + "knight_0.png").convert("RGB")).astype(np.float32) / 255
    y = np.maximum(bolge(.495, .155, .957, .53), bolge(0, .44, .39, 1.0) * (1 - bolge(.085, .935, 1, 1)))
    # Sarı şeritte yeşil kırmızıya yakındır; kırmızı bezde geride kalır
    m = yumusat(adim(1.18, 1.4, c[..., 0] / np.maximum(c[..., 1], 1e-3)) * adim(.12, .24, c[..., 0]) * y, .8) * y
    g = c @ np.array([.4, .4, .2], np.float32)
    ort = float((g * m).sum() / m.sum())
    gri = np.clip(g / ort * .86, 0, 1)[..., None]
    n = c * (1 - m[..., None]) + gri * m[..., None]
    Image.fromarray((np.clip(n, 0, 1) * 255).astype(np.uint8)).save(C + "knight_0.png", optimize=True)
    o = np.asarray(Image.open(C + "knight_orm.png").convert("RGB")).copy()
    o[..., 0] = np.asarray(Image.fromarray((m * 255).astype(np.uint8)).resize((512, 512), Image.LANCZOS))
    Image.fromarray(o).save(C + "knight_orm.png", optimize=True)
    print("kumas", float(m.mean()))
kumas_ayir()
