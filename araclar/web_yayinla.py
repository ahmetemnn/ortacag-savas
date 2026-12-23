#!/usr/bin/env python3
"""Web sürümünü derler, 3 MB'lık parçalara böler ve ortacag-savas-oyna deposunun çalışma kopyasına yazar.
Kullanım: python3 araclar/web_yayinla.py <godot> <hedef klasör>
Yalnız dosyaları hazırlar; commit ve push ayrıca yapılır. Hedefte yayındaki son sürümün parçaları da
kalır ki sayfayı o sırada açmış oyuncunun indirmesi yarım kalmasın."""
import glob, os, re, shutil, subprocess, sys, tempfile

BOY = 3000000
KOK = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
godot, hedef = sys.argv[1], os.path.abspath(sys.argv[2])
surum = re.search(r'SURUM := "([\d.]+)"', open(os.path.join(KOK, "kod/oyun/ana.gd"), encoding="utf-8").read()).group(1)
kimlik = subprocess.check_output(["git", "rev-parse", "--short=7", "HEAD"], cwd=KOK, text=True).strip()
subprocess.run([sys.executable, os.path.join(KOK, "araclar/filtre_guncelle.py")], check=True)  # yeni animasyonlar pakete girsin
gecici = tempfile.mkdtemp()
subprocess.run([godot, "--headless", "--path", KOK, "--export-release", "Web", os.path.join(gecici, "index.html")], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=900)
paket = open(os.path.join(gecici, "index.pck"), "rb").read()
assert len(paket) > 10_000_000, "paket beklenenden küçük"

s = open(os.path.join(gecici, "index.html"), encoding="utf-8").read()
def degis(eski, yeni):
    global s
    assert s.count(eski) == 1, eski
    s = s.replace(eski, yeni)
degis('<html lang="en">', '<html lang="tr">')
degis(r"'Error\nThe following features required to run Godot projects on the Web are missing:\n'", r"'Bu tarayıcı oyunu açamıyor. Güncel Safari ya da Chrome ile dene. Eksik olan:\n'")
degis('src="index.js"', 'src="index.js?v=%s-%s"' % (surum, kimlik))
degis('"args":[]', '"args":["--main-pack","index.pck"]')
bas = s.index("engine.startGame({")
son = s.index("}).then(() => {", bas)
s = s[:bas] + """async function loadPack() {
			const pack = new Uint8Array(GODOT_CONFIG.fileSizes['index.pck']);
			const size = %d;
			let next = 0, loaded = 0;
			async function worker() {
				while (next * size < pack.length) {
					const n = next++;
					const path = 'game-%s-' + String(n).padStart(2, '0');
					const response = await fetch(path);
					if (!response.ok) throw new Error('Oyun indirilemedi. Sayfayı yenile.');
					const part = new Uint8Array(await response.arrayBuffer());
					if (part.length !== Math.min(size, pack.length - n * size)) throw new Error('Eksik indirme. Sayfayı yenile.');
					pack.set(part, n * size);
					loaded += part.length;
					statusProgress.max = pack.length;
					statusProgress.value = loaded;
				}
			}
			await Promise.all([worker(), worker(), worker()]);
			return engine.preloadFile(pack.buffer, 'index.pck');
		}
		Promise.all([engine.init('index'), loadPack()]).then(() => engine.start()).then(() => {""" % (BOY, kimlik) + s[son + len("}).then(() => {"):]

eski = ""
if os.path.exists(os.path.join(hedef, "index.html")):
    m = re.search(r"game-([0-9a-f]{7})-", open(os.path.join(hedef, "index.html"), encoding="utf-8").read())
    eski = m.group(1) if m else ""
for f in glob.glob(os.path.join(hedef, "game-*")):
    if not os.path.basename(f).startswith("game-%s-" % eski) or not eski:
        os.remove(f)
for f in os.listdir(gecici):
    if f not in ("index.pck", "index.html"):
        shutil.copy(os.path.join(gecici, f), hedef)
for i in range(0, len(paket), BOY):
    open(os.path.join(hedef, "game-%s-%02d" % (kimlik, i // BOY)), "wb").write(paket[i:i + BOY])
open(os.path.join(hedef, "index.html"), "w", encoding="utf-8").write(s)
shutil.rmtree(gecici)
print("hazır: %s (%s), paket %.1f MB, %d parça, önceki %s" % (surum, kimlik, len(paket) / 1e6, -(-len(paket) // BOY), eski or "yok"))
