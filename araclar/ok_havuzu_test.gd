extends Node
## OC-0032 · Ok havuzunun regresyon ve ölçüm testi (0.39 mobil performans).
##
##   XDG_DATA_HOME="$(mktemp -d)" godot --headless --fixed-fps 60 araclar/ok_havuzu_test.tscn
##
## Birim denetimleri (gerçek Ok.at, sabit hedef gövdeleri):
## 1. Süresi biten uçan ok havuza döner, ağaçtan çıkar; yeniden atış aynı nesneyi kullanır
##    ve konum, yön, görünürlük, hasar, ömür, ses, atıcı ve fizik durumu sıfırlanır.
## 2. Gövdeye saplanan ok o gövdeye bağlanır, hasar verir; ömrü bitince gövdeden ayrılıp
##    havuza döner, gövde sağlam kalır. Yere saplanan ok da ömrü bitince döner.
## 3. Sahibi kaybolan ok eskisi gibi bir sonraki fizik adımında bırakılır ve
##    yeni sahiple yeniden atılınca normal isabet eder.
## 4. Kalkanla bloklanan ok bloklayana saplanır, hasar vermez.
## 5. Havuzlu ve havuzsuz aynı tohumla atılan oklar birebir aynı yörünge ve hasarı verir.
## 6. Havuz sınırı aşılmaz; fazla ok silinir.
## 7. Sahne kapanışı: kök silinince boştaki oklar da silinir (yetim düğüm kalmaz).
## 8. Art arda savaş: yeni kök yeni havuz alır, eski kökün oku taşınmaz.
## Ölçüm (alt süreçlerde, havuz açık/kapalı):
## - Tekrarlı ok yağmuru: oluşturma sayısı, Ok.at süresi, kare süresi, bellek.
## - Gerçek 200 kişilik savaş (art arda iki savaş): oynanış izi birebir aynı olmalı;
##   oluşturma sayısı, kare süresi ve bellek yazılır. Headless CPU ölçümüdür, cihaz FPS'i değil.

const PerformansTest := preload("res://araclar/performans_test.gd")

var hata := 0
var sayi := 0

func denetle(kosul: bool, ad: String) -> void:
	sayi += 1
	if not kosul:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

func _ready() -> void:
	Kampanya.aktif = false
	Kampanya.bekleyen_savas = {}
	AnaSahne.mod = ""
	var kip := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--kip="):
			kip = a.get_slice("=", 1)
	if kip != "":
		Ok.havuz_acik = kip.ends_with("acik")
		if kip.begins_with("yagmur"):
			await _yagmur_kos()
		elif kip.begins_with("savas"):
			await _savas_kos()
		print("OK_COCUK · %d denetim, %d hata" % [sayi, hata])
		get_tree().quit(1 if hata else 0)
		return
	var yetim_ilk := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	await _sure_bitimi()
	await _saplanma()
	await _sahipsiz()
	await _kalkan()
	await _ayni_yorunge()
	await _sinir()
	await _kapanis()
	await _art_arda()
	await _silme_sirasi()
	await get_tree().process_frame
	var yetim_son := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	denetle(yetim_son <= yetim_ilk, "Birim testleri yetim düğüm bırakmadı (%d → %d)" % [yetim_ilk, yetim_son])
	Ok.havuz_acik = true
	_alt_surec_karsilastir("yagmur")
	_alt_surec_karsilastir("savas")
	print("OK_HAVUZU · %d denetim, %d hata" % [sayi, hata])
	get_tree().quit(1 if hata else 0)

# ------------------------------------------------------------------ yardımcılar

## Yapay zekâsız, yerinde duran hedef/atıcı gövdesi (Savasci bileşeniyle).
class Kukla extends CharacterBody3D:
	var savasci: Savasci

func _sahne() -> Node3D:
	var kok := Node3D.new()
	kok.name = "Ordular"
	add_child(kok)
	Efekt.kok = kok
	return kok

func _kukla(kok: Node, takim: int, p: Vector3, can := 100000.0) -> Kukla:
	var g := Kukla.new()
	g.savasci = Savasci.new()
	g.savasci.takim = takim
	g.savasci.azami_can = can
	g.add_child(g.savasci)
	kok.add_child(g)
	g.global_position = p
	return g

func _adim(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _fizik_hz() -> float:
	return float(Engine.physics_ticks_per_second)

## Düz atış: atıcının önünden hedefin göğsüne yatay, hızlı ok.
func _at(kok: Node, atan: Kukla, hedef: Vector3, hasar := 30.0) -> Ok:
	var cikis := atan.global_position + Vector3.UP * 1.15 + Vector3(0, 0, -0.6)
	var yon := (hedef + Vector3.UP * 1.15 - cikis).normalized()
	return Ok.at(kok, cikis, yon * 45.0, atan.savasci, hasar)

func _durum_temiz(o: Ok, kok: Node, ad: String) -> void:
	denetle(o.get_parent() == kok and o.get_index() == kok.get_child_count() - 1, ad + ": kökün sonuna eklendi")
	denetle(o.visible and o.is_physics_processing(), ad + ": görünür ve fizik adımı açık")
	denetle(not o._saplandi and not o._bosta and not o._vizildadi, ad + ": saplanma, boşta ve vızıltı sıfır")
	denetle(is_equal_approx(o._omur, Ok.UCUS_OMRU), ad + ": ömür %.2f" % o._omur)
	denetle(o.scale.is_equal_approx(Vector3.ONE), ad + ": ölçek bir")

# ------------------------------------------------------------------ 1. süre bitimi ve yeniden atış

func _sure_bitimi() -> void:
	var kok := _sahne()
	var atan := _kukla(kok, 0, Vector3.ZERO)
	var o0 := Ok.olusturulan
	# Dik yukarı: 6 sn içinde yere inmez (v=80 → ~16 sn), uçarken ömrü biter.
	var o := Ok.at(kok, Vector3(0, 2, 0), Vector3(0, 80, 0), atan.savasci, 30.0)
	denetle(Ok.olusturulan == o0 + 1, "İlk atış yeni ok oluşturdu")
	_durum_temiz(o, kok, "Yeni ok")
	await _adim(int(Ok.UCUS_OMRU * _fizik_hz()) + 3)
	await get_tree().process_frame
	denetle(not o.is_inside_tree() and o._bosta, "Süresi biten ok ağaçtan çıktı ve boşta")
	var h: Ok.Havuz = kok.get_meta(Ok._HAVUZ_META)
	denetle(h.bos.has(o), "Süresi biten ok havuzda")
	var k0 := Ok.yeniden_kullanilan
	var hedef := _kukla(kok, 1, Vector3(0, 0, -12))
	var o2 := _at(kok, atan, hedef.global_position, 21.0)
	denetle(o2 == o and Ok.yeniden_kullanilan == k0 + 1 and Ok.olusturulan == o0 + 1, "Yeniden atış aynı oku kullandı, yeni oluşturmadı")
	_durum_temiz(o2, kok, "Yeniden atılan ok")
	denetle(o2.atan == atan.savasci and is_equal_approx(o2.hasar, 21.0), "Atıcı ve hasar yeni atışa göre")
	denetle(o2.global_position.distance_to(Vector3(0, 1.15, -0.6)) < 0.001, "Konum yeni çıkış noktası")
	denetle((-o2.global_transform.basis.z).dot(o2.hiz.normalized()) > 0.999, "Yön yeni hıza dönük")
	var can0 := hedef.savasci.can
	await _adim(15)
	denetle(hedef.savasci.can < can0, "Yeniden atılan ok hedefe hasar verdi (%.1f)" % (can0 - hedef.savasci.can))
	kok.free()

# ------------------------------------------------------------------ 2. saplanma

func _saplanma() -> void:
	var kok := _sahne()
	var atan := _kukla(kok, 0, Vector3.ZERO)
	var hedef := _kukla(kok, 1, Vector3(0, 0, -10))
	var can0 := hedef.savasci.can
	var o := _at(kok, atan, hedef.global_position)
	await _adim(12)
	await get_tree().process_frame
	denetle(o._saplandi and o.get_parent() == hedef, "Ok hedef gövdesine saplanıp bağlandı")
	denetle(hedef.savasci.can < can0, "Saplanan ok hasar verdi")
	denetle(is_equal_approx(o._omur, Ok.SAPLI_OMUR) or o._omur < Ok.SAPLI_OMUR, "Saplı ömür başladı")
	await _adim(int(Ok.SAPLI_OMUR * _fizik_hz()) + 3)
	await get_tree().process_frame
	denetle(not o.is_inside_tree() and o._bosta, "Saplı okun ömrü bitti, gövdeden ayrıldı")
	denetle(is_instance_valid(hedef) and hedef.is_inside_tree(), "Gövde sağlam")
	var kalan := 0
	for c in hedef.get_children():
		if c is Ok:
			kalan += 1
	denetle(kalan == 0, "Gövdede ok kalmadı")
	# Yere saplanma
	var y := Ok.at(kok, Vector3(5, 1.5, 0), Vector3(0, -20, -2), atan.savasci, 30.0)
	await _adim(6)
	denetle(y._saplandi and y.get_parent() == kok and y.global_position.y < 0.4, "Ok yere saplandı ve kökte kaldı")
	await _adim(int(Ok.SAPLI_OMUR * _fizik_hz()) + 3)
	await get_tree().process_frame
	denetle(not y.is_inside_tree() and kok.get_meta(Ok._HAVUZ_META).bos.has(y), "Yerdeki ok ömrü bitince havuza döndü")
	# Yeniden: başka gövdeye
	var hedef2 := _kukla(kok, 1, Vector3(6, 0, -10))
	var z := _at(kok, atan, hedef2.global_position)
	denetle(z == y or z == o, "Başka gövdeye atış havuzdan")
	await _adim(12)
	await get_tree().process_frame
	denetle(z.get_parent() == hedef2 and z._saplandi, "Yeniden kullanılan ok yeni gövdeye bağlandı")
	kok.free()

# ------------------------------------------------------------------ 3. sahipsiz ok

func _sahipsiz() -> void:
	var kok := _sahne()
	var atan := _kukla(kok, 0, Vector3.ZERO)
	var hedef := _kukla(kok, 1, Vector3(0, 0, -15))
	var can0 := hedef.savasci.can
	var o := _at(kok, atan, hedef.global_position)
	await _adim(2)
	atan.free()
	await _adim(1)
	await get_tree().process_frame
	denetle(not o.is_inside_tree() and o._bosta and o.atan == null, "Sahibi kaybolan ok bırakıldı")
	denetle(is_equal_approx(hedef.savasci.can, can0), "Sahipsiz ok hasar vermedi")
	var atan2 := _kukla(kok, 0, Vector3(0, 0, 0))
	var o2 := _at(kok, atan2, hedef.global_position)
	denetle(o2 == o, "Sahipsiz ok yeni sahiple yeniden atıldı")
	await _adim(25)
	denetle(hedef.savasci.can < can0 and o2.get_parent() == hedef, "Yeni sahiple isabet etti")
	kok.free()

# ------------------------------------------------------------------ 4. kalkan

func _kalkan() -> void:
	var kok := _sahne()
	var atan := _kukla(kok, 0, Vector3.ZERO)
	var hedef := _kukla(kok, 1, Vector3(0, 0, -10))
	hedef.rotation.y = PI  # yüzü atıcıya (+Z) dönük
	hedef.savasci.kalkan = true
	hedef.savasci.durum = Savasci.Durum.BLOK
	var can0 := hedef.savasci.can
	var o := _at(kok, atan, hedef.global_position)
	await _adim(12)
	await get_tree().process_frame
	denetle(is_equal_approx(hedef.savasci.can, can0) and o.get_parent() == hedef, "Kalkan oku tuttu, ok kalkanlıya saplandı")
	kok.free()

# ------------------------------------------------------------------ 5. aynı yörünge

func _yorunge_izi() -> String:
	var kok := _sahne()
	var atan := _kukla(kok, 0, Vector3.ZERO)
	var hedefler: Array[Kukla] = []
	for i in 6:
		hedefler.append(_kukla(kok, 1, Vector3(i * 2.0 - 5.0, 0, -8.0 - i * 3.0)))
	var iz := PackedStringArray()
	seed(32032)
	for tur in 3:
		var oklar: Array[Ok] = []
		for i in 30:
			var h := hedefler[i % hedefler.size()]
			var sap := Vector3(randf_range(-1.2, 1.2), randf_range(-0.3, 0.6), 0)
			oklar.append(_at(kok, atan, h.global_position + sap, 25.0))
		await _adim(20)
		for o in oklar:
			iz.append("%.4f,%.4f,%.4f" % [o.global_position.x, o.global_position.y, o.global_position.z])
		# Iskalayıp sonra yere saplanan okların da ömrü bitsin.
		await _adim(int((Ok.SAPLI_OMUR + 2.0) * _fizik_hz()))
		await get_tree().process_frame
	for h in hedefler:
		iz.append("%.4f" % h.savasci.can)
	kok.free()
	return ",".join(iz).md5_text()

func _ayni_yorunge() -> void:
	Ok.havuz_acik = false
	var o0 := Ok.olusturulan
	var kapali := await _yorunge_izi()
	var kapali_olusan := Ok.olusturulan - o0
	Ok.havuz_acik = true
	o0 = Ok.olusturulan
	var acik := await _yorunge_izi()
	var acik_olusan := Ok.olusturulan - o0
	denetle(kapali == acik, "Havuzlu ve havuzsuz aynı yörünge ve hasar (%s / %s)" % [kapali, acik])
	denetle(kapali_olusan == 90 and acik_olusan == 30, "Üç tur 90 atış: havuzsuz %d, havuzlu %d yeni ok" % [kapali_olusan, acik_olusan])

# ------------------------------------------------------------------ 6. sınır

func _sinir() -> void:
	var kok := _sahne()
	var atan := _kukla(kok, 0, Vector3.ZERO)
	var oklar: Array[Ok] = []
	for i in Ok.HAVUZ_SINIRI + 20:
		oklar.append(Ok.at(kok, Vector3(i * 0.1, 3, 0), Vector3(0, 80, 0), atan.savasci, 30.0))
	var s0 := Ok.silinen
	await _adim(int(Ok.UCUS_OMRU * _fizik_hz()) + 3)
	await get_tree().process_frame
	var h: Ok.Havuz = kok.get_meta(Ok._HAVUZ_META)
	denetle(h.bos.size() == Ok.HAVUZ_SINIRI, "Havuz sınırda (%d)" % h.bos.size())
	denetle(Ok.silinen - s0 == 20, "Fazla %d ok silindi" % (Ok.silinen - s0))
	kok.free()

# ------------------------------------------------------------------ 7. sahne kapanışı

func _kapanis() -> void:
	var kok := _sahne()
	var atan := _kukla(kok, 0, Vector3.ZERO)
	var hedef := _kukla(kok, 1, Vector3(0, 0, -10))
	var idler: Array[int] = []
	for i in 10:
		idler.append(Ok.at(kok, Vector3(i, 3, 0), Vector3(0, 80, 0), atan.savasci, 30.0).get_instance_id())
	var sapli := _at(kok, atan, hedef.global_position).get_instance_id()
	await _adim(int(Ok.UCUS_OMRU * _fizik_hz()) + 3)
	await get_tree().process_frame
	var yetim := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	denetle(yetim >= 10, "Boştaki oklar ağaç dışında bekliyor (%d yetim)" % yetim)
	kok.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	var kalan := 0
	for i in idler:
		if is_instance_id_valid(i):
			kalan += 1
	denetle(kalan == 0, "Kök silinince boştaki oklar silindi (%d kaldı)" % kalan)
	denetle(not is_instance_id_valid(sapli), "Saplı ok gövdesiyle silindi")
	denetle(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT) <= yetim - 10, "Yetim düğüm sayısı düştü")

# ------------------------------------------------------------------ 8. art arda savaş

func _art_arda() -> void:
	var kok1 := _sahne()
	var atan1 := _kukla(kok1, 0, Vector3.ZERO)
	var o1 := Ok.at(kok1, Vector3(0, 3, 0), Vector3(0, 80, 0), atan1.savasci, 30.0)
	var id1 := o1.get_instance_id()
	await _adim(int(Ok.UCUS_OMRU * _fizik_hz()) + 3)
	await get_tree().process_frame
	var kok2 := _sahne()
	var atan2 := _kukla(kok2, 0, Vector3.ZERO)
	var o2 := Ok.at(kok2, Vector3(0, 3, 0), Vector3(0, 80, 0), atan2.savasci, 30.0)
	denetle(o2.get_instance_id() != id1, "Yeni savaş kökü eski kökün okunu almadı")
	denetle(kok1.get_meta(Ok._HAVUZ_META) != kok2.get_meta(Ok._HAVUZ_META), "Her kökün ayrı havuzu var")
	kok1.free()
	denetle(not is_instance_id_valid(id1), "Eski savaşın boştaki oku silindi")
	await _adim(int(Ok.UCUS_OMRU * _fizik_hz()) + 3)
	await get_tree().process_frame
	var o3 := Ok.at(kok2, Vector3(0, 3, 0), Vector3(0, 80, 0), atan2.savasci, 30.0)
	denetle(o3 == o2, "İkinci savaş kendi okunu yeniden kullandı")
	kok2.free()

# ------------------------------------------------------------------ ölçüm: alt süreçler

func _alt_surec_karsilastir(tur: String) -> void:
	var sonuc := {}
	for kip in ["kapali", "acik"]:
		var cikti := []
		var kod := OS.execute(OS.get_executable_path(), ["--headless", "--fixed-fps", "60",
			"--path", ProjectSettings.globalize_path("res://"), "res://araclar/ok_havuzu_test.tscn",
			"--", "--kip=%s_%s" % [tur, kip]], cikti, true)
		var metin := "\n".join(PackedStringArray(cikti))
		var iz := ""
		var olcum := {}
		for satir in metin.split("\n"):
			if satir.begins_with("İZ "):
				iz += satir.trim_prefix("İZ ") + "|"
			elif satir.begins_with("ÖLÇÜM "):
				print("  %s %-6s · %s" % [tur, kip, satir.trim_prefix("ÖLÇÜM ")])
				for p in satir.trim_prefix("ÖLÇÜM ").split(" ", false):
					if p.contains("="):
						olcum[p.get_slice("=", 0)] = p.get_slice("=", 1)
			elif satir.begins_with("OK_COCUK"):
				sayi += satir.get_slice("· ", 1).to_int()
			elif satir.contains("BAŞARISIZ") or satir.contains("ERROR") or satir.contains("SCRIPT ERROR"):
				print("  %s %s · %s" % [tur, kip, satir.strip_edges()])
				if satir.contains("ERROR"):
					hata += 1
		denetle(kod == 0, "%s alt süreci (%s) çıkış kodu %d" % [tur, kip, kod])
		denetle(not olcum.is_empty(), "%s alt süreci (%s) ölçüm yazdı" % [tur, kip])
		sonuc[kip] = [iz, olcum]
	if sonuc["kapali"][1].is_empty() or sonuc["acik"][1].is_empty():
		return
	var ko: int = int(sonuc["kapali"][1].get("olusturulan", "0"))
	var ao: int = int(sonuc["acik"][1].get("olusturulan", "0"))
	denetle(int(sonuc["kapali"][1].get("atis", "-1")) == int(sonuc["acik"][1].get("atis", "-2")), "%s: iki koşuda aynı atış sayısı" % tur)
	denetle(ao < ko or ko == 0, "%s: havuz yeni ok sayısını azalttı (%d → %d)" % [tur, ko, ao])
	if tur == "savas":
		denetle(sonuc["kapali"][0] != "" and sonuc["kapali"][0] == sonuc["acik"][0], "Savaş: havuzlu ve havuzsuz aynı oynanış izi")
		print("  İZ kapali %s" % sonuc["kapali"][0])
		print("  İZ acik   %s" % sonuc["acik"][0])

func _yuzdelik(sirali: PackedFloat64Array, p: float) -> float:
	if sirali.is_empty():
		return 0.0
	return sirali[clampi(int(ceil(p * sirali.size())) - 1, 0, sirali.size() - 1)]

## Tekrarlı ok yağmuru: her 0,5 sn'de 150 ok, 40 sn; oklar yere saplanır, 10 sn sonra
## ömürleri biter. Okların çarpışma taraması için yanlarına uzak hedefler konur.
func _yagmur_kos() -> void:
	Engine.max_fps = 0
	var kok := _sahne()
	var atan := _kukla(kok, 0, Vector3(0, 0, 40))
	for i in 40:
		_kukla(kok, 1, Vector3((i % 8) * 4.0 - 14.0, 0, -60.0 - (i / 8) * 3.0))
	seed(3232)
	var hz := int(_fizik_hz())
	var sure_at := 0
	var atis := 0
	var kareler := PackedFloat64Array()
	var bellek0 := OS.get_static_memory_usage()
	var olus0 := Ok.olusturulan
	var tepe := 0
	var bas := Time.get_ticks_usec()
	for adim in hz * 40:
		var t0 := Time.get_ticks_usec()
		if adim % (hz / 2) == 0:
			var a0 := Time.get_ticks_usec()
			for i in 150:
				var hiz := Vector3(randf_range(-4, 4), randf_range(8, 12), randf_range(-26, -20))
				Ok.at(kok, Vector3(randf_range(-6, 6), 1.5, 30), hiz, atan.savasci, 30.0)
				atis += 1
			sure_at += Time.get_ticks_usec() - a0
		await get_tree().physics_frame
		kareler.append((Time.get_ticks_usec() - t0) / 1000.0)
		if adim % hz == 0:
			tepe = maxi(tepe, OS.get_static_memory_usage() - bellek0)
	var toplam := (Time.get_ticks_usec() - bas) / 1000.0
	kareler.sort()
	var h: Ok.Havuz = kok.get_meta(Ok._HAVUZ_META) if kok.has_meta(Ok._HAVUZ_META) else null
	print("ÖLÇÜM atis=%d olusturulan=%d yeniden=%d silinen=%d havuzda=%d at_toplam_ms=%.2f at_basina_us=%.2f adim_medyan_ms=%.3f adim_p95_ms=%.3f toplam_ms=%.1f bellek_tepe_kb=%.1f bellek_son_kb=%.1f" % [
		atis, Ok.olusturulan - olus0, Ok.yeniden_kullanilan, Ok.silinen, h.bos.size() if h else 0,
		sure_at / 1000.0, float(sure_at) / atis, _yuzdelik(kareler, 0.5), _yuzdelik(kareler, 0.95), toplam,
		tepe / 1024.0, (OS.get_static_memory_usage() - bellek0) / 1024.0])
	kok.free()

## Gerçek savaş (sahneler/ana.tscn, 200 katılımcı, sabit tohum), art arda iki savaş.
const SAVAS_KARE := 1800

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
	var atis := 0
	var olus0 := Ok.olusturulan
	var kareler := PackedFloat64Array()
	var bellek0 := OS.get_static_memory_usage()
	var onceki_kok: Node = null
	for tur in 2:
		seed(10032)
		s.kurulum = {}
		s.baslat()
		var kok: Node = s._kok
		denetle(kok != onceki_kok and not kok.has_meta(Ok._HAVUZ_META), "Savaş %d yeni kökte, havuzsuz başladı" % (tur + 1))
		onceki_kok = kok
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
		var a0 := Ok.olusturulan + Ok.yeniden_kullanilan
		var onceki := Time.get_ticks_usec()
		for i in SAVAS_KARE:
			await get_tree().process_frame
			var simdi := Time.get_ticks_usec()
			kareler.append((simdi - onceki) / 1000.0)
			onceki = simdi
			if s.bitti():
				break
		atis += Ok.olusturulan + Ok.yeniden_kullanilan - a0
		print("İZ savaş%d %s" % [tur + 1, _iz()])
	kareler.sort()
	print("ÖLÇÜM atis=%d olusturulan=%d yeniden=%d silinen=%d kare_medyan_ms=%.3f kare_p95_ms=%.3f bellek_son_kb=%.1f" % [
		atis, Ok.olusturulan - olus0, Ok.yeniden_kullanilan, Ok.silinen,
		_yuzdelik(kareler, 0.5), _yuzdelik(kareler, 0.95), (OS.get_static_memory_usage() - bellek0) / 1024.0])
	Ayarlar.asker_sayisi = eski_carpan
	Engine.max_fps = eski_fps
	sahne.free()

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
	return "canlı=%s ölü=%s kaçan=%s can=%.4f durum=%d konum=%.4f öldürülen=%d" % [canli, olu, kacan, can_top, durum, konum, Savas.ornek.oldurulen]

## Silme ertelendiğinde is_instance_valid tek başına yeterli değildir.
func _silme_sirasi() -> void:
	var kok := _sahne()
	var ok := Ok.at(kok, Vector3.UP, Vector3.FORWARD, null, 20)
	ok._birak()
	await get_tree().process_frame
	await get_tree().process_frame
	denetle(kok.get_meta(Ok._HAVUZ_META).bos.has(ok), "Deneme oku havuza döndü")
	ok.queue_free()
	var yeni := Ok.at(kok, Vector3.UP, Vector3.FORWARD, null, 30)
	denetle(yeni != ok and not yeni.is_queued_for_deletion(), "Silme sırasındaki ok atılamaz")
	kok.free()
