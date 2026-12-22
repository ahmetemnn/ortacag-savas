#!/usr/bin/env python3
"""export_presets.cfg içindeki exclude_filter'ı günceller: kod/anim_db.gd'de
kullanılmayan animasyon dosyaları paketlere girmesin (web indirme boyutu için).
anim_db.gd'ye yeni animasyon eklendiğinde bunu çalıştır."""
import glob, os, re
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
db = open("kod/anim_db.gd", encoding="utf-8").read()
kalip = dict(re.findall(r'const (\w+) := "res://([^"]+)"', db))
kullanilan = {kalip[k] % ad for k, ad in re.findall(r'\[(\w+) % "([^"]+)"', db)}
kullanilan |= set(re.findall(r'"res://(assets/animasyon/[^"%]+\.fbx)"', db))  # tam yolla yazılanlar
# Eşyaların ağır özgün modelleri: oyun <ad>_hafif.res kullanır (dokular ortak, pakette kalır)
haric = ["NOTLAR.md", "README.md", "araclar/*", "modeller/cevre/*.gltf"]
for f in sorted(glob.glob("assets/animasyon/*/*.fbx")):
    if f not in kullanilan:
        haric.append(f)
eksik = [k for k in kullanilan if not os.path.exists(k)]
assert not eksik, eksik
s = open("export_presets.cfg", encoding="utf-8").read()
s = re.sub(r'^exclude_filter=".*"$', 'exclude_filter="%s"' % ", ".join(haric), s, flags=re.M)
open("export_presets.cfg", "w", encoding="utf-8").write(s)
print(len(kullanilan), "animasyon kullanılıyor,", len(haric), "kalıp hariç")
