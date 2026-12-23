#!/usr/bin/env python3
"""Koddaki görünür Türkçe metinleri toplar: ceviri/kaynak.json (sıralı liste, dosya bilgisiyle).
Kullanım: python3 araclar/metin_cikar.py [--eksik]   --eksik: ceviri/en.json'da karşılığı olmayanları yazar."""
import glob, json, os, re, sys
KOK = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
TR = re.compile(r"[çğıöşüÇĞİÖŞÜâîû]")

ATLA = {"anim_db.gd", "dunya_katalogu.gd", "tani.gd", "ceviri.gd"}  # animasyon ve yer adları, tanı raporu çevrilmez
YER = re.compile(r"%[-+0]*\d*(?:\.\d+)?([sdf])|\{(\w+)\}|%%")

def duz(m):
    """Yer tutucuları {1}, {2}… biçimine getirir. Döner: (düz metin, tür dizisi: s yazı, d sayı)."""
    t = []
    def f(x):
        if x.group(0) == "%%":
            return "%"
        t.append("d" if x.group(1) in ("d", "f") else "s")
        return "{%d}" % len(t)
    return YER.sub(f, m), "".join(t)

def dizgeler(yol):
    s = open(yol, encoding="utf-8").read()
    i, n, satir = 0, len(s), 1
    while i < n:
        c = s[i]
        if c == "\n":
            satir += 1; i += 1
        elif c == "#":
            while i < n and s[i] != "\n": i += 1
        elif c in "\"'":
            uc = s[i:i + 3] == c * 3
            son = c * 3 if uc else c
            j = i + len(son); b = []
            while s[j:j + len(son)] != son:
                if s[j] == "\\":
                    b.append({"n": "\n", "t": "\t"}.get(s[j + 1], s[j + 1])); j += 2
                else:
                    b.append(s[j]); j += 1
            onceki = s[max(0, i - 60):i]
            sonra = s[j + len(son):j + len(son) + 3]
            yield satir, "".join(b), onceki, sonra
            satir += "".join(b).count("\n") if uc else 0
            i = j + len(son)
        else:
            i += 1

def gorunur(m, onceki, sonra):
    if not re.search(r"[A-Za-zçğıöşüÇĞİÖŞÜ]{2}", re.sub(r"%[-+0-9.]*[sdf]|\{\w*\}", "", m)):
        return False
    if re.search(r"res://|user://|\.gd|\.tscn|\.png|^--|^#|function\(|=>|^[a-z]+/[a-z]|navigator|shader_type|<\w+", m):
        return False
    if re.search(r"(print|printerr|get_meta|set_meta|has_meta|load|get_node|find_child|\.name = |has_section_key|set_shader_parameter|&|\$)\(?$", onceki.rstrip()):
        return False
    if re.search(r"Ceviri\.sec\(.*, $", onceki):
        return False  # yere özel İngilizcesi kodda verilmiş
    if TR.search(m) or " " in m.strip():
        return True
    # tek ASCII sözcük: büyük harfle başlayan görünür sayılır (Kale, Pazar); küçük harfli olan kimliktir
    if re.match(r"^[A-Z]{4,}$", m):
        return True
    return bool(re.match(r"^[A-Z][a-z]+", m)) and not re.match(r"^\w+[A-Z]", m[1:])

def topla():
    d = {}
    for yol in sorted(glob.glob(os.path.join(KOK, "kod/**/*.gd"), recursive=True)):
        if os.path.basename(yol) in ATLA:
            continue
        for satir, m, o, a in dizgeler(yol):
            if gorunur(m, o, a):
                k, t = duz(m)
                if k not in d:
                    d[k] = [t, "%s:%d" % (os.path.relpath(yol, KOK), satir)]
    return d

def oku(ad):
    p = os.path.join(KOK, "ceviri", ad)
    return json.load(open(p, encoding="utf-8")) if os.path.exists(p) else {}

if __name__ == "__main__":
    d = topla()
    en = oku("en.json")
    ek = oku("en_ek.json")  # koddaki dizgelerden çıkmayan kısa sözcükler ve birleşik kalıplar
    eksik = [k for k in d if k not in en]
    if "--eksik" in sys.argv:
        for k in eksik: print(d[k][1], json.dumps(k, ensure_ascii=False))
    if "--derle" in sys.argv:  # oyunun okuduğu tek dosya: [kaynak, çeviri, türler]
        cik = [[k, en[k], d[k][0]] for k in d if k in en and en[k] != k]
        cik += [[k, v, "s" * len(re.findall(r"\{\d+\}", k))] for k, v in ek.items() if k != v]
        json.dump(cik, open(os.path.join(KOK, "assets/ceviri_en.json"), "w", encoding="utf-8"), ensure_ascii=False, separators=(",", ":"))
        for k in d:
            if k in en:
                a, b = sorted(re.findall(r"\{\d+\}", k)), sorted(set(re.findall(r"\{\d+\}", en[k])))
                if sorted(set(a)) != b: print("YER TUTUCU", json.dumps(k, ensure_ascii=False), "->", en[k])
                if k.count("\n") != en[k].count("\n"): print("SATIR", json.dumps(k, ensure_ascii=False))
                if re.search(r"[ğışİĞŞ]", en[k]) and en[k] != k and "Türkçe" not in k: print("TÜRKÇE HARF", json.dumps(en[k], ensure_ascii=False))
    print("%d metin, %d karakter, çevrilmemiş %d, artık kullanılmayan %d" % (len(d), sum(map(len, d)), len(eksik), len([m for m in en if m not in d])))
    sys.exit(1 if eksik else 0)
