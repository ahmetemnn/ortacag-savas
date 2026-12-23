#!/usr/bin/env python3
"""Web sürümünü derler, motoru, oyunu ve müziği gzip'li 3 MB'lık parçalara böler ve ortacag-savas-oyna deposunun çalışma kopyasına yazar.
Kullanım: python3 araclar/web_yayinla.py <godot> <hedef klasör>
Yalnız dosyaları hazırlar; commit ve push ayrıca yapılır. Hedefte yayındaki son sürümün parçaları da
kalır ki sayfayı o sırada açmış oyuncunun indirmesi yarım kalmasın."""
import gzip, hashlib, json, os, re, shutil, subprocess, sys, tempfile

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
s = s[:bas] + "oyunuYukle().then(() => {" + s[son + len("}).then(() => {"):]
degis("const GODOT_THREADS_ENABLED", "const PARCALAR = %s;\nconst GODOT_THREADS_ENABLED")
degis('<progress id="status-progress"></progress>', '<div id="yukleme"><div id="yukleme-ad">ORTAÇAĞ SAVAŞ</div><div id="yukleme-yol"><div id="yukleme-dolu"></div></div><div id="yukleme-yazi"></div><div id="yukleme-ipucu"></div></div>\n\t\t\t<progress id="status-progress" hidden></progress>')
degis("\t\t</style>", open(os.path.join(KOK, "araclar/web/yukle.css"), encoding="utf-8").read() + "\t\t</style>")
degis("statusProgress.style.display = mode === 'progress' ? 'block' : 'none';", "document.getElementById('yukleme').style.display = mode === 'progress' ? 'block' : 'none';")
yukle = open(os.path.join(KOK, "araclar/web/yukle.js"), encoding="utf-8").read()
ekran = open(os.path.join(KOK, "araclar/web/ekran.js"), encoding="utf-8").read()
degis("(function () {\n\tconst statusOverlay", yukle.split("if (typeof module")[0] + ekran + "\n(function () {\n\tconst statusOverlay")

# Müzik ana pakette değildir; küçük bir ek paket olarak oyun açıldıktan sonra iner
muzik = os.path.join(gecici, "muzik.pck")
subprocess.run([godot, "--headless", "--path", KOK, "-s", "araclar/muzik_paketi.gd", "--", muzik], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=120)
assert b"assets/ses/muzik_" not in paket, "müzik ana pakette kalmış (filtre_guncelle.py)"

def parcala(ad, veri):
    """gzip'ler (başlık zamansız: aynı içerik aynı ad), içerik özetiyle adlandırıp parçalar."""
    g = gzip.compress(veri, 9, mtime=0)
    ad = "%s-%s" % (ad, hashlib.sha256(g).hexdigest()[:8])
    n = -(-len(g) // BOY)
    for i in range(n):
        yol = os.path.join(hedef, "%s-%02d" % (ad, i))
        if not os.path.exists(yol):
            open(yol, "wb").write(g[i * BOY:(i + 1) * BOY])
    return {"ad": ad, "adet": n, "gz": len(g), "boy": len(veri), "parca": BOY}

# Yayındaki sürümün dosyaları kalır, daha eskiler ve kullanılmayanlar silinir
# "Yayındaki" son commit'tir: betik yayımlanmadan yeniden çalışırsa ara deneme yayın sayılmaz
def git(*a):
    return subprocess.run(["git", *a], cwd=hedef, capture_output=True, text=True)
eski = git("show", "HEAD:./index.html").stdout if os.path.exists(os.path.join(hedef, ".git")) else ""
if not eski and os.path.exists(os.path.join(hedef, "index.html")):
    eski = open(os.path.join(hedef, "index.html"), encoding="utf-8").read()
eski_adlar = set(re.findall(r"game-[0-9a-f]{7}|(?:motor|oyun|muzik)-[0-9a-f]{8}", eski))
liste = {"motor": parcala("motor", open(os.path.join(gecici, "index.wasm"), "rb").read()), "oyun": parcala("oyun", paket), "muzik": parcala("muzik", open(muzik, "rb").read())}
for f in git("ls-files", "--deleted").stdout.split("\n"):  # önceki denemenin sildiği yayın dosyaları
    if f and f != "index.pck" and (f == "index.wasm" or f.rsplit("-", 1)[0] in eski_adlar):
        git("checkout", "-q", "HEAD", "--", f)
yeni_adlar = {p["ad"] for p in liste.values()}
for f in sorted(os.listdir(hedef)):
    m = re.fullmatch(r"((?:game|motor|oyun|muzik)-[0-9a-f]+)-\d\d", f)
    if f == "index.pck" or (m and m.group(1) not in eski_adlar | yeni_adlar):
        os.remove(os.path.join(hedef, f))
if "PARCALAR" in eski and os.path.exists(os.path.join(hedef, "index.wasm")):
    os.remove(os.path.join(hedef, "index.wasm"))  # yalnız 1.4.0 ve öncesinin sayfası ister
s = s.replace("const PARCALAR = %s;", "const PARCALAR = %s;" % json.dumps(liste))
s = re.sub(r'"fileSizes":\{[^}]*\}', '"fileSizes":{}', s)
for f in os.listdir(gecici):
    if f not in ("index.pck", "index.html", "index.wasm", "muzik.pck"):
        shutil.copy(os.path.join(gecici, f), hedef)
open(os.path.join(hedef, "index.html"), "w", encoding="utf-8").write(s)
shutil.rmtree(gecici)
shutil.copy(os.path.join(KOK, "araclar/web/README.md"), hedef)
mb = lambda n: "%.1f MB" % (n / 1e6)
print("hazır: %s (%s), oyun %s → %s, motor %s, müzik %s; açılışta inen %s" % (surum, kimlik, mb(len(paket)), mb(liste["oyun"]["gz"]), mb(liste["motor"]["gz"]), mb(liste["muzik"]["gz"]), mb(liste["oyun"]["gz"] + liste["motor"]["gz"])))
