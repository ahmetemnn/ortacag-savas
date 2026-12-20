extends Node
## OC-0027 · Kalabalık savaş fizik adımı iyileştirmesinin regresyon testi.
##
##   XDG_DATA_HOME="$(mktemp -d)" godot --headless --fixed-fps 60 araclar/izgara_test.tscn
##
## 1. Yakınlık ızgarası: fizik adımında Savasci.yakindakiler() sonucu, aynı yarıçaptaki
##    tam taramanın üst kümesidir ve `hepsi` sırasındadır. Izgara kurulduktan sonra adım
##    içinde 0,5 m kayan gövdeler de bulunur. Fizik dışı ve küçük savaşta `hepsi` döner.
## 2. Birlik canlı sayısı önbelleği: ölüm, kaçış, diriliş, sessiz çıkış, gövde silinmesi
##    ve üye değişiminden sonra tam sayımla aynıdır.
## 3. Gerçek 200 kişilik savaş: aynı tohumla ızgara açık ve kapalı iki koşu birebir
##    aynı oynanış izini verir. Her koşu ayrı Godot sürecinde çalışır (önceki savaşın
##    gecikmeli efekt zamanlayıcıları sonraki koşunun rastgele sırasını etkilemesin).
##    Açık koşuda beş fizik adımında bir üst küme ve canlı sayısı denetlenir.

var hata := 0
var sayi := 0
var _savas_denetimi := false
var _adim_denetimi := 0

func denetle(ok: bool, ad: String) -> void:
	sayi += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

class Uye extends Node3D:
	var savasci: Savasci
	var birlik: Birlik
	var yuva := 0

func _ready() -> void:
	Kampanya.aktif = false
	Kampanya.bekleyen_savas = {}
	AnaSahne.mod = ""
	seed(27)
	process_physics_priority = 100  # gövdeler bu adımda hareket ettikten sonra denetle
	var cocuk := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--savas="):
			cocuk = a.get_slice("=", 1)
	if cocuk != "":
		# Alt süreç: yalnız gerçek savaş koşusu.
		Savasci.izgara_acik = cocuk == "acik"
		await _savas_kos()
		print("IZGARA_COCUK · %d denetim, %d hata" % [sayi, hata])
		get_tree().quit(1 if hata else 0)
		return
	await _izgara_birim()
	_canli_onbellek_birim()
	_savas_karsilastir()
	print("IZGARA · %d denetim, %d hata · ızgara kurulumu %d" % [sayi, hata, Savasci.izgara_kurulum])
	get_tree().quit(1 if hata else 0)

# ------------------------------------------------------------------ 1. ızgara

func _govde(kok: Node, takim: int, p: Vector3) -> Savasci:
	var g := Uye.new()
	var s := Savasci.new()
	s.takim = takim
	g.savasci = s
	g.add_child(s)
	kok.add_child(g)
	g.global_position = p
	return s

func _izgara_birim() -> void:
	var kok := Node3D.new()
	add_child(kok)
	var liste: Array[Savasci] = []
	for i in 30:
		liste.append(_govde(kok, i % 2, Vector3(randf_range(-30, 30), 0, randf_range(-30, 30))))
	_fizik_gorevi = func():
		denetle(Savasci.yakindakiler(Vector3.ZERO, 2.0) == Savasci.hepsi, "Küçük savaşta tam liste")
	await get_tree().physics_frame
	await get_tree().physics_frame
	_fizik_gorevi = Callable()
	for i in 170:
		# Kümeli yerleşim: savaş hattı gibi yoğun bölgeler ve hücre sınırları.
		var merkez := Vector3(float(i % 5) * 4.0 - 8.0, 0, 0)
		liste.append(_govde(kok, i % 2, merkez + Vector3(randf_range(-3, 3), randf_range(0, 6), randf_range(-3, 3))))
	await get_tree().process_frame
	denetle(not Engine.is_in_physics_frame() and Savasci.yakindakiler(Vector3.ZERO, 2.0) == Savasci.hepsi, "Fizik dışı sorgu tam liste")
	_fizik_gorevi = _izgara_fizik_denetimi
	await get_tree().physics_frame
	await get_tree().physics_frame
	_fizik_gorevi = Callable()
	denetle(_adim_denetimi > 0, "Fizik adımında ızgara denetimi çalıştı")
	kok.free()
	denetle(Savasci.hepsi.is_empty(), "Test gövdeleri temizlendi")

var _fizik_gorevi := Callable()

func _physics_process(_d: float) -> void:
	if _fizik_gorevi.is_valid():
		_fizik_gorevi.call()
	if _savas_denetimi:
		_savas_adim_denetimi()

func _izgara_fizik_denetimi() -> void:
	_adim_denetimi += 1
	var hepsi := Savasci.hepsi
	denetle(hepsi.size() >= Savasci.IZGARA_ESIK, "Izgara eşiği aşıldı")
	# İlk sorgu ızgarayı kurar; ardından gövdeler adım içinde kayar.
	Savasci.yakindakiler(Vector3.ZERO, 1.0)
	var kurulum := Savasci.izgara_kurulum
	for i in hepsi.size():
		var g := hepsi[i].govde as Node3D
		g.global_position += Vector3(0.5 if i % 3 == 0 else -0.35, 0, -0.5 if i % 2 == 0 else 0.4)
	var tam := 0
	for i in range(0, hepsi.size(), 7):
		var p: Vector3 = hepsi[i].govde.global_position
		for r in [0.5, 1.1, 1.9, 3.0, 3.8, 8.0]:
			tam += _ust_kume(p, r)
	denetle(Savasci.izgara_kurulum == kurulum, "Adım başına tek kurulum")
	denetle(Savasci.yakindakiler(Vector3.ZERO, INF) == hepsi, "Sonsuz yarıçapta tam liste")
	denetle(Savasci.yakindakiler(Vector3.ZERO, 3.0) != hepsi, "Fizik adımında ızgara kullanıldı")
	# Kenar: hücre sınırında, negatif koordinatta.
	tam += _ust_kume(Vector3(-4.0, 0, -0.001), 3.0)
	tam += _ust_kume(Vector3(4.0, 0, 3.999), 3.0)
	denetle(tam > 0, "Komşu bulundu")

## Dönen aday listesi yarıçap içindekileri kapsıyor ve hepsi sırasında mı? Bulunan komşu sayısı.
func _ust_kume(p: Vector3, r: float) -> int:
	var aday := Savasci.yakindakiler(p, r)
	var sira := {}
	for i in Savasci.hepsi.size():
		sira[Savasci.hepsi[i]] = i
	var onceki := -1
	var duzgun := true
	for s in aday:
		var i: int = sira.get(s, -1)
		if i <= onceki:
			duzgun = false
		onceki = i
	var eksik := 0
	var bulunan := 0
	var kume := {}
	for s in aday:
		kume[s] = true
	for s in Savasci.hepsi:
		var g: Vector3 = s.govde.global_position
		if Vector2(g.x - p.x, g.z - p.z).length() <= r:
			bulunan += 1
			if not kume.has(s):
				eksik += 1
	denetle(duzgun, "Aday sırası hepsi ile aynı (r=%.1f)" % r)
	denetle(eksik == 0, "Yarıçap içindekiler eksiksiz (r=%.1f, eksik %d)" % [r, eksik])
	return bulunan

# ------------------------------------------------------------------ 2. canlı sayısı

func _canli_tam(b: Birlik) -> int:
	var n := 0
	for u in b.uyeler:
		if is_instance_valid(u) and u.savasci.canli() and not u.savasci.kaciyor:
			n += 1
	return n

func _canli_onbellek_birim() -> void:
	var kok := Node3D.new()
	add_child(kok)
	var b := Birlik.new()
	kok.add_child(b)
	var uyeler := []
	for i in 12:
		var s := _govde(kok, 0, Vector3(i, 0, 0))
		uyeler.append(s.get_parent())
	b.kur(uyeler, Vector3.ZERO, 0.0)
	denetle(b._canli_sayisi() == 12, "Başlangıç canlı sayısı")
	var adimlar := [
		func(): uyeler[0].savasci._gec(Savasci.Durum.OLU),
		func(): uyeler[1].savasci.kaciyor = true,
		func(): uyeler[1].savasci.kaciyor = false,
		func(): uyeler[0].savasci.dirilt(50.0),
		func(): uyeler[2].savasci.sessiz_cik(),
		func(): uyeler[3].savasci.moral_degis(-100.0),
		func(): uyeler[4].free(),
		func(): _uye_degistir(b, kok, uyeler[5]),
		func(): b.uyeler.append(_govde(kok, 0, Vector3(21, 0, 0)).get_parent()),
		func(): b.uyeler.pop_back(),
	]
	var i := 0
	for adim in adimlar:
		b._canli_sayisi()  # önbelleği doldur
		adim.call()
		denetle(b._canli_sayisi() == _canli_tam(b), "Canlı sayısı adım %d (%d/%d)" % [i, b._canli_sayisi(), _canli_tam(b)])
		i += 1
	kok.free()

## Atı ölen atlının yaya hâline geçişi gibi: üye yerinde değişir, eski bileşen çıkar.
func _uye_degistir(b: Birlik, kok: Node, eski: Node) -> void:
	var yeni := _govde(kok, 0, Vector3(20, 0, 0)).get_parent()
	b.uyeler[b.uyeler.find(eski)] = yeni
	b.uyeler_degisti()
	eski.savasci.sessiz_cik()

# ------------------------------------------------------------------ 3. gerçek savaş

const PerformansTest := preload("res://araclar/performans_test.gd")

func _savas_karsilastir() -> void:
	var izler := []
	for kip in ["acik", "kapali"]:
		var cikti := []
		var kod := OS.execute(OS.get_executable_path(), ["--headless", "--fixed-fps", "60",
			"--path", ProjectSettings.globalize_path("res://"), "res://araclar/izgara_test.tscn",
			"--", "--savas=" + kip], cikti, true)
		var iz := ""
		for satir in "\n".join(PackedStringArray(cikti)).split("\n"):
			if satir.begins_with("İZ "):
				iz = satir.trim_prefix("İZ ")
			elif satir.begins_with("IZGARA_COCUK") or satir.contains("BAŞARISIZ") or satir.contains("ERROR"):
				print("  %s · %s" % [kip, satir.strip_edges()])
		for satir in "\n".join(PackedStringArray(cikti)).split("\n"):
			if satir.begins_with("IZGARA_COCUK"):
				sayi += satir.get_slice("· ", 1).to_int()
		denetle(kod == 0, "Savaş alt süreci (%s) çıkış kodu %d" % [kip, kod])
		denetle(iz != "", "Savaş alt süreci (%s) iz yazdı" % kip)
		print("İZ %-6s %s" % [kip, iz])
		izler.append(iz)
	denetle(izler[0] == izler[1], "Izgara açık ve kapalı aynı oynanış")

func _savas_kos() -> void:
	var eski_fps := Engine.max_fps
	var eski_carpan: float = Ayarlar.asker_sayisi
	var sahne := preload("res://sahneler/ana.tscn").instantiate()
	add_child(sahne)
	await get_tree().process_frame
	var s := Savas.ornek
	var pt := PerformansTest.new()
	pt._sayilari_kur(s, 200)
	pt.free()
	print("İZ ", await _savas(s))
	Ayarlar.asker_sayisi = eski_carpan
	Engine.max_fps = eski_fps
	sahne.free()

func _savas(s: Savas) -> String:
	Ayarlar.asker_sayisi = 1.0
	Engine.max_fps = 0
	seed(10010)
	s.kurulum = {}
	s.baslat()
	s.mevzi_onayla()
	var bekle := 0
	while not s.savasiyor():
		await get_tree().process_frame
		bekle += 1
		if bekle > 600:
			denetle(false, "Savaş başlamadı")
			return ""
	denetle(_katilimci() == 200, "200 katılımcı (%d)" % _katilimci())
	s.grup_sec(0)
	s.emir_ver(Birlik.Emir.SALDIR)
	_savas_denetimi = true
	for i in 420:
		await get_tree().process_frame
		if s.bitti():
			break
	_savas_denetimi = false
	return _iz()

var _savas_adim := 0

func _savas_adim_denetimi() -> void:
	_savas_adim += 1
	if _savas_adim % 5 != 0:
		return
	var s := Savas.ornek
	for b in s.muttefik_birlikleri + s.dusman_birlikleri:
		denetle(b._canli_sayisi() == _canli_tam(b), "Savaşta canlı sayısı")
	if not Savasci.izgara_acik:
		return
	var hepsi := Savasci.hepsi
	for i in range(_savas_adim % 11, hepsi.size(), 23):
		if is_instance_valid(hepsi[i].govde):
			_ust_kume(hepsi[i].govde.global_position, [1.1, 1.9, 3.0, 3.8][i % 4])

func _katilimci() -> int:
	var n := 0
	for x in Savasci.hepsi:
		if is_instance_valid(x) and x.savasiyor():
			n += 1
	return n

## Oynanış özeti (performans_test --iz ile aynı alanlar), karşılaştırma için metin.
func _iz() -> String:
	var canli := [0, 0]
	var olu := [0, 0]
	var can_top := 0.0
	var konum := 0.0
	var durum := 0
	for i in Savasci.hepsi.size():
		var x := Savasci.hepsi[i]
		var t := clampi(x.takim, 0, 1)
		if x.canli():
			canli[t] += 1
		else:
			olu[t] += 1
		can_top += x.can
		durum += (i % 7 + 1) * int(x.durum)
		if is_instance_valid(x.govde):
			var p: Vector3 = x.govde.global_position
			konum += (i % 13 + 1) * (p.x * 1.7 + p.z * 0.9)
	return "canlı=%s ölü=%s can=%.4f durum=%d konum=%.4f" % [canli, olu, can_top, durum, konum]
