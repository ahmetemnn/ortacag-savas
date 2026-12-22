#!/usr/bin/env python3
"""İndirilen çevre dokularını paket ve GPU bütçesine indirir: zemin/duvar renk 1K, normal ve pürüz 512, eşya 512.
Tekrar çalıştırmak güvenlidir (küçük dosyaya dokunmaz)."""
import glob, os
from PIL import Image
os.chdir(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
once = son = 0
for p in sorted(glob.glob("dokular/cevre/*/*.jpg") + glob.glob("modeller/cevre/*/textures/*.jpg")):
    en = 1024 if p.endswith("_diff.jpg") and p.split("/")[-2] not in ("demir", "deri", "keten") else 512
    once += os.path.getsize(p)
    with Image.open(p) as im:
        if im.size != (en, en):
            im = im.convert("RGB").resize((en, en), Image.LANCZOS)
            im.save(p, quality=88, optimize=True)
        elif os.path.getsize(p) > 600_000:
            im.convert("RGB").save(p, quality=82, optimize=True)
    son += os.path.getsize(p)
# Saman dokusunun üst şeridi mahya: kesilir, kalan aynalanarak kesintisiz yapılır (normalde aynalı yarının yeşili çevrilir)
def aynala(p, normal):
    with Image.open(p) as im:
        im = im.convert("RGB"); en = im.width
        ust = im.crop((0, 0, en, 4)).resize((1, 1)).getpixel((0, 0)); alt = im.crop((0, en - 4, en, en)).resize((1, 1)).getpixel((0, 0))
        if max(abs(ust[i] - alt[i]) for i in ((0, 2) if normal else (0, 1, 2))) < 4:
            return
        y = im.crop((0, int(en * 0.2), en, int(en * 0.95))).resize((en, en // 2), Image.LANCZOS)
        a = y.transpose(Image.FLIP_TOP_BOTTOM)
        if normal:
            r, g, b = a.split(); a = Image.merge("RGB", (r, g.point(lambda v: 255 - v), b))
        s = Image.new("RGB", (en, en)); s.paste(y, (0, 0)); s.paste(a, (0, en // 2)); s.save(p, quality=88, optimize=True)
aynala("dokular/cevre/saman/saman_diff.jpg", False)
aynala("dokular/cevre/saman/saman_nor_gl.jpg", True)
print("%.1f MB -> %.1f MB" % (once / 1e6, son / 1e6))
