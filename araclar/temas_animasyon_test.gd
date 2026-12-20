extends Node
## OC-0031 · Yakın dövüş animasyonunun gerçek temas anıyla eşleşmesi.
##
## Çalıştırma: godot --headless araclar/temas_animasyon_test.tscn [-- --rapor]
##
## Savaşçı ve görsel gerçek oyundaki sırayla (önce Savasci, sonra AskerGorsel) elle
## karelenir. Gösterilen poz, AnimationMixer.mixer_applied sinyaliyle okunur: iskelet
## yalnız bu sinyalin geldiği karelerde değişir, aradaki karelerde ekranda eski poz durur.
## Ölçülenler:
## - temas: Savasci._isabet_coz karesinde gösterilen oynatma konumu ile ideal konum farkı
##   (ideal = vurus + temas karesinde vuruş eşiğinin aşıldığı süre).
## - tepe aşımı: kaldırmada gösterilen konumun tepe noktasını geçmesi.
## - toparlanma sonu: BOSTA'ya geçmeden önceki son gösterilen konumun "son"a uzaklığı.
## - darbe gecikmesi: SERSEM'e geçişten darbe animasyonunun ilk gösterimine kadar kare.
## - yeniden görüş: kamera arkasından görüş alanına giren askerin ilk poz güncellemesi.
## - tekrar oynatma: aynı durumda bir animasyonun başa sarması.
## Dövüş süreleri ve hasar bu testte yalnız okunur; Savasci'de hiçbir değer değiştirilmez.
var hata := 0
var sayi := 0
var rapor := false

func denetle(kosul: bool, ad: String) -> void:
	sayi += 1
	if not kosul:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

## Görsel ayrıntı aralığını sabitleyen sınama görseli (gerçek LOD yerine).
class SabitGorsel extends AskerGorsel:
	var sabit := 1
	func _aralik() -> int:
		return sabit

var _gosterilen := -1.0
var _gosterilen_anim := ""
var _gosterim := 0

func _uygulandi(g: AskerGorsel) -> void:
	_gosterim += 1
	_gosterilen = g.oynatici.current_animation_position
	_gosterilen_anim = g.oynatici.assigned_animation

func _kur(sinif: String, aralik: int, faz: int, kamera_onunde := true) -> Array:
	var govde := Node3D.new()
	add_child(govde)
	govde.position = Vector3(0, 0, -5) if kamera_onunde else Vector3(0, 0, 40)
	var s := Savasci.new()
	s.takim = 0
	if sinif == "iki_elli":
		s.kume = "ik_"
	govde.add_child(s)
	var g: AskerGorsel
	if aralik > 0:
		g = SabitGorsel.new()
		g.sabit = aralik
	else:
		g = AskerGorsel.new()
	govde.add_child(g)
	g.savasci = s
	g.kur("paladin" if sinif != "iki_elli" else "sovalye", Color.RED, 0.15, false, sinif)
	g._bekleme = faz
	s.process_mode = Node.PROCESS_MODE_DISABLED
	g.process_mode = Node.PROCESS_MODE_DISABLED
	g.oynatici.mixer_applied.connect(_uygulandi.bind(g))
	return [govde, s, g]

func _kare(s: Savasci, g: AskerGorsel, dt: float) -> void:
	AskerGorsel.ortak_guncelle(get_viewport())
	s._process(dt)
	g._process(dt)
	AskerGorsel._ortak_kare = -1

## Bir saldırı döngüsü: kaldır, bırak, vur, toparlan, boşta. Ölçüm sözlüğü döner.
func _saldiri(sinif: String, yon: int, birakma: float, aralik: int, faz: int, dt: float) -> Dictionary:
	var k := _kur(sinif, aralik, faz)
	var s: Savasci = k[1]
	var g: AskerGorsel = k[2]
	_gosterim = 0
	for i in 20:  # bekleme pozu otursun
		_kare(s, g, dt)
	s.saldiri_baslat(yon)
	var z: Dictionary = Anims.ATAK[s.atak_anahtar]
	var esik: float = z.vurus - z.tepe
	var sonuc := {"anahtar": s.atak_anahtar, "temas_hata": 999.0, "tepe_asim": 0.0, "son_fark": 999.0,
		"donma": 0, "temas_gosterildi": false}
	var t := 0.0
	var birakildi := false
	var onceki_durum := s.durum
	var onceki_ds := 0.0
	var son_atak_konum := -1.0
	var ayni := 0
	var onceki_gosterim := _gosterim
	for i in int(4.0 / dt):
		t += dt
		if not birakildi and t >= birakma:
			s.saldiri_birak()
			birakildi = true
		var gosterim_once := _gosterim
		_kare(s, g, dt)
		var d := s.durum
		var atakta := _gosterilen_anim == "a/" + s.atak_anahtar
		if d == Savasci.Durum.KALDIR and atakta:
			sonuc.tepe_asim = maxf(sonuc.tepe_asim, _gosterilen - z.tepe)
		if d == Savasci.Durum.VURUS and onceki_durum == Savasci.Durum.VURUS and onceki_ds < esik and s.durum_suresi >= esik:
			# Savasci bu karede isabeti çözdü.
			var ideal: float = z.vurus + (s.durum_suresi - esik)
			sonuc.temas_hata = (_gosterilen - ideal) if atakta else 999.0
			sonuc.temas_gosterildi = _gosterim > gosterim_once
		elif d == Savasci.Durum.VURUS and onceki_durum != Savasci.Durum.VURUS and s.durum_suresi >= esik:
			sonuc.temas_hata = 999.0  # tek karede atlandı (beklenmez)
		if d == Savasci.Durum.VURUS or d == Savasci.Durum.TOPARLAN:
			# Görünen askerde poz en çok "aralik" kare aynı kalabilir.
			if _gosterim == onceki_gosterim:
				ayni += 1
				sonuc.donma = maxi(sonuc.donma, ayni)
			else:
				ayni = 0
			if atakta:
				son_atak_konum = _gosterilen
		onceki_gosterim = _gosterim
		if onceki_durum == Savasci.Durum.TOPARLAN and d == Savasci.Durum.BOSTA:
			sonuc.son_fark = z.son - son_atak_konum
			break
		onceki_durum = d
		onceki_ds = s.durum_suresi
	k[0].free()
	return sonuc

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "--rapor":
			rapor = true
	var kam := Camera3D.new()
	add_child(kam)
	kam.make_current()
	AskerGorsel._telefon = true
	AskerGorsel._kalabalik = 150

	# 1) Temas anı: her saldırı türü, üç bırakma zamanı, beş LOD aralığı, 60, 45 ve 30 FPS.
	var en_kotu_temas := 0.0
	var en_kotu_tepe := 0.0
	var en_kotu_son := 0.0
	var en_kotu_donma := 0
	var gosterilmeyen := 0
	var toplam := 0
	var ozet := {}
	for dt in [1.0 / 60.0, 1.0 / 45.0, 1.0 / 30.0]:
		for durum in [["kilic", Savasci.Yon.TEPE], ["kilic", Savasci.Yon.SOL], ["kilic", Savasci.Yon.DURT],
				["iki_elli", Savasci.Yon.SOL], ["iki_elli", Savasci.Yon.TEPE]]:
			for birakma in [0.0, 0.45, 0.9]:
				for aralik in [1, 2, 4, 6]:
					for faz in aralik:
						var r := _saldiri(durum[0], durum[1], birakma, aralik, faz, dt)
						toplam += 1
						var mutlak := absf(r.temas_hata)
						en_kotu_temas = maxf(en_kotu_temas, mutlak)
						en_kotu_tepe = maxf(en_kotu_tepe, r.tepe_asim)
						# Son gösterilen toparlanma pozu, LOD aralığının izin verdiği kadar eski olabilir.
						# (Son TOPARLAN karesi tanım gereği bitişten bir kare önce: payda en az bir kare.)
						var tolerans: float = 0.01 + aralik * dt * 1.1
						en_kotu_son = maxf(en_kotu_son, absf(r.son_fark) - tolerans)
						en_kotu_donma = maxi(en_kotu_donma, r.donma - aralik)
						if not r.temas_gosterildi:
							gosterilmeyen += 1
						var anahtar := "%dfps a%d" % [roundi(1.0 / dt), aralik]
						var o: Array = ozet.get(anahtar, [0.0, 0.0, 0])
						o[0] = maxf(o[0], mutlak)
						o[1] += mutlak
						o[2] += 1
						ozet[anahtar] = o
						if rapor and (mutlak > 0.02 or absf(r.son_fark) > tolerans):
							print("  ayrıntı %s %s bırak=%.2f aralik=%d faz=%d temas=%+.0f ms tepe=%+.0f ms son=%+.0f ms" % [
								anahtar, r.anahtar, birakma, aralik, faz, r.temas_hata * 1000.0,
								r.tepe_asim * 1000.0, r.son_fark * 1000.0])
	for anahtar in ozet:
		var o: Array = ozet[anahtar]
		print("TEMAS · %s · en kötü %.1f ms · ortalama %.1f ms · %d döngü" % [anahtar, o[0] * 1000.0, o[1] / o[2] * 1000.0, o[2]])
	print("TEMAS · %d döngü · en kötü temas %.1f ms · tepe aşımı %.1f ms · toparlanma sonu (LOD payı üstü) %.1f ms · temas karesi gösterilmeyen %d · fazladan donma %d kare" % [
		toplam, en_kotu_temas * 1000.0, en_kotu_tepe * 1000.0, en_kotu_son * 1000.0, gosterilmeyen, en_kotu_donma])
	denetle(en_kotu_temas <= 0.02, "Darbe pozu temas anına 20 ms içinde denk gelir")
	denetle(en_kotu_tepe <= 0.005, "Kaldırma tepe noktasını aşmaz")
	denetle(gosterilmeyen == 0, "Temas karesinde görünen askerin pozu güncellenir")
	denetle(en_kotu_son <= 0.0, "Toparlanma animasyonu bitişine ulaşır")
	denetle(en_kotu_donma <= 0, "Vuruş ve toparlanmada poz LOD aralığından uzun donmaz")

	# 2) Darbe (SERSEM) geçişi seyrek askerde hemen görünür, art arda darbede yeniden başlar.
	var gecikme_en := 0
	var yeniden_basladi := true
	for aralik in [2, 4, 6]:
		for faz in aralik:
			var k := _kur("kilic", aralik, faz)
			var s: Savasci = k[1]
			var g: AskerGorsel = k[2]
			for i in 20:
				_kare(s, g, 1.0 / 60.0)
			s.sersemle(0.55)
			var gecikme := 0
			for i in 12:
				_kare(s, g, 1.0 / 60.0)
				if _gosterilen_anim.begins_with("a/darbe"):
					break
				gecikme += 1
			gecikme_en = maxi(gecikme_en, gecikme)
			for i in 10:
				_kare(s, g, 1.0 / 60.0)
			var ilk_anim := g.oynatici.assigned_animation
			s.sersemle(0.55)  # ikinci darbe, sersemlik sürerken
			_kare(s, g, 1.0 / 60.0)
			if rapor:
				print("  darbe aralik=%d faz=%d ilk=%s ikinci=%s %.3f" % [aralik, faz, ilk_anim, _gosterilen_anim, _gosterilen])
			if not (_gosterilen_anim.begins_with("a/darbe") and _gosterilen_anim != ilk_anim and _gosterilen < 0.02):
				yeniden_basladi = false
			k[0].free()
	print("DARBE · ilk gösterim gecikmesi en çok %d kare · ikinci darbe yeniden başlar: %s" % [gecikme_en, yeniden_basladi])
	denetle(gecikme_en == 0, "Darbe tepkisi seyrek askerde ilk karede görünür")
	denetle(yeniden_basladi, "Art arda darbede tepki baştan oynar")

	# 3) Uzun blokta animasyon başa sarmaz; bloktan çıkınca bekleme akar.
	for sinif in ["kilic", "iki_elli"]:
		var k := _kur(sinif, 2, 0)
		var s: Savasci = k[1]
		var g: AskerGorsel = k[2]
		for i in 10:
			_kare(s, g, 1.0 / 60.0)
		s.blok_baslat(Savasci.Yon.TEPE)
		var basa := 0
		var onceki := -1.0
		var onceki_anim := ""
		for i in 240:
			_kare(s, g, 1.0 / 60.0)
			# "blok" döngülüdür (başa dönmesi doğal); "ik_blok" tek seferlik tutuştur.
			if sinif == "iki_elli" and _gosterilen_anim == onceki_anim and _gosterilen < onceki - 0.001:
				basa += 1
			onceki = _gosterilen
			onceki_anim = _gosterilen_anim
		denetle(basa == 0, "Uzun blok tekrar oynamaz (%s)" % sinif)
		s.blok_birak()
		var akti := false
		var bas := _gosterim
		for i in 6:
			_kare(s, g, 1.0 / 60.0)
		akti = _gosterim > bas and not _gosterilen_anim.ends_with("blok")
		denetle(akti, "Bloktan sonra bekleme pozuna geçilir (%s)" % sinif)
		k[0].free()

	# 4) Yeniden görüş: kamera arkasındaki asker görüş alanına girince bekletilmeden güncellenir.
	AskerGorsel._kalabalik = 150
	var geciken := 0
	for faz in 16:
		var k := _kur("kilic", 0, 0, false)
		var s: Savasci = k[1]
		var g: AskerGorsel = k[2]
		if faz >= 8:
			g.bindir()
		# Kamera -Z'ye bakar; asker +Z'de 40 m: görüş dışı. (Camera3D.get_frustum aynı
		# karedeki dönüşü görmez; bu yüzden kamera yerine asker görüşe taşınır.)
		for i in 16 + faz:
			_kare(s, g, 1.0 / 60.0)
		s.saldiri_baslat(Savasci.Yon.TEPE)
		s.saldiri_birak()
		_kare(s, g, 1.0 / 60.0)
		var bas := _gosterim
		k[0].position = Vector3(0, 0, -40)  # asker artık kameranın önünde
		var bekledi := 0
		if rapor:
			AskerGorsel.ortak_guncelle(get_viewport())
			print("  görüş faz=%d son_aralik=%s bekleme=%d gorunur=%s" % [faz, g.get("_son_aralik"), g._bekleme, AskerGorsel._gorunur(g.global_position + Vector3(0, 0.9, 0), 1.3)])
			AskerGorsel._ortak_kare = -1
		for i in 9:
			_kare(s, g, 1.0 / 60.0)
			if _gosterim > bas:
				break
			bekledi += 1
		geciken = maxi(geciken, bekledi)
		k[0].free()
	print("GÖRÜŞ · görüşe giren askerin ilk güncellemesi en çok %d kare bekledi" % geciken)
	denetle(geciken == 0, "Görüşe giren asker eski pozda beklemez")

	# 5) Ölüm: ölüm animasyonu bitince poz donar, yeniden oynamaz.
	var k2 := _kur("kilic", 4, 1)
	var s2: Savasci = k2[1]
	var g2: AskerGorsel = k2[2]
	for i in 10:
		_kare(s2, g2, 1.0 / 60.0)
	s2.can = 1.0
	s2.durum = Savasci.Durum.OLU
	var olum_basa := 0
	var onceki2 := -1.0
	var onceki2_anim := ""
	for i in 400:
		_kare(s2, g2, 1.0 / 60.0)
		if _gosterilen_anim.contains("olum") and _gosterilen_anim == onceki2_anim and _gosterilen < onceki2 - 0.001:
			olum_basa += 1
		onceki2 = _gosterilen
		onceki2_anim = _gosterilen_anim
	print("ÖLÜM · başa sarma %d · son gösterilen %s @ %.2f sn" % [olum_basa, _gosterilen_anim, _gosterilen])
	denetle(olum_basa == 0 and _gosterilen_anim.contains("olum"), "Ölüm animasyonu bir kez oynar ve son pozda kalır")
	k2[0].free()

	print("TEMAS ANİMASYON · %d denetim · %d hata" % [sayi, hata])
	get_tree().quit(1 if hata else 0)
