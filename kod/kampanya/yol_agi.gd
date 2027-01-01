extends RefCounted
## Üç Kıta'da yol zemini, hız ve yol üstü durakları aynı güzergâhlardan türer.
## Yol dokusu atlas değişince bırakılır. Kayda yalnız günlük çalışma hakkı girer.
var doku: ImageTexture
var boy := Vector2i.ZERO
var iz := PackedByteArray()
var duraklar: Array[Dictionary] = []
var ana_yol := 0
var patika := 0
var _imza := 0
var _merkez := Vector2.ZERO
const AD := {"han": "Yol hanı", "ciftlik": "Tahıl çiftliği", "ocak": "Demir ocağı"}

func kur() -> void:
	var k := Kampanya
	if k.olcek == 1.0:
		return
	var imza := hash(k.yerlesimler.map(func(y): return [y.tur, y.konum]))
	if imza == _imza and doku != null:
		return
	_imza = imza
	_merkez = k.YARI
	boy = Vector2i(_merkez * 2.0)
	iz.resize(boy.x * boy.y)
	iz.fill(0)
	ana_yol = 0
	patika = 0
	duraklar.clear()
	var dolu: Array[Vector2] = []
	for y in k.yerlesimler + k.Kesif.noktalar() + k.Kesif.kamplar():
		dolu.append(y.konum)
	var karayollari := []
	var komsu := {}
	var ada := {}
	for bag in k.akis_yollari():
		var a: Dictionary = k.yerlesimler[bag[0]]
		var b: Dictionary = k.yerlesimler[bag[1]]
		if bag[2]:
			_ciz(a.konum, b.konum, true)
			patika += 1
		else:
			ada[a.ad] = a.ad
			ada[b.ad] = b.ad
			komsu[a.ad] = 0
			komsu[b.ad] = 0
			karayollari.append([a, b, k.sefer.mesafe(a.konum, b.konum)])
	# En kısa bağlantılar önce. Her şehre en az iki çıkış, kopuk bölgelere geçit.
	karayollari.sort_custom(func(a, b): return a[2] < b[2] or (a[2] == b[2] and a[0].ad + a[1].ad < b[0].ad + b[1].ad))
	for hat in karayollari:
		var a: Dictionary = hat[0]
		var b: Dictionary = hat[1]
		if ada[a.ad] == ada[b.ad] and komsu[a.ad] >= 2 and komsu[b.ad] >= 2:
			continue
		var eski: String = ada[b.ad]
		for sehir in ada:
			if ada[sehir] == eski:
				ada[sehir] = ada[a.ad]
		komsu[a.ad] += 1
		komsu[b.ad] += 1
		var yol := _ciz(a.konum, b.konum, false)
		ana_yol += 1
		_durak_ekle(a, b, yol, hat[2], dolu)
	var resim := Image.create_from_data(boy.x, boy.y, false, Image.FORMAT_R8, iz)
	resim.generate_mipmaps()
	doku = ImageTexture.create_from_image(resim)

func _ciz(a: Vector2, b: Vector2, dar: bool) -> PackedVector2Array:
	var yol := Kampanya.yol_bul(a, b)
	var p := a
	for q in yol:
		var n := maxi(1, ceili(p.distance_to(q) * 1.4))
		for i in n + 1:
			var c := Vector2i(_merkez + p.lerp(q, float(i) / n))
			if c.x < 2 or c.y < 2 or c.x >= boy.x - 2 or c.y >= boy.y - 2:
				continue
			var j := c.y * boy.x + c.x
			if dar:
				iz[j] = 145
			else:
				iz[j] = 255
				iz[j - 1] = 255
				iz[j + 1] = 255
				iz[j - boy.x] = 255
				iz[j + boy.x] = 255
		p = q
	return yol

func _durak_ekle(a: Dictionary, b: Dictionary, yol: PackedVector2Array, uzunluk: float, dolu: Array[Vector2]) -> void:
	var k := Kampanya
	for oran in [0.5, 0.38, 0.62, 0.26, 0.74]:
		var kalan: float = uzunluk * oran
		var p: Vector2 = a.konum
		for q in yol:
			var d := p.distance_to(q)
			if d >= kalan:
				var yan := (q - p).normalized().orthogonal() * 4.5
				var m := p.move_toward(q, kalan)
				for aday: Vector2 in [m + yan, m - yan]:
					if not k.gecilir_mi(aday) or not k.bagli_mi(aday) or k.yukseklik(aday.x, aday.y) < 0.7:
						continue
					if dolu.any(func(x): return x.distance_squared_to(aday) < 26.0 * 26.0):
						continue
					if duraklar.any(func(x): return x.konum.distance_to(aday) < 88.0):
						continue
					var tur: String = ["han", "ciftlik", "han", "ocak"][duraklar.size() % 4]
					duraklar.append({"tur": tur, "konum": aday, "ad": AD[tur], "nerede": a.ad + " – " + b.ad})
					return
				break
			kalan -= d
			p = q

func carpan(p: Vector2) -> float:
	if iz.is_empty():
		return 1.0
	var c := Vector2i(p + _merkez)
	if c.x < 0 or c.y < 0 or c.x >= boy.x or c.y >= boy.y:
		return 1.0
	var v := iz[c.y * boy.x + c.x]
	return 1.14 if v == 255 else (1.06 if v > 0 else 1.0)

func bilinen() -> Array:
	return duraklar.filter(func(y): return Kampanya.Kesif.biliniyor(y.konum))

## Yol üstü hizmetler. Ulaşmadan, kaçarken veya kuşatmayı sürdürürken kullanılamaz.
func engel(n: Dictionary, islem: String) -> String:
	var k := Kampanya
	if not duraklar.has(n) or (k.oyuncu().konum as Vector2).distance_to(n.konum) > 5.0:
		return "Önce durağa ulaş."
	if k.Kusatma.etkin() or not k.savunma.is_empty() or not k.bekleyen_savas.is_empty() or k.oyuncu().kacis > k.saat or k.Kamp.dusman_yakin():
		return "Şu an burada kalmak tehlikeli."
	if n.tur == "han":
		if islem not in ["yat", "azik"]:
			return "Bu handa böyle bir hizmet yok."
		if k.altin < bedel(islem):
			return "Altının yetmiyor."
		return ""
	if islem != "calis" or n.tur not in ["ciftlik", "ocak"]:
		return "Burada bu işi yapamazsın."
	if int(k.kamp.get("yol_isi", 0)) >= k.gun():
		return "Bugünkü işi bitirdin. Yarın tekrar gel."
	var mal := "tahil" if n.tur == "ciftlik" else "demir"
	var gereken := int(k.MALLAR[mal][2]) * (4 if n.tur == "ciftlik" else 1)
	if k.yuk_agirligi(k.oyuncu()) + gereken > k.kapasite(k.oyuncu()):
		return "Yükte %d birim yer açmalısın." % gereken
	return ""

static func bedel(islem: String) -> int:
	var k := Kampanya
	if islem == "yat":
		return 8 + ceili(k.toplam(k.oyuncu().birlik) * 0.6)
	return ceili(k.gunluk_yemek() * 2.0 * 11.0)

func kullan(n: Dictionary, islem: String) -> String:
	var hata := engel(n, islem)
	if hata != "":
		return hata
	var k := Kampanya
	var o := k.oyuncu()
	if n.tur == "han":
		k.Maliye.kalem = "ordu"
		k.altin -= bedel(islem)
		if islem == "azik":
			k.yiyecek += k.gunluk_yemek() * 2.0
			return "İki günlük erzak yüklendi."
		k.Kamp.gecir(8.0, 7.0)
		return "Birliğin handa sekiz saat dinlendi."
	var ciftlik: bool = n.tur == "ciftlik"
	var mal := "tahil" if ciftlik else "demir"
	var adet := 4 if ciftlik else 1
	var yuk := k.yuk(o)
	yuk[mal] = int(yuk.get(mal, 0)) + adet
	k.kamp["yol_isi"] = k.gun()
	k.Kamp.gecir(6.0 if ciftlik else 8.0)
	return "Harman bitti. Dört çuval tahıl aldın." if ciftlik else "Vardiya bitti. Bir yük demir aldın."

func pencere(ui: HaritaArayuz, n: Dictionary) -> void:
	var eylemler := []
	var aciklama: String = n.nerede
	if n.tur == "han":
		aciklama += "\nAna yolda %14, patikada %6 daha hızlı ilerlersin."
		eylemler.append(["8 saat dinlen · %d altın" % bedel("yat"), _sec.bind(ui, n, "yat")])
		eylemler.append(["2 günlük erzak · %d altın" % bedel("azik"), _sec.bind(ui, n, "azik")])
	else:
		aciklama += "\nYol üzerinde günde bir vardiya çalışabilirsin."
		eylemler.append(["6 saat çalış · 4 tahıl" if n.tur == "ciftlik" else "8 saat çalış · 1 demir", _sec.bind(ui, n, "calis")])
	eylemler.append(["Ayrıl", ui._pencere_kapat])
	ui._pencere_ac(n.ad, aciklama, eylemler, 11.0)

func _sec(ui: HaritaArayuz, n: Dictionary, islem: String) -> void:
	var mesaj := kullan(n, islem)
	ui._pencere_kapat()
	ui.kisa_mesaj(mesaj, 3.0)

## Duraklar keşif noktalarıyla aynı örgüde çizilir.
static func model(st: SurfaceTool, m: Vector3, tur: String) -> void:
	var tas := Color("908578")
	var kiris := Color("613921")
	var kil := Color("ad5532")
	var kirec := Color("e6caa0")
	var saman := Color("d6a552")
	match tur:
		"han":
			HaritaSahne.kutu(st, m + Vector3(0, 1.0, 0), Vector3(4.0, 2.6, 3.2), kirec)
			HaritaSahne.kutu(st, m + Vector3(0, 2.3, 0), Vector3(4.5, 0.42, 3.6), kiris)
			HaritaSahne.koni(st, m + Vector3(0, 2.4, 0), 3.2, 1.45, kil, 6)
			HaritaSahne.kutu(st, m + Vector3(1.35, 3.0, 0), Vector3(0.5, 2.1, 0.5), tas)
			for i in [-1, 1]:
				HaritaSahne.kutu(st, m + Vector3(0, 0.9, i * 1.62), Vector3(0.95, 1.95, 0.16), kiris)
				HaritaSahne.kutu(st, m + Vector3(i * 1.26, 1.45, 1.62), Vector3(0.6, 0.72, 0.17), Color("ffbc4d"))
		"ciftlik":
			HaritaSahne.silindir(st, m, 1.15, 2.2, kirec)
			HaritaSahne.koni(st, m + Vector3(0, 2.2, 0), 1.52, 1.5, saman)
			for i in 5:
				HaritaSahne.kutu(st, m + Vector3(2.0 + i * 0.5, 0.15, 0), Vector3(0.32, 0.65, 4.2), saman.lightened(0.05 * i))
			HaritaSahne.kutu(st, m + Vector3(0, 0.75, 1.1), Vector3(0.85, 1.6, 0.22), kiris)
		"ocak":
			HaritaSahne.kure(st, m + Vector3(0, 0.5, 0), 2.3, Color("605d58"))
			HaritaSahne.kutu(st, m + Vector3(0, 0.82, 2.2), Vector3(1.5, 1.95, 0.32), Color("1f1813"))
			for i in [-1, 1]:
				HaritaSahne.kutu(st, m + Vector3(i * 0.88, 0.88, 2.25), Vector3(0.3, 2.35, 0.5), kiris)
			HaritaSahne.kutu(st, m + Vector3(0, 2.0, 2.25), Vector3(2.5, 0.34, 0.55), kiris)
			HaritaSahne.kutu(st, m + Vector3(1.8, 0.6, 2.4), Vector3(1.0, 0.85, 1.5), tas)
