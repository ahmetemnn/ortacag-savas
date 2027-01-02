"""Özgün düşük poligonlu modeller için Bob GLB çıkışı. Z yukarı, +Y kuzey."""
from collections import defaultdict
from math import cos, sin, tau
import struct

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


class Model:
    palet = PALET

    def __init__(self):
        self.grup = defaultdict(list)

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

    def yaz(self, ad, hedef):
        # Sadece düz renkli geometri ver. Bob bütün parçaların indislerini,
        # UV'lerini, renk ve pürüzlülük atlaslarını tek yüzeyde birleştirir.
        doc = {"asset": {"version": "2.0", "generator": "Uc Kita / Bob glb_atlas"},
               "nodes": [], "meshes": [], "accessors": [], "bufferViews": [],
               "materials": [], "buffers": [{"byteLength": 0}], "scene": 0,
               "scenes": [{"name": ad, "nodes": list(range(len(self.grup)))}]}
        veri = bytearray()
        for i, (boya, yuzler) in enumerate(self.grup.items()):
            renk = [linear(c/255) for c in bytes.fromhex(self.palet[boya])]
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
