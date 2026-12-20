extends Node
## OC-0029 · Ceset fizik uykusunun regresyon testi.
##
##   XDG_DATA_HOME="$(mktemp -d)" godot --headless --fixed-fps 60 araclar/ceset_test.tscn
##
## 1. Gerçek Asker ve Okçu cesedi sabit zeminde birkaç adımda uyur, hareket atlanır.
## 2. Altındaki sur parçası silinen ceset aynı adımda uyanır ve düşer.
## 3. Dışarıdan taşınan ceset uyanır, yeni yerinde yeniden uyur.
## 4. Hareketli zemin (AnimatableBody3D) üstündeki ceset uyumaz.
## 5. Yaklaşan canlı gövde cesedi uyandırır; ceset itişmesi uykusuz koşuyla birebir aynı
##    konumla sonuçlanır (aynı senaryo uyku açık ve kapalı iki kez oynatılır).
## 6. Gerçek 200 kişilik savaş, cesetlerin biriktiği uzun pencerede: uyku açık ve kapalı
##    iki ayrı Godot sürecinde aynı tohumla birebir aynı oynanış izini verir ve açık
##    koşuda hareket adımı gerçekten atlanır.

var hata := 0
var sayi := 0

func denetle(ok: bool, ad: String) -> void:
	sayi += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

## Cesedi itecek canlı gövde (asker kapsülüyle aynı, katman 1).
class Itici extends CharacterBody3D:
	var savasci: Savasci

func _ready() -> void:
	Kampanya.aktif = false
	Kampanya.bekleyen_savas = {}
	AnaSahne.mod = ""
	seed(29)
	var cocuk := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--savas="):
			cocuk = a.get_slice("=", 1)
	if cocuk != "":
		CesetUyku.acik = cocuk == "acik"
		await _savas_kos()
		print("CESET_COCUK · %d denetim, %d hata" % [sayi, hata])
		get_tree().quit(1 if hata else 0)
		return
	await _uyku_birim()
	await _sur_yikilir()
	await _tasima()
	await _hareketli_zemin()
	var izler := []
	for acik in [true, false]:
		CesetUyku.acik = acik
		izler.append(await _itisme())
	CesetUyku.acik = true
	denetle(izler[0][0] == izler[1][0], "İtilen ceset uykulu ve uykusuz aynı yerde (%s / %s)" % [izler[0][0], izler[1][0]])
	denetle(izler[0][1] > 0.05, "Canlı gövde cesedi itti (%.3f m)" % izler[0][1])
	_savas_karsilastir()
	print("CESET · %d denetim, %d hata" % [sayi, hata])
	get_tree().quit(1 if hata else 0)

# ------------------------------------------------------------------ yardımcılar

func _sahne() -> Node3D:
	var kok := Node3D.new()
	add_child(kok)
	var zemin := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var kutu := BoxShape3D.new()
	kutu.size = Vector3(200, 1, 200)
	cs.shape = kutu
	cs.position.y = -0.5
	zemin.add_child(cs)
	kok.add_child(zemin)
	return kok

func _kutu(kok: Node, govde: PhysicsBody3D, p: Vector3, boyut: Vector3) -> PhysicsBody3D:
	var cs := CollisionShape3D.new()
	var kutu := BoxShape3D.new()
	kutu.size = boyut
	cs.shape = kutu
	govde.add_child(cs)
	kok.add_child(govde)
	govde.global_position = p
	return govde

func _ceset(kok: Node, p: Vector3, okcu := false) -> CharacterBody3D:
	var g: CharacterBody3D
	if okcu:
		g = Okcu.olustur(1, Color.RED, "TestOkçu", 0.5)
	else:
		g = Asker.olustur("sovalye", 1, Color.RED, "TestAsker", 0.5)
	kok.add_child(g)
	g.global_position = p
	g.savasci.darbe_al(null, 9999.0)
	return g

func _adim(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

# ------------------------------------------------------------------ 1. uyku

func _uyku_birim() -> void:
	var kok := _sahne()
	var a := _ceset(kok, Vector3(0, 0.6, 0))
	var o := _ceset(kok, Vector3(10, 0.6, 0), true)
	await _adim(CesetUyku.ESIK + 25)
	denetle(a._ceset != null and a._ceset.uyuyor(), "Asker cesedi zeminde uyudu")
	denetle(o._ceset != null and o._ceset.uyuyor(), "Okçu cesedi zeminde uyudu")
	denetle(absf(a.global_position.y) < 0.05, "Asker cesedi zemine indi (y=%.3f)" % a.global_position.y)
	var once := CesetUyku.atlanan
	var p := a.global_position
	await _adim(10)
	denetle(CesetUyku.atlanan - once >= 16, "Uyuyan iki cesedin hareketi atlandı (%d)" % (CesetUyku.atlanan - once))
	denetle(a.global_position == p, "Uyuyan ceset yerinde")
	kok.free()

# ------------------------------------------------------------------ 2. sur yıkılır

func _sur_yikilir() -> void:
	var kok := _sahne()
	var sur := _kutu(kok, StaticBody3D.new(), Vector3(0, 2.5, 0), Vector3(4, 1, 4))
	var a := _ceset(kok, Vector3(0, 3.6, 0))
	await _adim(CesetUyku.ESIK + 30)
	denetle(a._ceset.uyuyor(), "Sur üstündeki ceset uyudu")
	denetle(a.global_position.y > 2.9, "Ceset sur üstünde (y=%.3f)" % a.global_position.y)
	sur.queue_free()
	await _adim(2)
	denetle(not a._ceset.uyuyor(), "Sur yıkılınca ceset uyandı")
	await _adim(40)
	denetle(a.global_position.y < 0.1, "Ceset yere düştü (y=%.3f)" % a.global_position.y)
	kok.free()

# ------------------------------------------------------------------ 3. taşıma

func _tasima() -> void:
	var kok := _sahne()
	var a := _ceset(kok, Vector3(0, 0.6, 0))
	await _adim(CesetUyku.ESIK + 20)
	denetle(a._ceset.uyuyor(), "Taşımadan önce uyudu")
	a.global_position = Vector3(5, 3.0, 5)
	await _adim(1)
	denetle(not a._ceset.uyuyor(), "Taşınan ceset uyandı")
	await _adim(50)
	denetle(a.global_position.y < 0.1 and a._ceset.uyuyor(), "Taşınan ceset düştü ve yeniden uyudu")
	kok.free()

# ------------------------------------------------------------------ 4. hareketli zemin

func _hareketli_zemin() -> void:
	var kok := _sahne()
	var ab := AnimatableBody3D.new()
	ab.sync_to_physics = false
	_kutu(kok, ab, Vector3(0, 1.0, 0), Vector3(4, 1, 4))
	var a := _ceset(kok, Vector3(0, 2.1, 0))
	await _adim(CesetUyku.ESIK + 30)
	denetle(a.global_position.y > 1.4, "Ceset hareketli zeminin üstünde (y=%.3f)" % a.global_position.y)
	denetle(not a._ceset.uyuyor(), "Hareketli zemindeki ceset uyumadı")
	kok.free()

# ------------------------------------------------------------------ 5. itişme

## Uyumuş cesede canlı bir gövde yürür. [cesedin son konumu metni, itilme mesafesi]
func _itisme() -> Array:
	var kok := _sahne()
	var a := _ceset(kok, Vector3(0, 0.6, 0))
	var it := Itici.new()
	var cs := CollisionShape3D.new()
	var kapsul := CapsuleShape3D.new()
	kapsul.radius = 0.35
	kapsul.height = 1.8
	cs.shape = kapsul
	cs.position.y = 0.9
	it.add_child(cs)
	it.savasci = Savasci.new()
	it.savasci.takim = 0
	it.add_child(it.savasci)
	kok.add_child(it)
	it.global_position = Vector3(-30, 0.05, 0)
	await _adim(CesetUyku.ESIK + 20)
	# Ölürken savrulan ceset yerleştikten sonra canlı gövde onun 4 m gerisinden gelir.
	var bas := a.global_position
	it.global_position = Vector3(bas.x - 4.0, 0.05, bas.z + 0.1)
	if CesetUyku.acik:
		denetle(a._ceset.uyuyor(), "İtişmeden önce ceset uyudu")
	var uyandi := false
	for i in 60:
		# Cesedin içinden geçen düz yürüyüş (canlı gövde cesede takılmaz: ceset katmanı 0).
		it.velocity = Vector3(3.6, -0.5, 0.15)
		it.move_and_slide()
		await get_tree().physics_frame
		if CesetUyku.acik and not a._ceset.uyuyor():
			uyandi = true
	if CesetUyku.acik:
		denetle(uyandi, "Yaklaşan canlı gövde cesedi uyandırdı")
	var son := a.global_position
	kok.free()
	return ["%.6f,%.6f,%.6f" % [son.x, son.y, son.z], Vector2(son.x - bas.x, son.z - bas.z).length()]

# ------------------------------------------------------------------ 6. gerçek savaş

const PerformansTest := preload("res://araclar/performans_test.gd")
## Isınma sonrası bu kadar kare daha oynanır; 200 kişide cesetler birikir.
const SAVAS_KARE := 1500

func _savas_karsilastir() -> void:
	var izler := []
	for kip in ["acik", "kapali"]:
		var cikti := []
		var kod := OS.execute(OS.get_executable_path(), ["--headless", "--fixed-fps", "60",
			"--path", ProjectSettings.globalize_path("res://"), "res://araclar/ceset_test.tscn",
			"--", "--savas=" + kip], cikti, true)
		var iz := ""
		var atlanan := -1
		var metin := "\n".join(PackedStringArray(cikti))
		for satir in metin.split("\n"):
			if satir.begins_with("İZ "):
				iz = satir.trim_prefix("İZ ")
			elif satir.begins_with("ATLANAN "):
				atlanan = satir.trim_prefix("ATLANAN ").to_int()
			elif satir.begins_with("CESET_COCUK"):
				sayi += satir.get_slice("· ", 1).to_int()
				print("  %s · %s" % [kip, satir.strip_edges()])
			elif satir.contains("BAŞARISIZ") or satir.contains("ERROR"):
				print("  %s · %s" % [kip, satir.strip_edges()])
		denetle(kod == 0, "Savaş alt süreci (%s) çıkış kodu %d" % [kip, kod])
		denetle(iz != "", "Savaş alt süreci (%s) iz yazdı" % kip)
		if kip == "acik":
			denetle(atlanan > 1000, "Savaşta ceset hareketi atlandı (%d)" % atlanan)
		else:
			denetle(atlanan == 0, "Kapalı koşuda atlama yok (%d)" % atlanan)
		print("İZ %-6s %s · atlanan=%d" % [kip, iz, atlanan])
		izler.append(iz)
	denetle(izler[0] == izler[1], "Ceset uykusu açık ve kapalı aynı oynanış")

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
			break
	s.grup_sec(0)
	s.emir_ver(Birlik.Emir.SALDIR)
	CesetUyku.atlanan = 0
	for i in SAVAS_KARE:
		await get_tree().process_frame
		if s.bitti():
			break
	print("İZ ", _iz())
	print("ATLANAN ", CesetUyku.atlanan)
	Ayarlar.asker_sayisi = eski_carpan
	Engine.max_fps = eski_fps
	sahne.free()

## Oynanış özeti (izgara_test ile aynı alanlar), karşılaştırma için metin.
func _iz() -> String:
	var canli := [0, 0]
	var olu := [0, 0]
	var kacan := [0, 0]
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
		if x.kaciyor:
			kacan[t] += 1
		can_top += x.can
		durum += (i % 7 + 1) * int(x.durum)
		if is_instance_valid(x.govde):
			var p: Vector3 = x.govde.global_position
			konum += (i % 13 + 1) * (p.x * 1.7 + p.z * 0.9)
	return "canlı=%s ölü=%s kaçan=%s can=%.4f durum=%d konum=%.4f" % [canli, olu, kacan, can_top, durum, konum]
