extends Node
## Kalabalık savaş performans ölçümü (OC-0010 · 0.22.1).
##
## Çalıştırma (proje kökünde, kişisel kayıtları ayırmak için geçici veri diziniyle):
##   XDG_DATA_HOME="$(mktemp -d)" godot --headless --fixed-fps 60 araclar/performans_test.tscn
## Seçenekler (isteğe bağlı, "--" sonrasına):
##   --carpanlar=0.7,1.5   Ayarlar.asker_sayisi değerleri (her biri ayrı senaryo)
##   --isinma=180          ısınma karesi (ölçülmez)
##   --olcum=900           ölçüm karesi (savaş erken biterse daha az örnek)
##   --tohum=10010         sabit rastgelelik tohumu (her senaryodan önce yeniden kurulur)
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

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var deger := a.get_slice("=", 1)
		if a.begins_with("--carpanlar="):
			carpanlar.clear()
			for p in deger.split(",", false):
				carpanlar.append(clampf(p.to_float(), 0.1, 4.0))
		elif a.begins_with("--isinma="):
			isinma = maxi(0, deger.to_int())
		elif a.begins_with("--olcum="):
			olcum = maxi(1, deger.to_int())
		elif a.begins_with("--tohum="):
			tohum = deger.to_int()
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
	Ayarlar.asker_sayisi = eski_carpan
	Engine.max_fps = eski_fps
	sahne.free()
	get_tree().quit(1 if hata else 0)

func _senaryo(s: Savas, carpan: float) -> Dictionary:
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
	s.grup_sec(0)
	s.emir_ver(Birlik.Emir.SALDIR)
	for i in isinma:
		await get_tree().process_frame
		if s.bitti():
			break
	var katilimci := _katilimci()
	var en_az := katilimci
	var sureler := PackedFloat64Array()
	var sabit := true
	var delta_ilk := get_process_delta_time()
	await get_tree().process_frame
	var onceki := Time.get_ticks_usec()
	while sureler.size() < olcum and not s.bitti():
		await get_tree().process_frame
		var simdi := Time.get_ticks_usec()
		sureler.append((simdi - onceki) / 1000.0)
		onceki = simdi
		sabit = sabit and is_equal_approx(get_process_delta_time(), delta_ilk)
		if sureler.size() % 30 == 0:
			en_az = mini(en_az, _katilimci())
	if sureler.is_empty():
		printerr("BAŞARISIZ · çarpan=%.2f ölçüm örneği yok" % carpan)
		return {}
	var son := _katilimci()
	var sirali := sureler.duplicate()
	sirali.sort()
	var toplam := 0.0
	for x in sirali:
		toplam += x
	return {
		"katilimci": katilimci, "son": son, "en_az": mini(en_az, son), "ornek": sirali.size(),
		"medyan": _yuzdelik(sirali, 0.5), "p95": _yuzdelik(sirali, 0.95),
		"ortalama": toplam / sirali.size(), "en_cok": sirali[sirali.size() - 1],
		"sabit": sabit, "bitti": s.bitti(),
	}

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
