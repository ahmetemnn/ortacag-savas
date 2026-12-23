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
# ceviri/: oyun yalnız derlenmiş assets/ceviri_en.json'u okur; *_1.png: malzemelerin kullanmadığı parlaklık haritaları
haric = ["NOTLAR.md", "README.md", "araclar/*", "ceviri/*", "modeller/cevre/*.gltf", "assets/karakterler/paladin_1.png", "assets/karakterler/knight_1.png"]
WEB = ["assets/ses/muzik_*"]  # web'de müzik ayrı paketten, oyun açıldıktan sonra iner (araclar/muzik_paketi.gd)
for f in sorted(glob.glob("assets/animasyon/*/*.fbx")):
    if f not in kullanilan:
        haric.append(f)
eksik = [k for k in kullanilan if not os.path.exists(k)]
assert not eksik, eksik
s = open("export_presets.cfg", encoding="utf-8").read()
def yaz(m):
    web = 'platform="Web"' in s[s.rindex("[preset.", 0, m.start()):m.start()]
    return 'exclude_filter="%s"' % ", ".join(haric + (WEB if web else []))
s = re.sub(r'^exclude_filter=".*"$', yaz, s, flags=re.M)
open("export_presets.cfg", "w", encoding="utf-8").write(s)
print(len(kullanilan), "animasyon kullanılıyor,", len(haric), "kalıp hariç")
