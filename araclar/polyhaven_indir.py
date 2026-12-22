#!/usr/bin/env python3
"""Faz 2: Poly Haven'dan (CC0) 1K doku ve model indirir, StandardMaterial3D (.tres) yazar.
Kullanım: python3 araclar/polyhaven_indir.py [--liste]   (--liste: yalnız seçilenleri gösterir)
Yalnız JPG/PNG iner; EXR ve 1K üstü asla. Var olan dosya yeniden inmez."""
import json, os, sys, urllib.request, urllib.parse

API = os.environ.get("PH_API", "https://api.polyhaven.com")
KOK = os.environ.get("PH_KOK", os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
UA = {"User-Agent": "ortacag-game-tool/1.0"}
AZAMI_UCGEN = 12000

# ad: ([tercih edilen kimlikler], [aranacak kelimeler], uv ölçeği, metalik, pürüz dokusu gerekli mi)
DOKULAR = {
    "tas_duvar": (["medieval_blocks_02", "medieval_blocks_03", "castle_brick_07"], ["medieval", "wall"], 0.4, 0.0, False),
    "siva_duvar": (["worn_plaster_wall", "white_plaster_rough_01"], ["plaster", "wall"], 0.4, 0.0, False),
    "ahsap_kalas": (["weathered_planks", "brown_planks_03", "old_planks_02"], ["wood", "planks"], 0.5, 0.0, False),
    "kiremit": (["clay_roof_tiles_02", "roof_tiles_14", "roof_09"], ["roof", "tiles"], 0.5, 0.0, False),
    "saman": (["thatch_roof_angled", "reed_roof_03"], ["thatch"], 0.5, 0.0, False),
    "camur": (["brown_mud_02", "brown_mud_03", "brown_mud"], ["mud"], 0.25, 0.0, True),
    "cimen": (["leafy_grass", "aerial_grass_rock"], ["grass"], 0.25, 0.0, False),
    "parke": (["cobblestone_floor_04", "cobblestone_floor_08"], ["cobblestone"], 0.35, 0.0, True),
    "arena_kumu": (["coast_sand_01", "sandy_gravel_02"], ["sand"], 0.25, 0.0, False),
    "demir": (["metal_plate", "rusty_metal_02"], ["metal", "plate"], 1.0, 0.9, True),
    "deri": (["brown_leather", "leather_red_02"], ["leather"], 1.0, 0.0, True),
    "keten": (["rough_linen", "hessian_230"], ["fabric"], 1.0, 0.0, False),
}
MODELLER = {
    "varil": (["wine_barrel_01", "Barrel_01"], ["barrel", "wood"]),
    "sandik": (["wooden_crate_01", "wooden_crate_02"], ["crate", "wood"]),
    "kaya": (["rock_07", "rock_09"], ["rock"]),
    "fener": (["wooden_lantern_01", "Lantern_01"], ["lantern"]),
    "cit": ([], ["fence", "wood"]),
}

def al(yol):
    with urllib.request.urlopen(urllib.request.Request(yol, headers=UA), timeout=60) as r:
        return r.read()

def js(yol):
    return json.loads(al(API + yol))

def indir(url, hedef):
    if os.path.exists(hedef):
        return
    if hedef.lower().endswith((".exr", ".hdr")) or "/2k/" in url or "/4k/" in url or "/8k/" in url:
        raise ValueError("izin verilmeyen dosya: " + url)
    os.makedirs(os.path.dirname(hedef), exist_ok=True)
    veri = al(url)
    with open(hedef + ".yarim", "wb") as f:
        f.write(veri)
    os.replace(hedef + ".yarim", hedef)

def adaylar(hepsi, tercih, kelime):
    l = [t for t in tercih if t in hepsi]
    def uygun(k):
        a = hepsi[k]
        m = " ".join([k, a.get("name", "")] + a.get("tags", []) + a.get("categories", [])).lower()
        return all(w in m for w in kelime)
    diger = sorted((k for k in hepsi if k not in l and uygun(k)), key=lambda k: -hepsi[k].get("download_count", 0))
    return l + diger

def harita(d, adlar):
    for a in adlar:
        for b in ("jpg", "png"):
            u = d.get(a, {}).get("1k", {}).get(b, {}).get("url")
            if u:
                return u
    return None

def tres(ad, yollar, olcek, metal):
    sira = [(k, yollar[k]) for k in ("diff", "nor_gl", "rough") if k in yollar]
    s = '[gd_resource type="StandardMaterial3D" load_steps=%d format=3]\n\n' % (len(sira) + 1)
    for k, y in sira:
        s += '[ext_resource type="Texture2D" path="res://%s" id="%s"]\n' % (y, k)
    s += '\n[resource]\nresource_name = "%s"\nalbedo_texture = ExtResource("diff")\nmetallic = %s\nroughness = %s\n' % (ad, metal, 1.0 if "rough" in yollar else (0.45 if metal else 0.92))
    if "rough" in yollar:
        s += 'roughness_texture = ExtResource("rough")\n'
    s += 'normal_enabled = true\nnormal_texture = ExtResource("nor_gl")\nuv1_scale = Vector3(%s, %s, %s)\nuv1_triplanar = true\n' % (olcek, olcek, olcek)
    if not metal and ad not in ("deri", "keten"):
        s += 'uv1_world_triplanar = true\n'
    os.makedirs(os.path.join(KOK, "materyaller"), exist_ok=True)
    with open(os.path.join(KOK, "materyaller", ad + ".tres"), "w") as f:
        f.write(s)

def main():
    yalniz_liste = "--liste" in sys.argv
    kaynak, eksik = [], []
    hepsi = js("/assets?t=textures")
    for ad, (tercih, kelime, olcek, metal, puruz) in DOKULAR.items():
        for kimlik in adaylar(hepsi, tercih, kelime)[:8]:
            d = js("/files/" + urllib.parse.quote(kimlik))
            u = {"diff": harita(d, ["Diffuse", "diffuse", "Color"]), "nor_gl": harita(d, ["nor_gl"])}
            if not all(u.values()):
                continue
            if puruz:
                u["rough"] = harita(d, ["Rough", "rough"])
                if not u["rough"]:
                    del u["rough"]
            yollar = {k: "dokular/cevre/%s/%s_%s%s" % (ad, ad, k, os.path.splitext(v)[1]) for k, v in u.items()}
            if not yalniz_liste:
                for k in u:
                    indir(u[k], os.path.join(KOK, yollar[k]))
                tres(ad, yollar, olcek, metal)
            kaynak.append((ad, kimlik)); break
        else:
            eksik.append(ad)
    hepsi = js("/assets?t=models")
    for ad, (tercih, kelime) in MODELLER.items():
        for kimlik in adaylar(hepsi, tercih, kelime)[:12]:
            if (hepsi[kimlik].get("polycount") or 0) > AZAMI_UCGEN:
                continue
            g = js("/files/" + urllib.parse.quote(kimlik)).get("gltf", {}).get("1k", {}).get("gltf")
            if not g or any(p.lower().endswith((".exr", ".hdr")) for p in g.get("include", {})):
                continue
            taban = os.path.realpath(os.path.join(KOK, "modeller/cevre", ad))
            hedefler = [(v["url"], os.path.realpath(os.path.join(taban, p))) for p, v in g.get("include", {}).items()]
            if any(not h.startswith(taban + os.sep) for _, h in hedefler):
                continue
            if not yalniz_liste:
                for u, h in hedefler:
                    indir(u, h)
                indir(g["url"], os.path.join(taban, ad + ".gltf"))
            kaynak.append((ad, kimlik)); break
        else:
            eksik.append(ad)
    for ad, k in kaynak:
        print("%-12s https://polyhaven.com/a/%s" % (ad, k))
    if not yalniz_liste:
        with open(os.path.join(KOK, "dokular/cevre/KAYNAK.md"), "w") as f:
            f.write("# Kaynak\n\nPoly Haven, CC0.\n\n" + "".join("- %s: https://polyhaven.com/a/%s\n" % x for x in kaynak))
    if eksik:
        print("BULUNAMADI:", ", ".join(eksik)); return 1
    return 0

if __name__ == "__main__":
    sys.exit(main())
