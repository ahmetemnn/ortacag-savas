extends Node
## Kalabalık savaş performans ölçümü (OC-0010 · 0.22.1; gerçek katılımcı senaryoları OC-0011).
##
## Çalıştırma (proje kökünde, kişisel kayıtları ayırmak için geçici veri diziniyle):
##   XDG_DATA_HOME="$(mktemp -d)" godot --headless --fixed-fps 60 araclar/performans_test.tscn
## Seçenekler (isteğe bağlı, "--" sonrasına):
##   --carpanlar=0.7,1.5   Ayarlar.asker_sayisi değerleri (her biri ayrı senaryo)
##   --isinma=180          ısınma karesi (ölçülmez)
##   --olcum=900           ölçüm karesi (savaş erken biterse daha az örnek)
##   --tohum=10010         sabit rastgelelik tohumu (her senaryodan önce yeniden kurulur)
##   --katilimci=100,150,200  (OC-0011) gerçek katılımcı sayısıyla ek senaryolar. Hızlı
##                         savaşın birlik oranları korunarak sayılar yalnız bellekte
##                         ayarlanır; oyuncu dahil başlangıç toplamı tam bu sayıdır.
##                         Yalnız bu verilirse çarpan senaryoları çalışmaz; ikisi de
##                         istenirse --carpanlar açıkça yazılmalıdır.
##   (OC-0027) Her senaryoda ayrıca FİZİK satırı yazılır: 30 Hz fizik adımı 60 karede
##                         iki karede bir çalışır, sıçramalar fizik adımı olan karelerdedir.
##                         Bu kareler ile adımsız kareler ayrı medyan/p95 olarak verilir.
##   --iz                  her senaryonun sonunda oynanış özeti (canlı/ölü sayısı, toplam
##                         can, konum sağlaması) yazar: animasyon değişikliklerinin hedef
##                         seçimi, zamanlama ve hasarı değiştirmediğini sürümler arasında
##                         aynı tohumla karşılaştırmak için.
##
## Yöntem: Gerçek savaş sahnesi (sahneler/ana.tscn) hızlı savaş kurulumuyla açılır.
## Her senaryoda asker çarpanı yalnız bellekte değiştirilir, aynı tohumla Savas.baslat()
## çağrılır, mevzi planı onaylanır, geri sayım bitince bütün gruplara hücum emri verilir.
## Isınma karelerinden sonra ardışık _process çağrıları arasındaki duvar saati süresi
## Time.get_ticks_usec() (monoton saat) ile ölçülür. Medyan ve p95 en yakın sıra yöntemiyle.
## Katılımcı sayısı: Savasci.hepsi içinde savaşan (canlı, kaçmayan) oyuncu, asker ve atlılar.
##
## Ölçüm sınırları:
## - Headless çalıştırmada çizim sunucusu boştur: GPU, gölge, çözünürlük ve ekran
##   senkronu ölçülmez. Sonuçlar yalnız CPU tarafı (betik, fizik, animasyon, sahne
##   ağacı) maliyetini gösterir; cihaz FPS'i DEĞİLDİR ve öyle sunulmamalıdır.
## - --fixed-fps 60 her karede 1/60 sn simülasyon ilerletir; böylece aynı tohumla
##   oyun akışı tekrarlanabilir olur, ölçülen değer gerçek iş süresidir. Bu bayrak
##   yoksa delta değişir ve akış koşudan koşuya ayrışır; çıktı bunu bildirir.
## - Ölçüm sırasında Engine.max_fps sınırı kaldırılır (kare sınırlayıcı beklemesi
##   ölçülmesin), bitince eski değer geri yüklenir. Ayar dosyası yazılmaz.
## - Masaüstü işlemcide alınan sayılar telefonla doğrudan karşılaştırılamaz; yalnız
##   aynı makinede senaryolar ve sürümler arası göreli karşılaştırma için kullanılmalı.
## - Kampanya kaydı açılmaz, kaydedilmez; Kampanya.aktif kapalı tutulur.
var carpanlar: Array[float] = [0.7, 1.5]
var isinma := 180
var olcum := 900
var tohum := 10010
var katilimcilar: Array[int] = []
var iz := false
## Hızlı savaş sayılarının oranı (savas.gd varsayılanları; oyuncu hariç 42 kişi).
const ORAN := [["muttefik_sayisi", 10], ["muttefik_okcu", 5], ["muttefik_atli", 4],
	["dusman_sayisi", 12], ["dusman_okcu", 5], ["dusman_atli", 3], ["dusman_atli_okcu", 3]]

func _ready() -> void:
	var carpan_acik := false
	for a in OS.get_cmdline_user_args():
		var deger := a.get_slice("=", 1)
		if a.begins_with("--carpanlar="):
			carpan_acik = true
			carpanlar.clear()
			for p in deger.split(",", false):
				carpanlar.append(clampf(p.to_float(), 0.1, 4.0))
		elif a.begins_with("--isinma="):
			isinma = maxi(0, deger.to_int())
		elif a.begins_with("--olcum="):
			olcum = maxi(1, deger.to_int())
		elif a.begins_with("--tohum="):
			tohum = deger.to_int()
		elif a.begins_with("--katilimci="):
			for p in deger.split(",", false):
				katilimcilar.append(clampi(p.to_int(), 8, 400))
		elif a == "--iz":
			iz = true
	if not katilimcilar.is_empty() and not carpan_acik:
		carpanlar.clear()
	Kampanya.aktif = false
	Kampanya.bekleyen_savas = {}
	AnaSahne.mod = ""
	var eski_fps := Engine.max_fps
	var eski_carpan: float = Ayarlar.asker_sayisi
	var sahne := preload("res://sahneler/ana.tscn").instantiate()
	add_child(sahne)
	await get_tree().process_frame
	var s := Savas.ornek
	var hata := 0
	print("PERFORMANS · Godot %s · %s · %s · headless=%s · tohum=%d · ısınma=%d · ölçüm=%d kare" % [
		Engine.get_version_info().string, OS.get_name(), OS.get_processor_name(),
		DisplayServer.get_name() == "headless", tohum, isinma, olcum])
	print("UYARI · Sonuçlar CPU tarafı kare süresidir, cihaz FPS'i değildir.")
	for c in carpanlar:
		var r: Dictionary = await _senaryo(s, c)
		if r.is_empty():
			hata += 1
			continue
		print("SONUÇ çarpan=%.2f katılımcı=%d (son %d, en az %d) örnek=%d medyan=%.3f ms p95=%.3f ms ortalama=%.3f ms en çok=%.3f ms sabit_delta=%s savaş_bitti=%s" % [
			c, r.katilimci, r.son, r.en_az, r.ornek, r.medyan, r.p95, r.ortalama, r.en_cok, r.sabit, r.bitti])
		if r.ornek < olcum:
			print("NOT · çarpan=%.2f savaş erken bitti, örnek sayısı hedefin altında." % c)
	var eski_sayilar := {}
	for o in ORAN:
		eski_sayilar[o[0]] = s.get(o[0])
	for n in katilimcilar:
		_sayilari_kur(s, n)
		var r: Dictionary = await _senaryo(s, 1.0, n)
		if r.is_empty():
			hata += 1
			continue
		print("SONUÇ hedef=%d başlangıç=%d katılımcı=%d (son %d, en az %d) örnek=%d medyan=%.3f ms p95=%.3f ms ortalama=%.3f ms en çok=%.3f ms anim_ilerletme/kare=%.1f sabit_delta=%s savaş_bitti=%s" % [
			n, r.baslangic, r.katilimci, r.son, r.en_az, r.ornek, r.medyan, r.p95, r.ortalama, r.en_cok, r.ilerletme, r.sabit, r.bitti])
		if r.baslangic != n:
			printerr("BAŞARISIZ · hedef=%d başlangıç katılımcısı %d" % [n, r.baslangic])
			hata += 1
		if r.ornek < olcum:
			print("NOT · hedef=%d savaş erken bitti, örnek sayısı hedefin altında." % n)
	for k in eski_sayilar:
		s.set(k, eski_sayilar[k])
	Ayarlar.asker_sayisi = eski_carpan
	Engine.max_fps = eski_fps
	sahne.free()
	get_tree().quit(1 if hata else 0)

func _senaryo(s: Savas, carpan: float, hedef := 0) -> Dictionary:
	Ayarlar.asker_sayisi = carpan  # yalnız bellekte; Ayarlar.kaydet() çağrılmaz
	Engine.max_fps = 0
	seed(tohum)
	s.kurulum = {}
	s.baslat()
	s.mevzi_onayla()
	var bekle := 0
	while not s.savasiyor():
		await get_tree().process_frame
		bekle += 1
		if bekle > 600:
			printerr("BAŞARISIZ · çarpan=%.2f savaş başlamadı" % carpan)
			return {}
	var baslangic := _katilimci()
	s.grup_sec(0)
	s.emir_ver(Birlik.Emir.SALDIR)
	for i in isinma:
		await get_tree().process_frame
		if s.bitti():
			break
	var katilimci := _katilimci()
	var en_az := katilimci
	var sureler := PackedFloat64Array()
	var fizikli := PackedFloat64Array()
	var fiziksiz := PackedFloat64Array()
	var bellek_ilk := OS.get_static_memory_usage()
	var sabit := true
	var delta_ilk := get_process_delta_time()
	await get_tree().process_frame
	var ilerletme_ilk := AskerGorsel.ilerletme_sayaci
	var onceki := Time.get_ticks_usec()
	var fizik_onceki := Engine.get_physics_frames()
	while sureler.size() < olcum and not s.bitti():
		await get_tree().process_frame
		var simdi := Time.get_ticks_usec()
		var sure := (simdi - onceki) / 1000.0
		sureler.append(sure)
		onceki = simdi
		var fizik := Engine.get_physics_frames()
		if fizik != fizik_onceki:
			fizikli.append(sure)
		else:
			fiziksiz.append(sure)
		fizik_onceki = fizik
		sabit = sabit and is_equal_approx(get_process_delta_time(), delta_ilk)
		if sureler.size() % 30 == 0:
			en_az = mini(en_az, _katilimci())
	if sureler.is_empty():
		printerr("BAŞARISIZ · çarpan=%.2f ölçüm örneği yok" % carpan)
		return {}
	var ilerletme := float(AskerGorsel.ilerletme_sayaci - ilerletme_ilk) / sureler.size()
	var son := _katilimci()
	if iz:
		_iz_yaz(("hedef=%d" % hedef) if hedef > 0 else ("çarpan=%.2f" % carpan), sureler.size())
	fizikli.sort()
	fiziksiz.sort()
	if not fizikli.is_empty() and not fiziksiz.is_empty():
		print("FİZİK hedef=%d fizik_adımlı_kare=%d medyan=%.3f ms p95=%.3f ms · adımsız_kare=%d medyan=%.3f ms p95=%.3f ms" % [
			hedef, fizikli.size(), _yuzdelik(fizikli, 0.5), _yuzdelik(fizikli, 0.95),
			fiziksiz.size(), _yuzdelik(fiziksiz, 0.5), _yuzdelik(fiziksiz, 0.95)])
	print("BELLEK hedef=%d başlangıç=%d son=%d bayt" % [hedef, bellek_ilk, OS.get_static_memory_usage()])
	var sirali := sureler.duplicate()
	sirali.sort()
	var toplam := 0.0
	for x in sirali:
		toplam += x
	return {
		"baslangic": baslangic, "ilerletme": ilerletme,
		"katilimci": katilimci, "son": son, "en_az": mini(en_az, son), "ornek": sirali.size(),
		"medyan": _yuzdelik(sirali, 0.5), "p95": _yuzdelik(sirali, 0.95),
		"ortalama": toplam / sirali.size(), "en_cok": sirali[sirali.size() - 1],
		"sabit": sabit, "bitti": s.bitti(),
	}

## Hızlı savaş birlik oranlarını koruyarak oyuncu dahil tam `n` kişilik ordular kurar
## (yalnız bu Savas örneğinin bellekteki alanları; kurulum ve ayar dosyası değişmez).
func _sayilari_kur(s: Savas, n: int) -> void:
	var toplam := 0
	for o in ORAN:
		toplam += int(o[1])
	var kalan := n - 1  # oyuncu
	var verilen := 0
	for o in ORAN:
		var v := maxi(1, roundi(float(o[1]) * kalan / toplam))
		s.set(o[0], v)
		verilen += v
	# Yuvarlama farkını piyadeye dağıt (önce düşman, sonra müttefik).
	var i := 0
	while verilen != kalan:
		var ad: String = "dusman_sayisi" if i % 2 == 0 else "muttefik_sayisi"
		var adim := 1 if verilen < kalan else -1
		s.set(ad, int(s.get(ad)) + adim)
		verilen += adim
		i += 1

## Oynanış özeti: canlı/ölü/kaçan sayıları, toplam can ve konum sağlaması (görsel değil,
## yalnız Savasci ve gövde durumu). Aynı tohumla sürümler arası eşitlik denetimi içindir.
func _iz_yaz(etiket: String, kare: int) -> void:
	var canli := [0, 0]
	var olu := [0, 0]
	var kacan := [0, 0]
	var can_top := 0.0
	var konum := 0.0
	var durum := 0
	for i in Savasci.hepsi.size():
		var x := Savasci.hepsi[i]
		if not is_instance_valid(x):
			continue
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
	print("İZ %s kare=%d canlı=%s ölü=%s kaçan=%s toplam_can=%.2f durum_sağlama=%d konum_sağlama=%.3f öldürülen=%d" % [
		etiket, kare, canli, olu, kacan, can_top, durum, konum, Savas.ornek.oldurulen])

func _katilimci() -> int:
	var n := 0
	for x in Savasci.hepsi:
		if is_instance_valid(x) and x.savasiyor():
			n += 1
	return n

## En yakın sıra yüzdeliği: sıralı dizide ceil(p·n). eleman.
func _yuzdelik(sirali: PackedFloat64Array, p: float) -> float:
	var i := clampi(int(ceil(p * sirali.size())) - 1, 0, sirali.size() - 1)
	return sirali[i]
