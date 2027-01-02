"""Üç Kıta tersanesi. Boyutlar metre, su hattı Z=0, pruva +Y.

Python 3, NumPy ve Pillow ile Bob'un tools klasörü gerekir. Proje kökünde
PYTHONPATH=/yol/bob-main/tools python3 araclar/gemiler.py assets/gemi
Oyun yalnız iki GLB kullanır. Bob veya Python oyuncunun cihazında gerekmez.
"""
from collections import defaultdict
from math import cos, sin, pi, tau
from pathlib import Path
import struct
import sys

import numpy as np
from glb_atlas import join, linear
from glb_shapes import append, vectors
from glb_uv import write_glb

PALET = {
    "gölge": "281823", "katran": "38232a", "ceviz": "603328", "meşe": "8d4b2e",
    "kestane": "a75d35", "sedir": "bc7542", "bal": "d39858", "kum": "dcae75",
    "halat": "643b28", "urgan": "c8975d", "pirinç": "d78e31", "altın": "ffcb65",
    "güneş": "ffdb7e", "ipek": "fff1cb", "keten": "f0d7a4", "gölge bez": "cfaf7d",
    "deniz": "0d4150", "cam": "0a2938", "çini": "117577", "turkuaz": "37b5a8",
    "bordo": "671a34", "kızıl": "aa2337", "nar": "d2413b", "demir": "314151",
    "lale": "f17047", "fener": "ffe292", "fildişi": "f8e4b7",
}
Z = np.array([0., 0., 1.])
X = np.array([1., 0., 0.])
IKI = (-1, 1)


def birim(v):
    return v / np.linalg.norm(v)


def gltf(v):
    return (v[0], v[2], -v[1])


class Tersane:
    def __init__(self):
        self.grup = defaultdict(list)
        self.halatlar = []
        self.bezler = []

    def yuz(self, boya, *noktalar):
        p = np.asarray(noktalar)
        n = np.cross(p[1]-p[0], p[2]-p[0])
        if np.linalg.norm(n) < 1e-9:
            raise ValueError(f"Sıfır alanlı yüz {boya}, {p}")
        self.grup[boya].append((p, birim(n)))

    def kutu(self, boya, merkez, boy):
        x, y, z = np.asarray(boy)/2
        p = [np.add(merkez, (i*x, j*y, k*z)) for k in IKI
             for i, j in [(-1,-1), (1,-1), (1,1), (-1,1)]]
        self.yuz(boya, *p[3::-1])
        self.yuz(boya, *p[4:])
        for i in range(4):
            j = (i+1) % 4
            self.yuz(boya, p[i], p[j], p[j+4], p[i+4])

    def kiris(self, boya, bas, bit, r, n=5, uc=None, kapak=True):
        a, b = np.asarray(bas), np.asarray(bit)
        w = birim(b-a)
        u = birim(np.cross(w, Z if abs(w[2]) < .9 else X))
        v = np.cross(w, u)
        yon = [u*cos(i*tau/n)+v*sin(i*tau/n) for i in range(n)]
        ust = r if uc is None else uc
        p, q = [a+r*t for t in yon], [b+ust*t for t in yon]
        for i in range(n):
            self.yuz(boya, p[i-1], p[i], q[i], q[i-1])
        if kapak:
            self.yuz(boya, *p[::-1])
            self.yuz(boya, *q)

    def ip(self, a, b, r=.018, boya="halat"):
        self.halatlar.append((np.asarray(a), np.asarray(b)))
        self.kiris(boya, a, b, r, 3, kapak=False)

    def bez(self, boya, *koseler):
        self.yuz(boya, *koseler)
        for i in range(2, len(koseler)):
            self.bezler.append([koseler[0], koseler[i-1], koseler[i]])

    def donanimi_denetle(self):
        """Halatın uçları yelkene bağlanabilir. Gövdesi bezi kesemez."""
        # Möller–Trumbore ile bir halatı tüm bez üçgenlerine karşı sına.
        a, b, c = np.asarray(self.bezler).transpose(1, 0, 2)
        e, f = b-a, c-a
        for bas, son in self.halatlar:
            yon = son-bas
            h = np.cross(yon, f)
            det = (e*h).sum(axis=1)
            ters = np.divide(1., det, out=np.zeros_like(det), where=np.abs(det)>1e-9)
            q = np.cross(bas-a, e)
            u = ((bas-a)*h).sum(axis=1)*ters
            v = (q*yon).sum(axis=1)*ters
            t = (q*f).sum(axis=1)*ters
            if np.any((u>=0) & (v>=0) & (u+v<=1) & (t>1e-5) & (t<1-1e-5)):
                raise ValueError(f"Halat yelkeni deliyor {bas} → {son}")


    def yaz(self, ad, hedef):
        self.donanimi_denetle()
        # Sadece düz renkli geometri ver. Bob bütün parçaların indislerini,
        # UV'lerini, renk ve pürüzlülük atlaslarını tek yüzeyde birleştirir.
        doc = {"asset": {"version": "2.0", "generator": "Uc Kita / Bob glb_atlas"},
               "nodes": [], "meshes": [], "accessors": [], "bufferViews": [],
               "materials": [], "buffers": [{"byteLength": 0}], "scene": 0,
               "scenes": [{"name": ad, "nodes": list(range(len(self.grup)))}]}
        veri = bytearray()
        for i, (boya, yuzler) in enumerate(self.grup.items()):
            renk = [linear(c/255) for c in bytes.fromhex(PALET[boya])]
            metal = boya in ("demir", "pirinç", "altın")
            pbr = {"baseColorFactor": renk+[1.], "roughnessFactor": .37 if metal else .8,
                   "metallicFactor": .62 if metal else 0.}
            doc["materials"].append({"name": boya, "pbrMetallicRoughness": pbr,
                                     "doubleSided": True})
            tek, indis = {}, []
            for pts, n in yuzler:
                s = []
                for pt in pts:
                    anahtar = gltf(pt) + gltf(n)
                    s.append(tek.setdefault(anahtar, len(tek)))
                for j in range(2, len(s)):
                    indis.extend([s[0], s[j-1], s[j]])
            alan = {"POSITION": vectors(doc, veri, [t[:3] for t in tek], True),
                    "NORMAL": vectors(doc, veri, [t[3:] for t in tek])}
            ham = struct.pack(f"<{len(indis)}H", *indis)
            doc["accessors"].append({"bufferView": append(doc, veri, ham, 34963),
                                     "componentType": 5123, "count": len(indis), "type": "SCALAR"})
            parca = {"attributes": alan, "indices": len(doc["accessors"])-1, "material": i}
            doc["meshes"].append({"name": boya, "primitives": [parca]})
            doc["nodes"].append({"name": boya, "mesh": i})
        veri, adet, boyut, kalan = join(doc, veri, pad=12, most=256)
        assert not kalan and adet == len(self.grup) and len(doc["meshes"]) == 1
        doc["nodes"] = [{"name": ad, "mesh": 0}]
        doc["scenes"][0]["nodes"] = [0]
        doc["meshes"][0]["name"] = ad
        doc["materials"][0]["name"] = ad + "_atlas"
        doc["buffers"][0]["byteLength"] = len(veri)
        write_glb(hedef, doc, veri)
        ref = doc["meshes"][0]["primitives"][0]["indices"]
        print(ad, adet, "renk", boyut, "atlas", doc["accessors"][ref]["count"]//3,
              "üçgen", hedef.stat().st_size, "bayt")


def tekne(t, posta, renk, h):
    # Her posta (boyuna uzaklık, yarı genişlik, küpeşte yükselişi).
    # Bindirme kaplama, su kesimi, renkli kuşak ve altın yaldız.
    kesit = [
        (-.74, .24, "katran"), (-.42, .70, "ceviz"), (-.06, .9, "meşe"),
        (.10, .94, "kestane"), (.24, .97, "meşe"), (.37, 1, "katran"),
        (.42, 1.015, "sedir"), (.56, 1, "ceviz"), (.6, .995, "pirinç"),
        (.65, .99, renk), (h+.16, .96, "altın"), (h+.22, .97, "ceviz"),
        (h+.29, .98, "bal"), (h+.29, .90, "meşe"), (h, .9, None)]
    for taraf in IKI:
        once = None
        for y, w, ust in posta:
            c = [(taraf*w*r, y, z + ust*min(1, max(0, (z+.45)/(h+.3))))
                 for z, r, _ in kesit]
            if once:
                for i, (_, _, boya) in enumerate(kesit[:-1]):
                    yuz = [once[i], c[i], c[i+1], once[i+1]]
                    t.yuz(boya, *yuz[::taraf])
            once = c
    for y, w, ust in (posta[0], posta[-1]):
        for i in range(len(kesit)-3):
            p = [(w*r, y, z + ust*min(1, max(0, (z+.45)/(h+.3))))
                 for z, r, _ in kesit[i:i+2]]
            yuz = [(-p[0][0], y, p[0][2]), *p, (-p[1][0], y, p[1][2])]
            t.yuz(kesit[i][2], *yuz[::1 if y < 0 else -1])
    for (a, wa, ua), (b, wb, ub) in zip(posta, posta[1:]):
        t.yuz("katran", (-wa*.24,a,-.74), (-wb*.24,b,-.74), (wb*.24,b,-.74), (wa*.24,a,-.74))
        for j in range(12):
            x = (j-6)*.15
            t.yuz(("bal","sedir","kum","bal")[j%4],
                  (x*wa,a,h+ua), ((x+.15)*wa,a,h+ua),
                  ((x+.15)*wb,b,h+ub), (x*wb,b,h+ub))


def bayrak(t, merkez, boya, boy=1.65):
    # Uç çift dil. Kabarık kumaşın izi yatayda direğin gerisine uzanır.
    def p(u, v):
        return np.add(merkez, (boy*.09*sin(6*u), -boy*u, boy*(v+.045*sin(7*u)-.09*u)))
    for i in range(6):
        a, b = .8*i/6, .8*(i+1)/6
        for alt, ust, c in ((-.24,-.19,"altın"),(-.19,0,boya)):
            t.yuz(c, p(a,ust), p(b,ust), p(b,alt), p(a,alt))
    for v in (0,-.24):
        t.yuz(boya, p(.8,v), p(1,v), p(.8,-.12))


def arma(t, xy, r, boya, ic):
    # Uçları iki tonlu sekiz kollu pusula. İki yandan görülebilir.
    def parca(c, a, b, d):
        # Uzun uçları iki parçaya bölerek bombeli yelkenin yüzeyini izle.
        ab, ad = (a+b)*.5, (a+d)*.5
        for yon in IKI:
            for ucgen in ((a,ab,ad),(ab,b,d),(ab,d,ad)):
                t.yuz(c, *(xy(r*x,r*y,yon) for x,y in ucgen))

    def nokta(boy, aci):
        return boy*np.array([cos(aci),sin(aci)])

    for i in range(8):
        a = i*pi/4
        uc = nokta(.98 if i%2 == 0 else .72, a)
        for j in IKI:
            parca(boya if j == 1 else ic, uc, nokta(.25,a), nokta(.4,a+j*pi/8))
        parca(ic, nokta(0,0), nokta(.20,a), nokta(.20,a+pi/4))


def varil(t, x, y, z):
    taban = np.array([x, y, z])
    for a, b, r, s, c in [(0,.36,.25,.30,"kestane"),(.36,.72,.30,.25,"sedir"),
                           (.11,.17,.275,.284,"demir"),(.54,.6,.284,.275,"demir")]:
        t.kiris(c, taban+a*Z, taban+b*Z, r, 8, s, kapak=(a==.36))
    t.kiris("ceviz", taban+.72*Z, taban+.74*Z, .05, 5)


def sandik(t, x, y, z):
    t.kutu("meşe", (x,y,z+.28), (.7,.61,.56))
    for i in IKI:
        t.kutu("demir", (x+i*.23,y,z+.28), (.065,.64,.58))
        t.kutu("sedir", (x,y,z+.28+i*.23), (.72,.625,.072))
    t.kutu("altın", (x,y+.32,z+.33), (.1,.045,.14))


def seren(t, a, b, r=.062):
    t.kiris("meşe", a, b, r, 7)
    for p, q in ((a,b),(b,a)):
        v = birim(np.subtract(q,p))
        t.kiris("pirinç", p-.018*v, p+.15*v, r*1.24, 7)


def fener(t, x, y, z):
    a = np.array([x,y,z])
    t.kiris("ceviz", a, a+.55*Z, .048)
    t.kiris("fener", a+.53*Z, a+.83*Z, .12, 6, .16)
    t.kiris("pirinç", a+.83*Z, a+.99*Z, .19, 6, .036)
    t.kiris("demir", a+.48*Z, a+.55*Z, .1, 6, .145)


def yelkenli():
    t = Tersane()
    posta = [(-4.15,.80,.54),(-3.45,1.19,.22),(-2.46,1.46,.04),(-1.55,1.61,0),
             (0,1.66,0),(1.6,1.53,0),(2.6,1.27,.06),(3.6,.84,.29),(4.56,.065,.83)]
    tekne(t, posta, "deniz", 1.02)
    # Arka kastel, teras, ışıklı kıç kamarası ve dümen.
    t.kutu("ceviz", (0,-3.25,1.66), (1.85,1.72,1.15))
    t.kutu("meşe", (0,-3.25,2.23), (2.35,1.88,.16))
    t.kutu("pirinç", (0,-3.25,2.35), (2.4,1.92,.08))
    t.kutu("deniz", (0,-3.25,2.51), (2.32,1.87,.29))
    t.kutu("bal", (0,-3.25,2.69), (2.42,1.96,.09))
    t.kutu("sedir", (0,-3.25,2.74), (2.2,1.76,.025))
    t.kutu("bal", (0,-4.08,3.19), (2.16,.1,.085))
    t.kutu("ceviz", (0,-4.08,2.96), (.1,.1,.47))
    t.kiris("katran", (0,-4.25,2.25), (0,-4.35,-.43), .105, 6)
    t.kutu("ceviz", (0,-4.57,.23), (.12,.49,1.23))
    for i in range(-2,3):
        t.kutu("pirinç", (i*.34,-4.115,1.93), (.275,.07,.36))
        t.kutu("cam", (i*.34,-4.155,1.93), (.2,.03,.285))
    for s in IKI:
        for j in range(3):
            t.kutu("pirinç", (s*.939,-3.84+.55*j,1.89), (.055,.37,.48))
            t.kutu("cam", (s*.972,-3.84+.55*j,1.89), (.018,.30,.39))
        fener(t, s*1.05,-4,2.74)
        for y in (-4.08,-3.27,-2.42):
            t.kutu("ceviz", (s*1.09,y,2.95), (.095,.1,.47))
        t.kutu("bal", (s*1.09,-3.24,3.19), (.11,1.84,.085))
        t.kiris("meşe", (s*1.34,-2.38,1.04), (s*1.07,-2.55,2.26), .085)
        for y in (-1.93,-1.45,-.55,-.16,.76,1.48):
            t.kiris("ceviz", (s*1.46,y,.28), (s*1.55,y,1.38), .057)
        for y in (-1.93,-1.45,-.55,-.16):
            t.ip((s*1.54,y,1.28), (s*.085,-.38,7.27), .025)
        t.ip((s*2.55,.21,2.11), (s*1.39,1.6,1.28))
        t.ip((s*2.38,.02,6.85), (0,-.38,7.84))
    for i in range(7):
        a = (i+1)*.097
        t.ip(((1-a)*1.54+.085*a,-1.45+a*1.07,1.28+a*5.99),
             ((1-a)*1.54+.085*a,-.55+a*.17,1.28+a*5.99),.022,"urgan")
    for y in (1.15,1.83):
        varil(t, -.88,y,1.02)
    for x in (.32,1.05):
        sandik(t, x,-1.68,1.02)
    sandik(t, .8,1.31,1.02)
    t.kiris("meşe", (0,-.38,1.0), (0,-.38,8.93), .15, 9, .064)
    for z in (1.14,1.39,6.8,7.16,7.72,8.98):
        t.kiris("pirinç", (0,-.38,z-.1), (0,-.38,z), .172 if z<2 else .094, 8)
    t.kiris("ceviz", (0,-.38,7.22), (0,-.38,7.66), .31, 9, .5)
    t.kiris("bal", (0,-.38,7.64), (0,-.38,7.73), .53, 9)
    bayrak(t,(0,-.38,8.9),"kızıl",2.07)
    # Geniş kare yelkenin ortası bombe yapar, alt kenarı kavislidir.
    def bez(u, v, d=0.):
        return (u*(2.55-.18*v), .02+.19*v+(.78-.42*u*u)*sin(pi*v)+d,
                6.80-4.69*v+.36*v*(1-u*u))
    seren(t, (-2.81,.02,6.84), (2.81,.02,6.84), .091)
    us = [-1,-.91,-.86,-.67,-.5,-.25,0,.25,.5,.67,.86,.91,1]
    vs = [0,.062,.09,.25,.44,.63,.79,.88,.91,1]
    for i,(u,w) in enumerate(zip(us,us[1:])):
        for j,(v,q) in enumerate(zip(vs,vs[1:])):
            c = ("çini" if i in (0,11) or j in (0,8) else
                 "pirinç" if i in (1,10) or j in (1,7) else
                 ("ipek" if i%2 else "fildişi"))
            t.bez(c, bez(u,v), bez(w,v), bez(w,q), bez(u,q))
    arma(t,lambda x,y,d: bez(x/2.45,.48-y/4.55,.045*d),1.59,"çini","deniz")
    # Baş bodoslama, cıvadra ve üçgen flok.
    t.kiris("ceviz", (0,4.36,.02), (0,4.8,2.35), .125, 6)
    seren(t,(0,3.39,1.43),(0,5.92,2.75),.088)
    t.ip((0,5.88,2.72),(0,-.38,7.9),.03)
    t.ip((0,-4.08,3.19),(0,-.38,8.05),.028)
    def kenar(v):
        return (.08,5.51-3.75*v,2.88+3.06*v)
    for i in range(6):
        a,b = i/6,(i+1)/6
        t.bez("çini" if i==0 else ("keten" if i%2 else "ipek"),
              kenar(a),kenar(b),(.42,2.13,2.51))
    return t


def kadirga():
    t = Tersane()
    posta = [(-5.22,.12,1.02),(-4.68,.72,.41),(-3.52,1.03,.12),(-2.5,1.18,0),
             (-1.1,1.21,0),(1.17,1.21,0),(2.6,1.11,.02),(3.58,.92,.11),
             (4.59,.56,.36),(5.37,.08,.88)]
    tekne(t, posta, "bordo", .78)
    # Gaga mahmuz ve uzayan kıç postası.
    t.kiris("ceviz",(0,4.27,.39),(0,6.18,.61),.24,6,.102)
    t.kiris("pirinç",(0,5.88,.58),(0,6.83,.64),.19,6,.015)
    seren(t,(0,4.75,.34),(0,5.66,2.18),.13)
    t.kiris("meşe",(0,-4.66,.04),(0,-5.68,2.42),.22,7,.13)
    seren(t,(0,-5.68,2.42),(0,-5.36,2.96),.129)
    fener(t,0,-5.36,2.94)
    # Kürekler ve bordaya asılmış kalkanlar.
    for j in range(7):
        y = -2.04+.707*j
        t.kutu("sedir",(0,y,.98),(2.22,.235,.135))
        for s in IKI:
            a = np.array([s*.66,y+.3,1.31])
            b = np.array([s*2.09,y-.8,.34])
            c = b+.4*(b-a)
            t.kiris("bal",a,b,.04,5)
            t.kiris("pirinç",b-.06*(b-a),b,.061,5)
            q = np.array([.065*s,.106,0.])
            orta = .5*(b+c)
            t.yuz("meşe",b-.27*q,orta-.81*q,orta+.81*q,b+.27*q)
            t.yuz("kızıl",orta-.81*q,c-q,c+q,orta+.81*q)
            p = np.array([s*(1.197 if j<6 else 1.148),y+.285,.92])
            for d,r,boya in [(0,.298,"pirinç"),(.04,.254,"kızıl" if j%2 else "demir"),
                             (.08,.114,"altın")]:
                t.kiris(boya,p+s*d*X,p+s*(d+.043)*X,r,10 if d==0 else 8,
                        .045 if d>.06 else r,kapak=True)
    # Önde yükseltilmiş korkuluk, kıçta kemerli tente.
    for s in IKI:
        t.ip((s*.9,3.6,1.17),(s*.9,3.6,1.72),.06,"ceviz")
        t.kiris("bal",(s*.9,3.6,1.72),(0,5.44,1.88),.059,5)
        t.kiris("bal",(s*.9,3.6,1.72),(s*1.06,2.67,1.12),.059,5)
        for y in (-4.41,-2.94):
            t.kiris("pirinç",(s*.8,y,1.),(s*.8,y,2.41),.054,5)
        t.kiris("ceviz",(s*.81,-4.55,2.37),(s*.81,-2.82,2.37),.055,5)
        # Latin yelkeni sancakta. Çarmıhı diğer yandan direğe, sancak
        # gergilerini alt köşeye ve serenin kıç ucuna bağla.
        if s < 0:
            t.ip((-1.15,-2.46,1.03),(0,.19,6.09),.027)
            t.ip((-1.15,-1.65,1.07),(0,.19,6.09))
        else:
            t.ip((1.12,-2.65,1.03),(.18,-3.48,8.32),.027)
            t.ip((1.15,-1.65,1.07),(.18,-2.50,2.04))
        t.ip((s*.82,-4.4,2.39),(0,-5.59,2.62))
    for i in range(8):
        x = -1+.25*i
        c = "fildişi" if i%2 else "kızıl"
        def ortu(x,y):
            return (x,y,2.38+.36*(1-x*x))
        t.yuz(c,ortu(x,-4.6),ortu(x+.25,-4.6),ortu(x+.25,-2.74),ortu(x,-2.74))
        for y in (-2.74,-4.6):
            t.yuz(c, ortu(x,y),ortu(x+.25,y),np.subtract(ortu(x+.125,y),(0,0,.23)))
    # Eğik seren ve üçgen Latin yelkeni. Gergi halatları köşelere bağlı.
    t.kiris("ceviz",(0,.19,.72),(0,.19,6.75),.136,8,.064)
    for z in (1.35,1.51,5.3,6.71):
        t.kiris("pirinç",(0,.19,z),(0,.19,z+.085),.145 if z<2 else .10,7)
    seren(t,(.18,4.54,1.94),(.18,-3.48,8.32),.087)
    t.ip((0,5.55,2.04),(0,.19,6.59),.023)
    t.ip((0,-5.6,2.55),(.18,-3.47,8.30),.026)
    t.ip((.20,-2.50,2.04),(-.86,-2.72,1.13),.026)
    t.ip((.20,-2.50,2.04),(.86,-2.72,1.13),.026)
    t.ip((.18,4.54,1.94),(0,4.69,1.22),.026)
    bayrak(t,(.18,-3.48,8.34),"deniz",1.87)
    def bez(u,v,d=0.):
        return (.18+18*u*v*(1-u-v)+d, -2.5+6.79*u-.54*v, 2.04+.029*u+5.86*v)
    n = 18
    for j in range(n):
        for i in range(n-j):
            k = n-i-j
            u,v,w,q = i/n,j/n,(i+1)/n,(j+1)/n
            c = ("altın" if min(i,j)==0 else "fildişi" if min(i,j)==1 else
                 ("kızıl" if i%3 else "nar"))
            t.bez("altın" if k==1 else "fildişi" if k==2 else c,
                  bez(u,v),bez(w,v),bez(u,q))
            if k>1:
                t.bez("altın" if k==2 else "fildişi" if k==3 else c,
                      bez(w,v),bez(w,q),bez(u,q))
    arma(t,lambda x,y,d: bez(.318+x/6.79+y*.0136,.309+y/5.86,.026*d),
         1.36,"ipek","altın")
    return t


if __name__ == "__main__":
    hedef = Path(sys.argv[1])
    hedef.mkdir(parents=True, exist_ok=True)
    yelkenli().yaz("YukYelkenlisi", hedef/"yelkenli.glb")
    kadirga().yaz("Kadirga", hedef/"kadirga.glb")
